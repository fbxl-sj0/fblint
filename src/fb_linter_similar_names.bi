' Project: fb-linter similar binding names
' File: fb_linter_similar_names.bi
' Purpose: Review easily confused names among real visible local bindings.
' Responsibilities: Original names, native lexical lifetimes and atomic advice.
' This file intentionally does NOT parse declarations, rename symbols or review APIs.
#Ifndef FB_LINTER_SIMILAR_NAMES_BI
#Define FB_LINTER_SIMILAR_NAMES_BI
#Include Once "fb_linter_similar_name_compare.bi"

' Pairwise review can be quadratic in one large scope. Refuse exhaustion
' instead of publishing an arbitrary prefix of the procedure's findings.
Const SIMILAR_NAME_WORK_LIMIT As LongInt = 64000000

Type SimilarNameBinding
    Spelling As VariableDeclarationSpelling
    Site As FormalSpanFinding
    FoldedName As String
    SymbolId As LongInt
    OwnerId As LongInt
    ProcedureId As LongInt
    OrderId As LongInt
    MatchedSlot As LongInt
    NextEvent As LongInt
    NextRemembered As LongInt
End Type

' -------------------------------------------------------------------------
' Native declaration inputs and real lexical ownership
' -------------------------------------------------------------------------

Function SimilarNameAppend(ByRef Spelling As VariableDeclarationSpelling, ByVal SymbolId As LongInt, _
    ByVal ProcedureId As LongInt, Bindings() As SimilarNameBinding, ByRef BindingCount As LongInt, _
    ByRef FailureText As String) As Integer
    If BindingCount >= SCHEMA27_ROW_LIMIT OrElse SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) OrElse _
       ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then
        FailureText = "similar-name binding identity exceeds its bound": Return 0
    End If
    BindingCount += 1
    If BindingCount > UBound(Bindings) Then ReDim Preserve Bindings(0 To (UBound(Bindings) + 1) * 2)
    With Bindings(BindingCount)
        .Spelling = Spelling: .SymbolId = SymbolId: .ProcedureId = ProcedureId
        .OwnerId = ContractSymbols(SymbolId).OwnerId
        .OrderId = ContractSymbols(SymbolId).DeclarationRootId
        ' Unlike Rust, uppercase does not establish a separate naming class
        ' in FreeBASIC. Normalize only after preserving physical spelling.
        .FoldedName = LCase(Spelling.WrittenName)
    End With
    Return -1
End Function

