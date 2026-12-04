' Project: fb-linter whole-binding numeric conversion
' File: fb_linter_binding_casts.bi
' Purpose: Recommend the common cast type for closed initialized numeric locals.
' Responsibilities: All-use proof, reference-copy boundaries and atomic findings.
' This file intentionally does NOT change declarations, remove casts or infer purity.
#Ifndef FB_LINTER_BINDING_CASTS_BI
#Define FB_LINTER_BINDING_CASTS_BI
#Include Once "fb_linter_binding_cast_inputs.bi"

Sub RunBindingCastChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-NUM-056"
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled(RuleId, "num") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: binding casts require complete compiler facts for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For FeatureIndex As Integer = 1 To 8
            Dim As String Feature
            Select Case FeatureIndex
            Case 1: Feature = "explicit-cast-inputs"
            Case 2: Feature = "typed-source-expressions"
            Case 3: Feature = "parsed-expression-origins"
            Case 4: Feature = "bound-expression-symbols"
            Case 5: Feature = "source-assignment-targets"
            Case 6: Feature = "declaration-typing-inputs"
            Case 7: Feature = "macro-reference-origins"
            Case 8: Feature = "lowered-ast"
            End Select
            If ExpressionReceiptCapability(ModuleOrdinal, Feature) = 0 Then
                RecordAnalysisFailure "fb-linter: binding casts require " + Feature + " for " + RootPath: Exit Sub
            End If
        Next FeatureIndex
    Next ModuleOrdinal
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        If ContractSymbols(SymbolId).BodyHasOpaqueCode Then Exit Sub
    Next SymbolId
    Dim As LongInt WorkLeft = BINDING_CAST_WORK_LIMIT
    Dim As String FailureText
    Dim As BindingCastLocal Locals()
    ReDim Locals(0 To UBound(ContractSymbols))
    For SymbolId As LongInt = 1 To UBound(Locals)
        Locals(SymbolId).Blocked = Not BindingCastCandidate(SymbolId)
    Next SymbolId
    Dim As DeclarationInputGroup Groups()
    Dim As DeclarationTypeInput Declarations()
    Dim As LongInt GroupCount, DeclarationCount
    If IndexDeclarationTypes(Groups(), GroupCount, Declarations(), DeclarationCount) = 0 Then
        RecordAnalysisFailure "fb-linter: binding cast declaration coverage is incomplete for " + RootPath: Exit Sub
    End If
    For Slot As LongInt = 1 To DeclarationCount
        Dim As LongInt SymbolId = Schema27Number(Declarations(Slot).SymbolRow, 1)
        If SymbolId < 1 OrElse SymbolId > UBound(Locals) Then FailureText = "binding cast declaration symbol is unavailable": Exit For
        With Locals(SymbolId)
            If .StatementRow > 0 Then .Blocked = -1
            .StatementRow = Groups(Declarations(Slot).GroupSlot).StatementRow
            ' Kinds 2 and 3 both have an explicit initializer. Kind 3 is the
            ' compiler's simple scalar 0/1/-1 classification, not default zero.
            If Declarations(Slot).WrittenType <> "as" OrElse _
               (Declarations(Slot).InitializerKind <> 2 AndAlso Declarations(Slot).InitializerKind <> 3) Then .Blocked = -1
        End With
    Next Slot
    Dim As UByte References()
    Dim As ULongInt ReferenceEpoch
    If Len(FailureText) = 0 Then SemanticValueReferenceUses References(), ReferenceEpoch, WorkLeft, FailureText
    Dim As UByte ReferenceStatements()
    ReDim ReferenceStatements(0 To Schema27RowCount \ 8)
    Dim As LongInt RowIndex = Schema27First("E")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If (References(RowIndex \ 8) And (1 Shl (RowIndex And 7))) <> 0 Then
            Dim As SemanticExpressionFact Argument
            If SemanticExpressionRead(Schema27Number(RowIndex, 1), Argument) = 0 OrElse Argument.StatementRow = 0 Then
                FailureText = "binding cast reference argument ownership is unavailable": Exit Do
            End If
            ReferenceStatements(Argument.StatementRow \ 8) Or= CUByte(1 Shl (Argument.StatementRow And 7))
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As Long AllowedCast()
    ReDim AllowedCast(0 To Schema27RowCount)
    RowIndex = Schema27First("EX")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Schema27Value(RowIndex, 2) = "cast" AndAlso Schema27Value(RowIndex, 3) = "cast" Then
            Dim As SemanticExpressionFact ResultValue, InputValue
            If SemanticExpressionRead(Schema27Number(RowIndex, 1), ResultValue) = 0 OrElse _
               SemanticExpressionRead(Schema27Number(RowIndex, 4), InputValue) = 0 Then
                FailureText = "binding cast original input is unavailable": Exit Do
            End If
            If BindingCastLeaf(InputValue, WorkLeft, FailureText) = 0 Then Exit Do
            If ResultValue.StatementRow = 0 OrElse ResultValue.ModuleOrdinal <> InputValue.ModuleOrdinal OrElse _
               InputValue.Identity >= ResultValue.Identity Then
                FailureText = "binding cast original operand ownership is unavailable": Exit Do
            End If
            Dim As LongInt SymbolId = InputValue.SymbolId
            If SymbolId > 0 AndAlso SymbolId <= UBound(Locals) AndAlso InputValue.ClassId = 17 Then
                If Locals(SymbolId).Blocked = 0 AndAlso SemanticExpressionIsNumeric(ResultValue) AndAlso _
                   ResultValue.Primitive <> "boolean" AndAlso ResultValue.Primitive <> "enum" AndAlso _
                   ResultValue.SubtypeId = 0 AndAlso SemanticExpressionSameType(InputValue, ResultValue) = 0 AndAlso _
                   (Schema27Value(ResultValue.RowIndex, 11) = "builtin" OrElse Schema27Value(ResultValue.RowIndex, 11) = "none") Then
                    ' A real ByRef formal observes the temporary produced by a
                    ' type-changing cast. Retyping the local would expose its
                    ' storage instead. The selected source formal decides this.
                    ' Constant IIf can forward a selected branch's storage
                    ' after the local is retyped. The current value-copy index
                    ' intentionally follows only transparent group/cast edges.
                    ' Close the entire native statement here, including casts
                    ' nested below IIf, rather than treating that stop as proof.
                    If (ReferenceStatements(ResultValue.StatementRow \ 8) And (1 Shl (ResultValue.StatementRow And 7))) = 0 Then
                        AllowedCast(InputValue.RowIndex) = CLng(ResultValue.RowIndex)
                    End If
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    ' Join B and original variable E independently. A lost binding cannot turn
    ' a non-cast use into permission to change the declaration. LOC includes
    ' the source occurrence identity, so repeated includes and #Line agree.
    Dim As BindingCastReference Bindings()
    Dim As Long Heads(0 To SCHEMA27_HASH_SIZE - 1)
    ReDim Bindings(0 To Schema27Count("B"))
    Dim As LongInt BindingOrdinal
    RowIndex = Schema27First("B")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: BindingOrdinal += 1: If WorkLeft < 0 Then Exit Do
        Dim As LongInt SymbolId = Schema27Number(RowIndex, 1)
        If SymbolId < 1 OrElse SymbolId > UBound(Locals) Then FailureText = "binding cast source symbol is unavailable": Exit Do
        If Locals(SymbolId).Blocked = 0 Then
            Dim As LongInt LocationRow = Schema27Find("LOC", "binding", LTrim(Str(BindingOrdinal)), "range")
            If LocationRow = 0 Then FailureText = "binding cast source location is unavailable": Exit Do
            Select Case Schema27Value(RowIndex, 2)
            Case "declaration"
                Dim As LongInt OwnerRow = Schema27Find("OWN", "binding", LTrim(Str(BindingOrdinal)))
                If Schema27Find("ST", Schema27Value(OwnerRow, 3)) <> Locals(SymbolId).StatementRow Then
                    FailureText = "binding cast declaration ownership disagrees": Exit Do
                End If
                If Locals(SymbolId).DeclarationLocation > 0 Then Locals(SymbolId).Blocked = -1
                Locals(SymbolId).DeclarationLocation = LocationRow
            Case "reference"
                Dim As String KeyText = BindingCastKey(SymbolId, LocationRow)
                Dim As Long Bucket = Schema27Bucket(KeyText)
                With Bindings(BindingOrdinal)
                    .KeyText = KeyText: .SymbolId = SymbolId
                    .NextHash = Heads(Bucket): Heads(Bucket) = CLng(BindingOrdinal)
                End With
                Locals(SymbolId).BindingCount += 1
            Case Else
                Locals(SymbolId).Blocked = -1
            End Select
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("MR")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Schema27Value(RowIndex, 1) = "symbol" Then
            Dim As LongInt SymbolId = Schema27Number(RowIndex, 2)
            If SymbolId > 0 AndAlso SymbolId <= UBound(Locals) Then Locals(SymbolId).Blocked = -1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("E")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As SemanticExpressionFact Fact
        If SemanticExpressionRead(Schema27Number(RowIndex, 1), Fact) = 0 Then FailureText = "binding cast expression is unavailable": Exit Do
        Dim As LongInt AssignmentRow = Schema27Find("K", "expression", LTrim(Str(Fact.Identity)), "source-assignment-symbol")
        If AssignmentRow > 0 Then
            Dim As LongInt SymbolId = Schema27Number(AssignmentRow, 4)
            If SymbolId > 0 AndAlso SymbolId <= UBound(Locals) Then
                Locals(SymbolId).InitializerCount += 1
                Locals(SymbolId).InitializerRow = RowIndex
                If ExpressionReceiptProperty(LTrim(Str(Fact.Identity)), "source-assignment-kind") <> "initializer" Then Locals(SymbolId).Blocked = -1
            End If
        End If
        Dim As LongInt SymbolId = Fact.SymbolId
        If SymbolId > 0 AndAlso SymbolId <= UBound(Locals) AndAlso Fact.ClassId = 17 AndAlso _
           Locals(SymbolId).Blocked = 0 AndAlso (Schema27Number(RowIndex, 2) = 1 OrElse _
           Schema27Find("LOC", "expression", LTrim(Str(Fact.Identity)), "range") > 0 OrElse _
           Schema27Find("MR", "expression", LTrim(Str(Fact.Identity)), "start") > 0) Then
            ' Declaration lowering also snapshots the destination variable.
            ' It has a bound symbol but no source expression LOC or macro
            ' origin. That generated destination is not an identifier read.
            ' Group/cast snapshots retain the same storage but are not extra
            ' identifier reads. Only the parser-bound leaf closes a B use.
            If Fact.OperatorRow > 0 Then RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
            Dim As LongInt BoundRow = Schema27Find("K", "expression", LTrim(Str(Fact.Identity)), "bound-value-symbol")
            If BoundRow = 0 OrElse Schema27Number(BoundRow, 4) <> SymbolId OrElse _
               Fact.Dtype <> ContractSymbols(SymbolId).DataTypeId OrElse Fact.SubtypeId <> 0 Then
                FailureText = "binding cast original variable binding is unavailable": Exit Do
            End If
            Dim As SemanticExpressionOrigin Origin
            If SemanticExpressionGetOrigin(Fact, Origin, WorkLeft, 0) = 0 Then
                Dim As LongInt LocationRow = Schema27Find("LOC", "expression", LTrim(Str(Fact.Identity)), "range")
                Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
                FailureText = "binding cast original variable origin is unavailable for expression " + LTrim(Str(Fact.Identity)) + _
                    " (location " + LTrim(Str(LocationRow)) + ", source " + LTrim(Str(SourceRow)) + _
                    ", module " + LTrim(Str(Fact.ModuleOrdinal)) + ")"
                Exit Do
            End If
            If Origin.Generated Then Locals(SymbolId).Blocked = -1: RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
            Dim As String KeyText = BindingCastKey(SymbolId, Origin.LocationRow)
            Dim As Long Slot = Heads(Schema27Bucket(KeyText)), MatchSlot
            Do While Slot > 0
                WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
                If Bindings(Slot).KeyText = KeyText Then
                    If MatchSlot > 0 Then FailureText = "binding cast duplicate source binding": Exit Do
                    MatchSlot = Slot
                End If
                Slot = Bindings(Slot).NextHash
            Loop
            If MatchSlot = 0 Then FailureText = "binding cast original read has no source binding": Exit Do
            If Bindings(MatchSlot).Seen Then FailureText = "binding cast duplicate original variable read": Exit Do
            Bindings(MatchSlot).Seen = -1
            If AllowedCast(RowIndex) = 0 Then
                Locals(SymbolId).Blocked = -1
            Else
                Bindings(MatchSlot).CastRow = AllowedCast(RowIndex)
                With Locals(SymbolId)
                    Dim As SemanticExpressionFact Target, Previous
                    If SemanticExpressionRead(Schema27Number(AllowedCast(RowIndex), 1), Target) = 0 Then FailureText = "binding cast target is unavailable": Exit Do
                    If .TargetRow > 0 Then
                        If SemanticExpressionRead(Schema27Number(.TargetRow, 1), Previous) = 0 Then FailureText = "binding cast previous target is unavailable": Exit Do
                        If SemanticExpressionSameType(Target, Previous) = 0 Then .Blocked = -1
                    End If
                    .InputRow = RowIndex: .TargetRow = AllowedCast(RowIndex): .CastCount += 1
                End With
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As LongInt = 1 To UBound(Bindings)
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        If Bindings(Slot).SymbolId > 0 AndAlso Bindings(Slot).Seen = 0 Then Locals(Bindings(Slot).SymbolId).Blocked = -1
    Next Slot
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    Dim As FormalSpanFinding Pending()
    Dim As String Messages()
    ReDim Pending(0 To 31), Messages(0 To 31)
    Dim As LongInt PendingCount
    For SymbolId As LongInt = 1 To UBound(Locals)
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        With Locals(SymbolId)
            If .Blocked OrElse .StatementRow = 0 OrElse .DeclarationLocation = 0 OrElse _
               .CastCount < 1 OrElse .CastCount <> .BindingCount OrElse BindingCastInitializer(Locals(SymbolId)) = 0 Then Continue For
            If PendingCount >= BINDING_CAST_SITE_LIMIT Then FailureText = "binding cast finding limit exceeded": Exit For
            If PendingCount > UBound(Pending) Then
                Dim As LongInt LastSlot = (UBound(Pending) + 1) * 2 - 1
                If LastSlot >= BINDING_CAST_SITE_LIMIT Then LastSlot = BINDING_CAST_SITE_LIMIT - 1
                ReDim Preserve Pending(0 To LastSlot), Messages(0 To LastSlot)
            End If
            Dim As AssignmentStorage Site
            Site.LocationRow = .DeclarationLocation
            If SelfAssignmentSite(Site, Pending(PendingCount), WorkLeft, FailureText) = 0 Then Exit For
            Dim As SemanticExpressionFact Target
            If SemanticExpressionRead(Schema27Number(.TargetRow, 1), Target) = 0 Then FailureText = "binding cast reporting type is unavailable": Exit For
            Messages(PendingCount) = "Every source use of this initialized numeric local explicitly converts it to " + _
                UCase(Target.Primitive) + ". Consider declaring it with that type and converting the initializer once; preserve existing initializer conversions and effects when removing the per-use casts. No automatic rewrite."
            PendingCount += 1
        End With
    Next SymbolId
    If WorkLeft < 0 Then FailureText = "binding cast traversal budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        If PlanFindingPublication(Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, RuleId, Messages(Slot)) = 0 Then Exit For
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: binding cast publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, RuleId, Messages(Slot), "num", SEVERITY_INFO
    Next Slot
End Sub

#EndIf
' end of fb_linter_binding_casts.bi
