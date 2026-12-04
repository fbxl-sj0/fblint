' Project: fb-linter compiler-owned signature policies
' File: fb_linter_const_return.bi
' Purpose: Review top-level Const on source value-returning declarations.
' Responsibilities: Native qualifiers, ByRef/override exclusions and source origins.
' This file intentionally does NOT remove Const or rewrite declarations.
#Ifndef FB_LINTER_CONST_RETURN_BI
#Define FB_LINTER_CONST_RETURN_BI
#Include Once "fb_linter_callback_inputs.bi"

Const CONST_RETURN_WORK_LIMIT As LongInt = 32000000
Const CONST_RETURN_SITE_LIMIT As LongInt = 100000

' -------------------------------------------------------------------------
' Complete source result types and declaration identities
' -------------------------------------------------------------------------

Private Function ConstReturnIdentity(ByVal SymbolId As LongInt, ByRef FailureText As String) As LongInt
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then
        FailureText = "Const return symbol identity is unavailable": Return 0
    End If
    SymbolId = ContractSymbols(SymbolId).CanonicalId
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then
        FailureText = "Const return canonical identity is unavailable": Return 0
    End If
    Return SymbolId
End Function

Private Function ConstReturnTarget(ByVal SymbolId As LongInt, ByRef FailureText As String) As Integer
    With ContractSymbols(SymbolId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse .OriginText <> "source" Then Return 0
        If Schema20Choice(.ProcedureKind, "|function|property-get|operator|") = 0 Then Return 0
        Dim As String Identity = LTrim(Str(SymbolId))
        Dim As LongInt SymbolRow = Schema27Find("S", Identity)
        Dim As LongInt FinalTypeRow = Schema27Find("T", Identity)
        Dim As LongInt TypeRow = Schema27Find("NT", "symbol", Identity, "value")
        Dim As LongInt PrototypeRow = Schema27Find("F", Identity)
        ' S establishes identity before a complete result type is necessarily
        ' known. T is the compiler's final type update and the contract loader
        ' uses it too; comparing against an early S can reject valid definitions.
        If SymbolRow = 0 OrElse FinalTypeRow = 0 OrElse TypeRow = 0 OrElse PrototypeRow = 0 OrElse _
           Schema27Number(FinalTypeRow, 6) <> .DataTypeId Then
            FailureText = "Const return source signature facts are incomplete": Return 0
        End If
        Dim As LongInt Depth = (.DataTypeId And &H1E0) Shr 5
        Dim As String Qualifiers = Schema27Value(TypeRow, 8)
        Dim As Integer TopConst = ((.DataTypeId And FBLINT_SEMANTIC_DATATYPE_CONST) <> 0)
        If Schema27Number(TypeRow, 6) <> Depth OrElse Len(Qualifiers) <> Depth + 1 OrElse _
           ((Left(Qualifiers, 1) = "1") <> TopConst) Then
            FailureText = "Const return qualifier projections disagree": Return 0
        End If
        ' S/T/NT describe the complete source result. F's ABI result can drop
        ' UDT Const or add a hidden ByRef indirection and is not that type.
        If .ReturnByRef OrElse .OverrideId > 0 OrElse TopConst = 0 Then Return 0
    End With
    Return -1
End Function

Private Function ConstReturnSite(ByRef Header As ProcedureAbiInput, ByVal SymbolId As LongInt, _
    ByRef Site As FormalSpanFinding, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt DeclarationSlot = ContractSymbols(SymbolId).FirstDeclaration, Visits
    Do While DeclarationSlot > 0
        WorkLeft -= 1: Visits += 1
        If WorkLeft < 0 OrElse DeclarationSlot > ContractDeclarationCount OrElse Visits > ContractDeclarationCount Then
            FailureText = "Const return declaration lookup exceeded its bound": Return 0
        End If
        With ContractDeclarations(DeclarationSlot - 1)
            If .StatementId = Schema27Number(Header.StatementRow, 1) Then
                Dim As AssignmentStorage Origin
                Origin.LocationRow = Schema27Find("LOC", "binding", LTrim(Str(.BindingOrdinal)), "range")
                If Schema27Value(Origin.LocationRow, 11) <> "mapped" Then
                    FailureText = "Const return declaration binding location is missing": Return 0
                End If
                Return SelfAssignmentSite(Origin, Site, WorkLeft, FailureText)
            End If
            DeclarationSlot = .NextDeclaration
        End With
    Loop
    Dim As AssignmentStorage Origin
    Dim As String RoleText = Schema27Value(Header.PropertyRow, 3)
    Origin.LocationRow = Schema27Find("LOC", "source-context", LTrim(Str(Header.SourceId)), RoleText)
    Origin.MacroOriginRow = Schema27Find("MR", "symbol", Schema27Value(Header.PropertyRow, 2), RoleText)
    ' Operators have no identifier spelling and consequently no name binding
    ' or named ABI-header range. Their parser-owned opening token is still an
    ' exact definition site, including a macro's real invocation when expanded.
    If Origin.LocationRow = 0 AndAlso Origin.MacroOriginRow = 0 Then
        Dim As String StatementText = Schema27Value(Header.StatementRow, 1)
        Origin.LocationRow = Schema27Find("LOC", "statement", StatementText, "opening-token")
        Origin.MacroOriginRow = Schema27Find("MR", "statement", StatementText, "start")
    End If
    Return SelfAssignmentSite(Origin, Site, WorkLeft, FailureText)
End Function

' -------------------------------------------------------------------------
' Definition boundaries and the upstream IgnoreMacros policy
' -------------------------------------------------------------------------

Private Function ConstReturnMacroBoundary(ByVal BlockRow As LongInt, ByVal HeaderRow As LongInt, _
    ByRef FailureText As String) As Integer
    If BlockRow = 0 Then
        ' An abstract prototype has no body. Its complete declaration is the
        ' boundary, including an expanded result type at the end of its header.
        Dim As String StatementText = Schema27Value(HeaderRow, 1)
        Dim As LongInt StartMacro = Schema27Find("MR", "statement", StatementText, "start")
        Dim As LongInt EndMacro = Schema27Find("MR", "statement", StatementText, "end")
        Dim As LongInt Opening = Schema27Find("LOC", "statement", StatementText, "opening-token")
        Dim As LongInt RangeRow = Schema27Find("LOC", "statement", StatementText, "range")
        If (StartMacro = 0 AndAlso Schema27Value(Opening, 11) <> "mapped") OrElse _
           (EndMacro = 0 AndAlso Schema27Value(RangeRow, 11) <> "mapped") Then
            FailureText = "Const return prototype boundaries are unavailable": Return 0
        End If
        Return StartMacro > 0 OrElse EndMacro > 0
    End If
    Dim As String Identity = Schema27Value(BlockRow, 1)
    Dim As LongInt Closing = Schema27Find("BEND", Identity)
    Dim As LongInt StartMacro = Schema27Find("MR", "construct", Identity, "start")
    Dim As LongInt EndMacro = Schema27Find("MR", "construct", Identity, "end")
    Dim As LongInt Opening = Schema27Find("LOC", "statement", Schema27Value(HeaderRow, 1), "opening-token")
    Dim As LongInt Ending = Schema27Find("LOC", "statement", Schema27Value(Closing, 2), "opening-token")
    ' BLK/BEND's older coordinates can be logically remapped by #LINE. Exact
    ' LOC token spans remain physical, so a false legacy physical flag alone
    ' does not imply expansion or missing source evidence.
    If Closing = 0 OrElse (StartMacro = 0 AndAlso Schema27Value(Opening, 11) <> "mapped") OrElse _
       (EndMacro = 0 AndAlso Schema27Value(Ending, 11) <> "mapped") Then
        FailureText = "Const return definition boundaries are unavailable": Return 0
    End If
    Return StartMacro > 0 OrElse EndMacro > 0
End Function

Sub RunConstReturnChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-RET-011"
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled(RuleId, "ret") = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: Const return policy requires native signature/construct facts for " + RootPath: Exit Sub
    End If
    Dim As String Capabilities(0 To 2) = {"procedure-typing-inputs", "procedure-callback-inputs", "macro-reference-origins"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Slot As Integer = 0 To UBound(Capabilities)
            If ExpressionReceiptCapability(ModuleOrdinal, Capabilities(Slot)) = 0 Then
                RecordAnalysisFailure "fb-linter: Const return policy requires " + Capabilities(Slot) + " for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    Dim As ProcedureAbiInput Headers()
    Dim As CallbackConventionInput Callbacks()
    Dim As LongInt HeaderCount, CallbackCount
    If IndexProcedureCallbacks(Headers(), HeaderCount, Callbacks(), CallbackCount) = 0 Then
        RecordAnalysisFailure "fb-linter: Const return header coverage is incomplete for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = CONST_RETURN_WORK_LIMIT, Blocks(), Definitions()
    Dim As UByte Seen()
    ReDim Blocks(0 To Schema27RowCount), Definitions(0 To UBound(ContractSymbols)), Seen(0 To UBound(ContractSymbols))
    Dim As String FailureText
    Dim As LongInt RowIndex = Schema27First("BLK")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "Const return body index budget exceeded": Exit Do
        If Schema27Value(RowIndex, 5) = "procedure" Then
            Dim As LongInt HeaderRow = Schema27Find("ST", Schema27Value(RowIndex, 3))
            If HeaderRow > 0 Then
                If Blocks(HeaderRow) > 0 Then FailureText = "Const return body ownership is ambiguous": Exit Do
                Blocks(HeaderRow) = RowIndex
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As LongInt = 1 To HeaderCount
        If Len(FailureText) Then Exit For
        Dim As LongInt SymbolId = ConstReturnIdentity(Schema27Number(Headers(Slot).SymbolRow, 1), FailureText)
        If SymbolId = 0 Then Exit For
        If Headers(Slot).RoleText = "definition" Then
            If Definitions(SymbolId) > 0 Then FailureText = "Const return definition identity is ambiguous": Exit For
            Definitions(SymbolId) = Slot
        End If
    Next Slot
    Dim As FormalSpanFinding Pending()
    ReDim Pending(0 To 31)
    Dim As LongInt PendingCount
    For Slot As LongInt = 1 To HeaderCount
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        With Headers(Slot)
            Dim As LongInt SymbolId = ConstReturnIdentity(Schema27Number(.SymbolRow, 1), FailureText)
            If SymbolId = 0 Then Exit For
            If .RoleText <> "definition" Then
                ' A source-only prototype still constrains uses of the returned
                ' value. Prefer an available definition so a declaration pair
                ' produces one finding, but do not require a body or ABSTRACT.
                If Definitions(SymbolId) > 0 Then Continue For
            End If
            If Seen(SymbolId) Then Continue For
            Seen(SymbolId) = 1
            Dim As Integer Eligible = ConstReturnTarget(SymbolId, FailureText)
            If Len(FailureText) Then Exit For
            If Eligible = 0 Then Continue For
            Dim As LongInt BlockRow = Blocks(.StatementRow)
            If .RoleText = "definition" AndAlso (BlockRow = 0 OrElse Schema27Number(BlockRow, 4) <> SymbolId) Then
                FailureText = "Const return definition body is unavailable": Exit For
            End If
            Dim As Integer HasMacro = ConstReturnMacroBoundary(BlockRow, .StatementRow, FailureText)
            If Len(FailureText) Then Exit For
            If Options.ConstReturnIgnoreMacros AndAlso HasMacro Then Continue For
            If PendingCount >= CONST_RETURN_SITE_LIMIT Then FailureText = "Const return finding limit exceeded": Exit For
            If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
            If ConstReturnSite(Headers(Slot), SymbolId, Pending(PendingCount), WorkLeft, FailureText) = 0 Then Exit For
            PendingCount += 1
        End With
    Next Slot
    If WorkLeft < 0 Then FailureText = "Const return traversal budget exceeded"
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String MessageText = "Value result is Const-qualified at the top level. Review whether restricting uses of the returned temporary is intentional; removing Const can change permitted member calls. Keep all declarations consistent. No automatic signature edit."
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: Const return publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, MessageText, "ret", SEVERITY_INFO
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_const_return.bi