Function SimilarNameInputs(Bindings() As SimilarNameBinding, ByRef BindingCount As LongInt, _
    Aliases() As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As VariableDeclarationSpelling Locals()
    Dim As DeclarationNameInput Formals()
    Dim As LongInt LocalCount, FormalCount, FirstBindings(), ParameterSlots()
    ReDim Bindings(0 To 31), Formals(0 To 31)
    ReDim FirstBindings(0 To UBound(ContractSymbols)), ParameterSlots(0 To UBound(ContractSymbols))
    If IndexLocalNameSpellings(Locals(), LocalCount, WorkLeft, FailureText) = 0 Then Return 0
    If DeclarationNameFormals(Formals(), FormalCount, Aliases(), WorkLeft, FailureText) = 0 Then Return 0
    For ParameterIndex As LongInt = 0 To ContractParameterCount - 1
        ParameterSlots(ContractParameters(ParameterIndex).SymbolId) = ParameterIndex + 1
    Next ParameterIndex
    For Slot As LongInt = 1 To FormalCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        With Formals(Slot)
            Dim As String RawId = Schema27Value(.Spelling.PropertyRow, 2)
            If Schema27Value(Schema27Find("K", "symbol", RawId, "formal-role"), 4) <> "definition" Then Continue For
            Dim As LongInt FormalId = NamedFormalCanonicalId(ValLng(RawId), Aliases(), WorkLeft)
            If FormalId < 1 OrElse FormalId > UBound(ParameterSlots) OrElse ParameterSlots(FormalId) = 0 Then
                FailureText = "similar-name definition formal has no actual body slot": Return 0
            End If
            Dim As LongInt SymbolId = ContractParameters(ParameterSlots(FormalId) - 1).VariableId
            If SymbolId < 1 OrElse SymbolId > UBound(FirstBindings) OrElse FirstBindings(SymbolId) <> 0 OrElse _
               ContractSymbols(SymbolId).OwnerId <> .SymbolId OrElse _
               UCase(ContractSymbols(SymbolId).NameText) <> UCase(.Spelling.WrittenName) Then
                FailureText = "similar-name definition formal disagrees with body storage": Return 0
            End If
            If SimilarNameAppend(.Spelling, SymbolId, .SymbolId, Bindings(), BindingCount, FailureText) = 0 Then Return 0
            Bindings(BindingCount).OrderId = 0
            FirstBindings(SymbolId) = BindingCount
        End With
    Next Slot
    ' An unused formal is still a binding. Verify every native body slot,
    ' rather than discovering arguments through their first expression use.
    For ParameterIndex As LongInt = 0 To ContractParameterCount - 1
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        With ContractParameters(ParameterIndex)
            If .VariableId < 1 Then Continue For
            If (ContractSymbols(.VariableId).Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM) <> 0 Then Continue For
            Dim As LongInt OwnerId = ContractSymbols(.VariableId).OwnerId
            If ContractSymbols(OwnerId).OriginText <> "source" OrElse ContractSymbols(OwnerId).BodyStartLine = 0 Then Continue For
            If FirstBindings(.VariableId) = 0 Then FailureText = "similar-name body formal coverage is incomplete": Return 0
        End With
    Next ParameterIndex
    For Slot As LongInt = 1 To LocalCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        With Locals(Slot)
            Dim As LongInt ProcedureRow = LocalNameProcedure(.SymbolRow, WorkLeft, FailureText)
            If Len(FailureText) Then Return 0
            If ProcedureRow = 0 Then Continue For
            Dim As LongInt SymbolId = NamedFormalCanonicalId(Schema27Number(.SymbolRow, 1), Aliases(), WorkLeft)
            If SymbolId < 1 OrElse SymbolId > UBound(FirstBindings) Then Return 0
            ' REDIM may mention the same storage again. It is not a new name.
            If FirstBindings(SymbolId) Then Continue For
            If SimilarNameAppend(Locals(Slot), SymbolId, Schema27Number(ProcedureRow, 1), Bindings(), BindingCount, FailureText) = 0 Then Return 0
            If Bindings(BindingCount).OrderId < 1 Then FailureText = "similar-name local has no native declaration order": Return 0
            FirstBindings(SymbolId) = BindingCount
        End With
    Next Slot
    Return -1
End Function

Function SimilarNameVisible(ByVal ExistingOwner As LongInt, ByVal CurrentOwner As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    Do While CurrentOwner > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If CurrentOwner = ExistingOwner Then Return -1
        If ContractSymbols(CurrentOwner).ClassId <> SYMBOL_POLICY_SCOPE_CLASS Then Exit Do
        CurrentOwner = ContractSymbols(CurrentOwner).OwnerId
    Loop
    Return 0
End Function

Sub SimilarNameReview(ByVal Slot As LongInt, Bindings() As SimilarNameBinding, _
    Heads() As LongInt, Tails() As LongInt, ByRef WorkLeft As LongInt)
    With Bindings(Slot)
        ' Clippy skips expansion-generated patterns. Keep their native
        ' closure validated, but neither report nor remember their names.
        If .Spelling.MacroId Then Exit Sub
        If Len(.FoldedName) < 3 OrElse Left(.FoldedName, 1) = "_" Then Exit Sub
        Dim As LongInt PreviousSlot = Heads(.ProcedureId)
        Do While PreviousSlot > 0
            WorkLeft -= Len(.FoldedName) + Len(Bindings(PreviousSlot).FoldedName) + 40
            If WorkLeft < 0 Then Exit Sub
            If SimilarNameVisible(Bindings(PreviousSlot).OwnerId, .OwnerId, WorkLeft) AndAlso _
               SimilarNamePair(.FoldedName, Bindings(PreviousSlot).FoldedName) Then
                .MatchedSlot = PreviousSlot
                ' Clippy does not remember an already-reported new name.
                ' Reporting suppression must not change this classification.
                Exit Sub
            End If
            PreviousSlot = Bindings(PreviousSlot).NextRemembered
        Loop
        If Tails(.ProcedureId) Then
            Bindings(Tails(.ProcedureId)).NextRemembered = Slot
        Else
            Heads(.ProcedureId) = Slot
        End If
        Tails(.ProcedureId) = Slot
    End With
End Sub

' -------------------------------------------------------------------------
' One source-verified, bounded publication batch
' -------------------------------------------------------------------------

Sub RunSimilarNameChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-NAME-019"
    If SelectedRuleCount = 0 OrElse Options.SemanticAnalysis = 0 OrElse RuleIsEnabled(RuleId, "naming") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse Schema27FactsComplete = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: similar-name policy requires complete native contracts for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If ExpressionReceiptCapability(ModuleOrdinal, VARIABLE_NAME_FEATURE) = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "formal-parameter-spans") = 0 Then
            RecordAnalysisFailure "fb-linter: similar-name declaration contracts are unavailable for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = SIMILAR_NAME_WORK_LIMIT, BindingCount, ByteCount
    Dim As String FailureText, SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), Aliases()
    Dim As KeywordContinuationCursor VerifiedCursors(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    ReDim Aliases(0 To UBound(ContractSymbols))
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Schema27Value(RowIndex, 5) = "canonical-symbol" Then
            Dim As LongInt OriginalId = Schema27Number(RowIndex, 2), CanonicalId = Schema27Number(RowIndex, 4)
            If OriginalId < 1 OrElse OriginalId > UBound(Aliases) OrElse CanonicalId < 1 OrElse CanonicalId > UBound(Aliases) Then
                FailureText = "similar-name canonical identity exceeds its bound": Exit Do
            End If
            Aliases(OriginalId) = CanonicalId
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As SimilarNameBinding Bindings()
    If Len(FailureText) = 0 AndAlso SimilarNameInputs(Bindings(), BindingCount, Aliases(), WorkLeft, FailureText) = 0 Then _
        FailureText = "similar-name declaration coverage is incomplete: " + FailureText
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    Dim As LongInt Starts(), Ends(), Events(), Heads(), Tails(), FormalBindings()
    ReDim Starts(0 To UBound(ContractSymbols)), Ends(0 To UBound(ContractSymbols))
    ReDim Heads(0 To UBound(ContractSymbols)), Tails(0 To UBound(ContractSymbols)), FormalBindings(0 To UBound(ContractSymbols))
    ReDim Events(0 To UBound(ContractNodes))
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        Dim As LongInt ScopeId = ContractNodes(NodeId).SymbolId
        If ScopeId < 1 OrElse ScopeId > UBound(Starts) Then Continue For
        Select Case ContractNodes(NodeId).ClassId
        Case 33
            If Starts(ScopeId) Then FailureText = "similar-name scope start is ambiguous": Exit For
            Starts(ScopeId) = NodeId
        Case SYMBOL_POLICY_NODE_SCOPE_END
            If Ends(ScopeId) Then FailureText = "similar-name scope closure is ambiguous": Exit For
            Ends(ScopeId) = NodeId
        End Select
    Next NodeId
    For Slot As LongInt = 1 To BindingCount
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        With Bindings(Slot)
            Dim As FormalSpanFinding Site(0 To 0)
            If GlobalNameSite(.Spelling, Site(), SourceBytes(), VerifiedFiles(), VerifiedCursors(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
            .Site = Site(0)
            Dim As LongInt OwnerId = .OwnerId, Visits
            Do While OwnerId <> .ProcedureId
                WorkLeft -= 1: Visits += 1
                If WorkLeft < 0 OrElse Visits > UBound(ContractSymbols) OrElse OwnerId < 1 OrElse OwnerId > UBound(Starts) Then
                    FailureText = "similar-name lexical owner traversal exceeds its bound": Exit Do
                End If
                If ContractSymbols(OwnerId).ClassId <> SYMBOL_POLICY_SCOPE_CLASS OrElse Starts(OwnerId) = 0 OrElse _
                   Ends(OwnerId) <= Starts(OwnerId) OrElse .OrderId <= Starts(OwnerId) OrElse .OrderId >= Ends(OwnerId) Then
                    FailureText = "similar-name lexical lifetime is incomplete": Exit Do
                End If
                OwnerId = ContractSymbols(OwnerId).OwnerId
            Loop
            If Len(FailureText) Then Exit For
            If .OrderId = 0 Then
                FormalBindings(.SymbolId) = Slot
            ElseIf .OrderId > UBound(Events) Then
                FailureText = "similar-name declaration order exceeds its bound": Exit For
            Else
                .NextEvent = Events(.OrderId): Events(.OrderId) = Slot
            End If
        End With
    Next Slot
    ' The retention chain is prepended, not source ordered. Native explicit
    ' ordinals establish entry order independently of prototype receipt order.
    ' Procedures are independent name histories.
    For ProcedureId As LongInt = 1 To UBound(ContractSymbols)
        If Len(FailureText) OrElse WorkLeft < 0 Then Exit For
        If ContractSymbols(ProcedureId).OriginText <> "source" OrElse ContractSymbols(ProcedureId).BodyStartLine = 0 Then Continue For
        Dim As LongInt ExplicitCount = ContractSymbols(ProcedureId).ExplicitCount
        For Ordinal As LongInt = 0 To ExplicitCount - 1
            WorkLeft -= ExplicitCount + 1: If WorkLeft < 0 Then Exit For
            Dim As LongInt ParameterIndex = ContractParameterAt(ProcedureId, Ordinal)
            If ParameterIndex < 0 Then FailureText = "similar-name formal ordinal coverage is incomplete": Exit For
            Dim As LongInt VariableId = ContractParameters(ParameterIndex).VariableId
            If VariableId > 0 AndAlso FormalBindings(VariableId) > 0 Then _
                SimilarNameReview FormalBindings(VariableId), Bindings(), Heads(), Tails(), WorkLeft
        Next Ordinal
    Next ProcedureId
    For NodeId As LongInt = 1 To UBound(Events)
        Dim As LongInt Slot = Events(NodeId)
        Do While Slot > 0 AndAlso WorkLeft >= 0 AndAlso Len(FailureText) = 0
            SimilarNameReview Slot, Bindings(), Heads(), Tails(), WorkLeft
            Slot = Bindings(Slot).NextEvent
        Loop
    Next NodeId
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "similar-name review exceeded its work budget"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String Messages()
    ReDim Messages(0 To BindingCount)
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 1 To BindingCount
        With Bindings(Slot)
            If .MatchedSlot = 0 Then Continue For
            Dim As LongInt PreviousSlot = .MatchedSlot
            Messages(Slot) = "Binding '" + .Spelling.WrittenName + "' is easily confused with earlier visible binding '" + _
                Bindings(PreviousSlot).Spelling.WrittenName + "' at " + Bindings(PreviousSlot).Site.Path + ":" + _
                LTrim(Str(Bindings(PreviousSlot).Site.LineNumber)) + ":" + LTrim(Str(Bindings(PreviousSlot).Site.ColumnNumber)) + _
                ". Review the names; no automatic rename is safe."
            If .Spelling.MacroId Then Messages(Slot) += " Anchored to the introducing macro invocation."
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, RuleId, Messages(Slot)) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: similar-name publication budget exceeded": Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 1 To BindingCount
        With Bindings(Slot)
            If .MatchedSlot Then ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, RuleId, Messages(Slot), "naming"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_similar_names.bi
