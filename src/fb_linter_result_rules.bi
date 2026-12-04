' Project: fb-linter function result policy
' File: fb_linter_result_rules.bi
' Purpose: Review accepted result writes and resolved self calls.
' Responsibilities: Original result inputs, compiler control flow and fresh sites.
' This file intentionally does NOT reconstruct return expressions or headers.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_RESULT_RULES_BI
#Define FB_LINTER_RESULT_RULES_BI
#Include Once "fb_linter_semantic_flow_facts.bi"

Type ResultProcedureFacts
    InputHead As LongInt
    AssignCount As LongInt
    ReturnCount As LongInt
    FirstAssign As LongInt
    FirstReturn As LongInt
    FirstBranch As LongInt
    AssemblyBody As Integer
    RecursiveCall As Integer
End Type

Function SemanticResultRulesEnabled() As Integer
    Return RuleIsEnabled("FBL-RET-001", "ret") OrElse RuleIsEnabled("FBL-RET-002", "ret") OrElse _
        RuleIsEnabled("FBL-RET-005", "ret") OrElse RuleIsEnabled("FBL-RET-006", "ret") OrElse _
        (SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-RET-009", "ret"))
End Function

' A source result write can be inside a nested scope without being conditional.
' Only accepted IF/SELECT constructs change the default-result style policy.
Private Function ResultStatementConditional(ByVal StatementRow As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(StatementRow, 3))
    Dim As LongInt Depth
    Do While BlockRow > 0
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > 256 Then WorkLeft = -1: Return 0
        Dim As String KindText = Schema27Value(BlockRow, 5)
        If KindText = "if" OrElse KindText = "select" Then Return -1
        If KindText = "procedure" Then Exit Do
        BlockRow = Schema27Find("BLK", Schema27Value(BlockRow, 2))
    Loop
    Dim As LongInt ParentRow = Schema27Find("ST", Schema27Value(StatementRow, 2))
    If ParentRow > 0 Then
        ' Single-line IF statements retain their children even when the parser
        ' does not push a lasting compound scope around the accepted arm.
        BlockRow = Schema27First("BLK")
        Do While BlockRow > 0
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            If Schema27Value(BlockRow, 3) = Schema27Value(ParentRow, 1) AndAlso _
               Schema27Value(BlockRow, 5) = "if" Then Return -1
            BlockRow = Schema27Rows(BlockRow).NextTag
        Loop
    End If
    Return 0
End Function

Sub RunSemanticResultChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SemanticResultRulesEnabled() = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: result policies require complete compiler ownership for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = FormalSpanWorkBudget(), ByteCount
    Dim As String FailureText
    Dim As FunctionResultInput Inputs()
    Dim As ProcedureTypeInput Headers()
    Dim As LongInt HeaderCount
    If IndexFunctionResultInputs(Inputs()) = 0 OrElse IndexProcedureTypes(Headers(), HeaderCount) = 0 Then
        RecordAnalysisFailure "fb-linter: result inputs are incomplete for " + RootPath: Exit Sub
    End If
    Dim As SemanticFlowIndex FlowIndex
    If SemanticFlowIndexBuild(FlowIndex, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    ' Index each fact once. A large source graph must not be scanned again for
    ' every function merely to count writes or find a selected self call.
    Dim As ResultProcedureFacts Facts()
    Dim As Long NextInputs()
    ReDim Facts(0 To Schema27RowCount), NextInputs(0 To Schema27RowCount)
    For InputSlot As LongInt = Schema27RowCount To 1 Step -1
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        With Inputs(InputSlot)
            If .PropertyRow = 0 Then Continue For
            Dim As LongInt ProcedureRow = Schema27Find("F", LTrim(Str(.ProcedureId)))
            NextInputs(InputSlot) = Facts(ProcedureRow).InputHead: Facts(ProcedureRow).InputHead = InputSlot
            If .StyleText = "return" Then
                Facts(ProcedureRow).ReturnCount += 1: Facts(ProcedureRow).FirstReturn = InputSlot
            Else
                Facts(ProcedureRow).AssignCount += 1: Facts(ProcedureRow).FirstAssign = InputSlot
            End If
        End With
    Next InputSlot
    Dim As LongInt FactRow = Schema27First("BLK")
    Do While FactRow > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As LongInt ProcedureRow = Schema27Find("F", Schema27Value(FactRow, 4))
        If ProcedureRow > 0 Then
            Dim As String KindText = Schema27Value(FactRow, 5)
            If KindText = "assembly" Then Facts(ProcedureRow).AssemblyBody = -1
            If (KindText = "if" OrElse KindText = "select") AndAlso Facts(ProcedureRow).FirstBranch = 0 Then _
                Facts(ProcedureRow).FirstBranch = Schema27Find("ST", Schema27Value(FactRow, 3))
        End If
        FactRow = Schema27Rows(FactRow).NextTag
    Loop
    FactRow = Schema27First("N")
    Do While FactRow > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As LongInt NodeId = Schema27Number(FactRow, 1)
        With ContractNodes(NodeId)
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL AndAlso .LeftId = 0 AndAlso .OwnerId > 0 AndAlso .SymbolId = .OwnerId Then
                Dim As LongInt ProcedureRow = Schema27Find("F", LTrim(Str(.OwnerId)))
                If ProcedureRow > 0 Then Facts(ProcedureRow).RecursiveCall = -1
            End If
        End With
        FactRow = Schema27Rows(FactRow).NextTag
    Loop
    Dim As DeclarationTypeFinding Pending()
    Dim As LongInt PendingCount
    ReDim Pending(0 To Schema27RowCount)
    For HeaderSlot As LongInt = 1 To HeaderCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        With Headers(HeaderSlot)
            If .RoleText <> "definition" OrElse .KindText <> "function" Then Continue For
            Dim As String ProcedureText = Schema27Value(.PropertyRow, 2)
            Dim As LongInt ProcedureId = Schema27Number(.PropertyRow, 2)
            Dim As LongInt ModuleOrdinal = Schema27Rows(.PropertyRow).ModuleOrdinal
            If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "function-result-inputs"), 3) <> "available" Then
                FailureText = "selected result policy requires function-result-inputs": Exit For
            End If
            Dim As LongInt SymbolRow = Schema27Find("T", ProcedureText)
            If (Schema27Number(SymbolRow, 11) And &h80) <> 0 Then Continue For ' NAKED has no normal result contract.
            Dim As LongInt ProcedureRow = Schema27Find("F", ProcedureText)
            Dim As LongInt AssignCount = Facts(ProcedureRow).AssignCount, ReturnCount = Facts(ProcedureRow).ReturnCount
            Dim As LongInt FirstAssign = Facts(ProcedureRow).FirstAssign, FirstReturn = Facts(ProcedureRow).FirstReturn
            Dim As LongInt FirstBranch = Facts(ProcedureRow).FirstBranch
            Dim As Integer AssemblyBody = Facts(ProcedureRow).AssemblyBody, RecursiveCall = Facts(ProcedureRow).RecursiveCall
            Dim As LongInt InputSlot = Facts(ProcedureRow).InputHead
            Do While InputSlot > 0
                WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
                With Inputs(InputSlot)
                    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-RET-009", "ret") AndAlso _
                       .StyleText = "return" AndAlso .ReferenceForm = "reference" AndAlso .VariableId > 0 Then
                        Dim As LongInt VariableRow = Schema27Find("T", LTrim(Str(.VariableId)))
                        Dim As LongInt ProcedureType = Schema27Find("T", ProcedureText), VariableType = Schema27Find("T", LTrim(Str(.VariableId)))
                        If (Schema27Number(VariableRow, 10) And FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF) <> 0 AndAlso _
                           (Schema27Number(VariableRow, 6) And FBLINT_SEMANTIC_DATATYPE_CONST) <> 0 AndAlso _
                           Schema27Value(VariableType, 6) = Schema27Value(ProcedureType, 6) AndAlso _
                           Schema27Value(VariableType, 7) = Schema27Value(ProcedureType, 7) Then
                            AddDeclarationTypeFinding Pending(), PendingCount, InputSlot, 0, 0, "FBL-RET-009", _
                                "ByRef function returns its Const ByRef parameter; a caller may supply a temporary that will not outlive the returned reference."
                        End If
                    End If
                End With
                InputSlot = NextInputs(InputSlot)
            Loop
            If AssemblyBody Then Continue For
            If AssignCount + ReturnCount = 0 AndAlso RuleIsEnabled("FBL-RET-001", "ret") Then _
                AddDeclarationTypeFinding Pending(), PendingCount, .StatementRow, 0, 0, "FBL-RET-001", "Compiler-confirmed function body never supplies a result value."
            If AssignCount > 0 AndAlso ReturnCount > 0 AndAlso RuleIsEnabled("FBL-RET-005", "ret") Then
                Dim As Integer InitialDefault = AssignCount = 1 AndAlso FirstAssign < FirstReturn AndAlso _
                    ResultStatementConditional(FirstAssign, WorkLeft) = 0 AndAlso (FirstBranch = 0 OrElse FirstAssign < FirstBranch)
                If InitialDefault = 0 Then AddDeclarationTypeFinding Pending(), PendingCount, .StatementRow, 0, 0, _
                    "FBL-RET-005", "Compiler-confirmed function mixes Return values and result-variable assignments."
            End If
            If RecursiveCall AndAlso FirstBranch = 0 AndAlso (Schema27Number(SymbolRow, 11) And 1) = 0 AndAlso _
               RuleIsEnabled("FBL-RET-006", "ret") Then AddDeclarationTypeFinding Pending(), PendingCount, .StatementRow, 0, 0, _
                    "FBL-RET-006", "Resolved self-recursive function has no accepted IF or SELECT base-case branch."
            If AssignCount > 0 AndAlso ReturnCount = 0 AndAlso RuleIsEnabled("FBL-RET-002", "ret") Then
                Dim As LongInt PhaseRow = Schema27First("PH")
                Do While PhaseRow > 0
                    WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
                    If Schema27Value(PhaseRow, 2) = ProcedureText AndAlso Schema27Number(PhaseRow, 4) = 1 Then Exit Do
                    PhaseRow = Schema27Rows(PhaseRow).NextTag
                Loop
                Dim As SemanticFlowGraph Graph
                Dim As SemanticFlowProblem Problem
                Dim As SemanticFlowSolution Solution
                If PhaseRow = 0 OrElse SemanticFlowGraphBuild(FlowIndex, Schema27Number(PhaseRow, 1), Graph, WorkLeft, FailureText) = 0 Then Exit For
                If Graph.HasUnknown = 0 AndAlso Graph.NodeCount > 0 Then
                    If SemanticFlowProblemInit(Graph, 1, SEMANTIC_FLOW_MUST, Problem) = 0 Then FailureText = "result flow initialization failed": Exit For
                    For NodeSlot As LongInt = 1 To Graph.NodeCount
                        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
                        Dim As LongInt StatementRow = Schema27Find("ST", LTrim(Str(Graph.Nodes(NodeSlot).StatementIdentity)))
                        If StatementRow > 0 AndAlso Inputs(StatementRow).PropertyRow > 0 Then
                            If SemanticFlowProblemSet(Problem, SEMANTIC_FLOW_GEN, NodeSlot, 1) = 0 Then WorkLeft = -1: Exit For
                        End If
                    Next NodeSlot
                    If SemanticFlowSolve(Graph, Problem, Solution, WorkLeft, FailureText) = 0 Then Exit For
                    Dim As Integer MissingResult
                    For EdgeSlot As LongInt = 1 To Graph.EdgeCount
                        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
                        With Graph.Edges(EdgeSlot)
                            If .TargetSlot = 0 AndAlso Graph.Nodes(.SourceSlot).Reachable Then
                                If SemanticFlowFact(Graph, Solution, .SourceSlot, 1, -1) = 0 Then MissingResult = -1
                            End If
                        End With
                    Next EdgeSlot
                    If MissingResult Then AddDeclarationTypeFinding Pending(), PendingCount, .StatementRow, 0, 0, "FBL-RET-002", _
                        "Compiler control flow reaches a function exit without a result assignment on every incoming path."
                End If
            End If
        End With
    Next HeaderSlot
    If WorkLeft < 0 Then FailureText = "result policy traversal budget exceeded"
    If Len(FailureText) OrElse PendingCount < 0 Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 1 To PendingCount
        With Pending(Slot)
            Dim As String SitePath = RootPath
            Dim As Integer SiteLine, SiteColumn
            EmptyBodyReportSite RootPath, .StatementRow, SitePath, SiteLine, SiteColumn
            If SiteLine < 1 OrElse PlanFindingPublication(SitePath, SiteLine, SiteColumn, .RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: result policy publication failed for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 1 To PendingCount
        With Pending(Slot)
            Dim As String SitePath = RootPath
            Dim As Integer SiteLine, SiteColumn
            EmptyBodyReportSite RootPath, .StatementRow, SitePath, SiteLine, SiteColumn
            ConstantReportAt SitePath, SiteLine, SiteColumn, .RuleId, .MessageText, "ret"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_result_rules.bi
