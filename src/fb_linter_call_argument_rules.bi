' Project: fb-linter
' File: fb_linter_call_argument_rules.bi
' Purpose: Review variadic calls, Boolean literals and named permutations.
' Responsibilities: Native formal slots, original inputs and atomic publication.
' This file intentionally does NOT split calls or recover source signatures.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_CALL_ARGUMENT_RULES_BI
#Define FB_LINTER_CALL_ARGUMENT_RULES_BI
#Include Once "fb_linter_call_api_inputs.bi"

Private Function CallApiStage(ByRef Site As FormalSpanFinding, ByRef RuleId As String, _
    ByRef MessageText As String, Pending() As FormalSpanFinding, Rules() As String, Messages() As String, _
    ByRef PendingCount As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    WorkLeft -= Len(MessageText) + 1
    If WorkLeft < 0 Then FailureText = "API call finding storage exceeds work budget": Return 0
    If PendingCount > UBound(Pending) Then
        Dim As LongInt Capacity = (UBound(Pending) + 1) * 2
        ReDim Preserve Pending(0 To Capacity - 1)
        ReDim Preserve Rules(0 To Capacity - 1): ReDim Preserve Messages(0 To Capacity - 1)
    End If
    Pending(PendingCount) = Site: Rules(PendingCount) = RuleId: Messages(PendingCount) = MessageText
    If Site.LineNumber = 0 Then Messages(PendingCount) += " Expanded call has no physical reporting range."
    PendingCount += 1
    Return -1
End Function

Private Function CallApiPermutation(ByVal ProcedureId As LongInt, Inputs() As LongInt, PreviousRows() As LongInt, _
    ByRef MessageText As String, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt Count = ContractSymbols(ProcedureId).ExplicitCount
    If Count < 2 Then Return 0
    WorkLeft -= Count
    If WorkLeft < 0 Then FailureText = "API parameter naming budget exceeded": Return 0
    Dim As String Names(), ActualOrder, ExpectedOrder
    Dim As UByte Used()
    ReDim Names(0 To Count - 1): ReDim Used(0 To Count - 1)
    Dim As LongInt Slot = ContractSymbols(ProcedureId).FirstParameter
    Do While Slot > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "API formal naming budget exceeded": Return 0
        With ContractParameters(Slot - 1)
            If .ModeText = "vararg" OrElse Inputs(.Ordinal) = 0 Then Return 0
            If ContractSymbols(.SymbolId).HasDeclaredParameterName Then
                Names(.Ordinal) = UCase(ContractSymbols(.SymbolId).DeclaredParameterName)
            Else
                Names(.Ordinal) = UCase(ContractSymbols(.SymbolId).NameText)
            End If
            If Len(Names(.Ordinal)) = 0 Then Return 0
            Slot = .NextParameter
        End With
    Loop
    Dim As Integer Changed
    For Ordinal As LongInt = 0 To Count - 1
        Dim As String InputName = CallApiInputName(Inputs(Ordinal), WorkLeft, FailureText, PreviousRows())
        If Len(InputName) = 0 OrElse Len(FailureText) Then Return 0
        Dim As LongInt Matched = -1
        For Candidate As LongInt = 0 To Count - 1
            WorkLeft -= Len(InputName) + Len(Names(Candidate)) + 1
            If WorkLeft < 0 Then FailureText = "API permutation matching budget exceeded": Return 0
            If InputName = Names(Candidate) Then
                If Matched >= 0 Then Return 0
                Matched = Candidate
            End If
        Next Candidate
        If Matched < 0 Then Return 0
        If Used(Matched) Then Return 0
        Used(Matched) = 1
        If Matched <> Ordinal Then Changed = -1
        If Ordinal > 0 Then ActualOrder += ", ": ExpectedOrder += ", "
        ActualOrder += InputName: ExpectedOrder += Names(Ordinal)
    Next Ordinal
    If Changed = 0 Then Return 0
    MessageText = "Argument names (" + ActualOrder + ") match the resolved callee's parameters (" + _
        ExpectedOrder + ") in a different order; review whether this positional permutation is intentional."
    Return -1
End Function

' -------------------------------------------------------------------------
' Complete native evidence before publishing findings
' -------------------------------------------------------------------------

Sub RunCallArgumentRuleChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SemanticCallApiRulesEnabled() = 0 Then Exit Sub
    Dim As Integer CheckVariadic = SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-API-007", "api")
    Dim As Integer CheckOrder = (Options.Profile = "strict" OrElse SelectedRuleCount > 0) AndAlso RuleIsEnabled("FBL-API-011", "api")
    If CheckVariadic = 0 AndAlso CheckOrder = 0 Then Exit Sub
    Dim As String FailureText
    If CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        FailureText = "API calls require complete compiler interfaces"
    Else
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            Dim As String ModuleId = LTrim(Str(ModuleOrdinal))
            If Schema27Value(Schema27Find("CAP", ModuleId, "lowered-ast"), 3) <> "available" OrElse _
               Schema27Value(Schema27Find("CAP", ModuleId, "source-call-bindings"), 3) <> "available" Then
                FailureText = "API selected source call observations are unavailable": Exit For
            End If
            If CheckOrder Then
                If Schema27Value(Schema27Find("CAP", ModuleId, "selected-call-argument-inputs"), 3) <> "available" OrElse _
                   Schema27Value(Schema27Find("CAP", ModuleId, "parsed-constant-symbols"), 3) <> "available" OrElse _
                   Schema27Value(Schema27Find("CAP", ModuleId, "bound-expression-symbols"), 3) <> "available" Then
                    FailureText = "API original argument identities are unavailable": Exit For
                End If
            End If
        Next ModuleOrdinal
    End If
    If Len(FailureText) Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As ParameterApiIndex Context
    Dim As LongInt WorkLeft = FormalSpanWorkBudget(), PendingCount
    If IndexParameterApis(Context, 0, WorkLeft, FailureText, -1) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As LongInt Bindings(), Inputs(), PreviousRows()
    Dim As UByte SourceInputs()
    ReDim Bindings(0 To UBound(ContractNodes))
    ReDim SourceInputs(0 To UBound(ContractNodes)): ReDim PreviousRows(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "API call binding budget exceeded": Exit Do
        If Schema27Value(RowIndex, 1) = "expression" AndAlso Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "parsed-expression-source" Then
            Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 2))
            Dim As LongInt Previous = Schema27Find("E", Schema27Value(RowIndex, 4))
            If ExpressionRow = 0 OrElse Previous = 0 OrElse PreviousRows(ExpressionRow) > 0 Then
                FailureText = "API original input predecessor is missing or repeated": Exit Do
            End If
            PreviousRows(ExpressionRow) = Previous
        ElseIf Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "expression" AndAlso _
               Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            If NodeId < 1 OrElse NodeId > UBound(SourceInputs) Then FailureText = "API source input identity is invalid": Exit Do
            If ContractNodes(NodeId).ClassId = 22 Then SourceInputs(NodeId) = 1
        ElseIf Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "binding" AndAlso _
           Schema27Value(RowIndex, 5) = "source-binding" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            If NodeId < 1 OrElse NodeId > UBound(Bindings) Then FailureText = "API call binding identity is invalid": Exit Do
            Bindings(NodeId) = Schema27Number(RowIndex, 4)
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As FormalSpanFinding Pending(), Site
    Dim As String Rules(), Messages()
    ReDim Pending(0 To 31): ReDim Rules(0 To 31): ReDim Messages(0 To 31)
    For CallId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "API call work budget exceeded": Exit For
        If Len(FailureText) Then Exit For
        With ContractNodes(CallId)
            If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then Continue For
            Dim As LongInt ProcedureId
            Select Case .CallKind
            Case "direct": ProcedureId = .SymbolId
            Case "virtual": ProcedureId = .StaticTargetId
            Case Else: Continue For
            End Select
            If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then
                FailureText = "API selected call target is invalid": Exit For
            End If
            If ParameterApiProcedure(ProcedureId) = 0 Then Continue For
            Dim As Integer SiteStatus = CallApiCallSite(RootPath, CallId, Bindings(), Site, FailureText)
            If SiteStatus = 0 Then Exit For
            If SiteStatus > 0 Then Continue For
            Dim As String MessageText
            If CheckVariadic AndAlso ContractSymbols(ProcedureId).CallingConvention = "cdecl" Then
                If VariadicDefinitionMarker(ProcedureId, WorkLeft, FailureText) Then
                    MessageText = "Call targets a compiler-selected Cdecl variadic procedure; arguments after the fixed parameters are not checked against typed formal slots. Review the external contract carefully."
                    If CallApiStage(Site, "FBL-API-007", MessageText, Pending(), Rules(), Messages(), PendingCount, WorkLeft, FailureText) = 0 Then Exit For
                End If
            End If
            If Len(FailureText) Then Exit For
            ' Boolean inputs have one publisher in fb_linter_boolean_api.bi.
            If CheckOrder = 0 Then Continue For
            If CallApiArguments(CallId, ProcedureId, Context, Inputs(), SourceInputs(), WorkLeft, FailureText) = 0 Then Exit For
            If Len(FailureText) Then Exit For
            If CheckOrder AndAlso CallApiPermutation(ProcedureId, Inputs(), PreviousRows(), MessageText, WorkLeft, FailureText) Then
                If CallApiStage(Site, "FBL-API-011", MessageText, Pending(), Rules(), Messages(), PendingCount, WorkLeft, FailureText) = 0 Then Exit For
            End If
        End With
    Next CallId
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If PendingCount > 0 AndAlso Len(FailureText) = 0 Then _
        DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount > 0 Then
        BeginFindingPublicationPlan WorkLeft
        For Slot As LongInt = 0 To PendingCount - 1
            If PlanFindingPublication(Pending(Slot).Path, _
               Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
               Rules(Slot), Messages(Slot)) = 0 Then Exit For
        Next Slot
        If FinishFindingPublicationPlan() = 0 Then
            RecordAnalysisFailure "fb-linter: API call publication budget exceeded for " + RootPath: Exit Sub
        End If
    End If
    For Slot As LongInt = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, Rules(Slot), Messages(Slot), "api"
    Next Slot
End Sub

#EndIf
' end of fb_linter_call_argument_rules.bi
