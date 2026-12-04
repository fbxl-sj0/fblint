' Project: fb-linter public boundary policies
' File: fb_linter_public_boundary_test_rules.bi
' Purpose: Request failure-path tests for explicitly public fallible boundaries.
' Responsibilities: Original visibility, typed results and selected output formals.
' This file intentionally does NOT claim test absence or infer error handling from source text.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_PUBLIC_BOUNDARY_TEST_RULES_BI
#Define FB_LINTER_PUBLIC_BOUNDARY_TEST_RULES_BI
#Include Once "fb_linter_semantic_source_policy.bi"

Private Function PublicBoundaryNeedsFailureTests(ByVal ProcedureId As LongInt, ByRef WorkLeft As LongInt) As Integer
    With ContractSymbols(ProcedureId)
        If (.DataTypeId And 511) = 32 OrElse InStr(UCase(.NameText), "FALLIBLE") Then Return -1
        Dim As LongInt ParameterSlot = .FirstParameter, Visits
        Do While ParameterSlot > 0
            WorkLeft -= 1: Visits += 1
            If WorkLeft < 0 OrElse ParameterSlot > ContractParameterCount OrElse Visits > ContractParameterCount Then WorkLeft = -1: Return 0
            With ContractParameters(ParameterSlot - 1)
                If .ModeText = "byref" AndAlso .Ordinal >= 0 Then
                    Dim As LongInt SymbolId = .VariableId
                    If SymbolId = 0 Then SymbolId = .SymbolId
                    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then WorkLeft = -1: Return 0
                    Dim As String NameText = UCase(ContractSymbols(SymbolId).NameText)
                    WorkLeft -= Len(NameText): If WorkLeft < 0 Then Return 0
                    If InStr(NameText, "OUTPUT") Then Return -1
                End If
                ParameterSlot = .NextParameter
            End With
        Loop
    End With
    Return 0
End Function

Sub RunSemanticPublicBoundaryTestChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse RuleIsEnabled("FBL-TEST-003", "test") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        If Options.RequireSemantic OrElse SelectedRuleCount > 0 Then _
            RecordAnalysisFailure "fb-linter: public test policy requires complete compiler declarations for " + RootPath
        Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If ProcedureInputAvailable(ModuleOrdinal) = 0 Then
            RecordAnalysisFailure "fb-linter: original public header inputs are unavailable for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As ProcedureTypeInput Headers()
    Dim As LongInt HeaderCount
    If IndexProcedureTypes(Headers(), HeaderCount) = 0 Then
        RecordAnalysisFailure "fb-linter: public test header inputs are incomplete for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = FormalSpanWorkBudget(), ByteCount
    Dim As String FailureText, SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As PrivateUseFinding Pending()
    Dim As LongInt PendingCount
    ReDim Pending(0 To 31)
    For Slot As LongInt = 1 To HeaderCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        With Headers(Slot)
            If .RoleText <> "definition" OrElse .KindText <> "function" OrElse .VisibilityText <> "public" Then Continue For
            Dim As LongInt ProcedureId = Schema27Number(.SymbolRow, 1)
            If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then FailureText = "public test procedure is unavailable": Exit For
            If PublicBoundaryNeedsFailureTests(ProcedureId, WorkLeft) = 0 Then Continue For
            Dim As String StatementText = Schema27Value(.StatementRow, 1)
            Dim As AssignmentStorage Origin
            Origin.LocationRow = Schema27Find("LOC", "statement", StatementText, "opening-token")
            Origin.MacroOriginRow = Schema27Find("MR", "statement", StatementText, "start")
            Dim As FormalSpanFinding Site
            If SelfAssignmentSite(Origin, Site, WorkLeft, FailureText) = 0 Then FailureText = "public test boundary has no physical reporting origin": Exit For
            If CompilerPolicySdkSource(Site.Path) = 0 Then _
                PrivateUseAppend Pending(), PendingCount, Site, "FBL-TEST-003", _
                "Compiler-resolved public function has an opaque pointer result or an explicit fallible/output naming policy; cover failure and output-error cases in its tests.", WorkLeft
        End With
    Next Slot
    If WorkLeft < 0 Then FailureText = "public test policy traversal budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: public test publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText, "test"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_public_boundary_test_rules.bi
