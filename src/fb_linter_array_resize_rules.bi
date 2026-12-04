' Project: fb-linter
' File: fb_linter_array_resize_rules.bi
' Purpose: Review compiler-selected array resizing in accepted loops.
' Responsibilities: Runtime identity, original upper bounds and loop nesting.
' This file intentionally does NOT guess array names, contents or prior capacity.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_ARRAY_RESIZE_RULES_BI
#Define FB_LINTER_ARRAY_RESIZE_RULES_BI

Private Function ArrayResizeRuntime(ByVal NodeId As LongInt) As Integer
    With ContractNodes(NodeId)
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL OrElse .CallKind <> "runtime" Then Return 0
        Dim As LongInt ProcedureId = .SymbolId
        If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then Return 0
        With ContractSymbols(ProcedureId)
            If .OriginText <> "runtime" OrElse .CallingConvention <> "cdecl" OrElse .ExplicitCount <> 6 Then Return 0
            Select Case .AliasText
            Case "fb_ArrayRedimEx", "fb_ArrayRedimObj": Return 1
            Case "fb_ArrayRedimPresvEx", "fb_ArrayRedimPresvObj": Return 2
            End Select
        End With
    End With
    Return 0
End Function

Private Function ArrayResizeLoopDepth(ByVal StatementRow As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(StatementRow, 3))
    Dim As Integer LoopDepth
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse BlockRow = 0 Then Return LoopDepth
        Select Case Schema27Value(BlockRow, 5)
        Case "for", "while", "do": LoopDepth += 1
        Case "procedure": Return LoopDepth
        End Select
        BlockRow = Schema27Find("BLK", Schema27Value(BlockRow, 2))
    Next Depth
    WorkLeft = -1
    Return 0
End Function

Private Function ArrayResizeBound(ByVal ExpressionRow As LongInt, OriginHeads() As LongInt, _
    NextOrigins() As LongInt, ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > NUMERIC_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    ExpressionRow = ExpressionParsedResult(ExpressionRow, OriginHeads(), NextOrigins(), WorkLeft)
    ExpressionRow = NumericUngroup(ExpressionRow, WorkLeft)
    If ExpressionRow = 0 Then Return 0
    Dim As ConversionNumericType BoundType
    If NumericSemanticExpressionType(ExpressionRow, BoundType) = 0 OrElse BoundType.IsFloating Then Return 0
    Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
    If Schema27Value(OperandRow, 2) <> "binary" Then Return 0
    Dim As LongInt LeftRow = Schema27Find("E", Schema27Value(OperandRow, 4))
    Dim As LongInt RightRow = Schema27Find("E", Schema27Value(OperandRow, 5))
    Dim As String OperationText = Schema27Value(OperandRow, 3)
    If OperationText = "add" Then
        If ForSemanticOne(LeftRow) Then
            If ArrayResizeBound(RightRow, OriginHeads(), NextOrigins(), WorkLeft, Depth + 1) = 2 Then Return 2
            If NumericSemanticValue(RightRow) = 0 Then Return 1
        ElseIf ForSemanticOne(RightRow) Then
            If ArrayResizeBound(LeftRow, OriginHeads(), NextOrigins(), WorkLeft, Depth + 1) = 2 Then Return 2
            If NumericSemanticValue(LeftRow) = 0 Then Return 1
        End If
    ElseIf OperationText = "multiply" OrElse OperationText = "shift-left" Then
        Dim As ULongInt Magnitude
        Dim As Integer NegativeValue
        If NumericSemanticInteger(RightRow, Magnitude, NegativeValue) AndAlso NegativeValue = 0 Then
            If (OperationText = "multiply" AndAlso Magnitude > 1) OrElse _
               (OperationText = "shift-left" AndAlso Magnitude > 0 AndAlso Magnitude < 64) Then Return 2
        End If
        If OperationText = "multiply" AndAlso NumericSemanticInteger(LeftRow, Magnitude, NegativeValue) AndAlso _
           NegativeValue = 0 AndAlso Magnitude > 1 Then Return 2
    End If
    Return 0
End Function

Sub RunArrayResizeChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse _
       (RuleIsEnabled("FBL-LOOP-009", "loop") = 0 AndAlso RuleIsEnabled("FBL-ARR-008", "arr") = 0 AndAlso RuleIsEnabled("FBL523", "arrays") = 0) Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "selected-call-argument-inputs"), 3) <> "available" Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: original array resize bounds are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    Dim As CompilerControlBlock Blocks()
    Dim As LongInt BlockCount, FlowWork
    Dim As String FailureText
    If IndexCompilerControlFlow(Blocks(), BlockCount, FlowWork, FailureText) = 0 Then _
        RecordAnalysisFailure "fb-linter: array resize " + FailureText + " for " + RootPath: Exit Sub
    Dim As LongInt WorkLeft = NUMERIC_SEMANTIC_WORK_LIMIT - (CONTROL_FLOW_WORK_LIMIT - FlowWork)
    Dim As LongInt MaxExpressionId
    Dim As LongInt Reachable()
    Dim As UByte UnknownPhases(), NoReturnProcedures()
    If ApplyCompilerNoReturnCalls(Blocks(), BlockCount, Reachable(), UnknownPhases(), NoReturnProcedures(), WorkLeft) = 0 Then _
        RecordAnalysisFailure "fb-linter: array resize reachability is incomplete for " + RootPath: Exit Sub
    Dim As LongInt OriginHeads(), NextOrigins()
    Dim As UByte Unevaluated(), Pending()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    ReDim Pending(0 To Schema27RowCount)
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        Dim As Integer RuntimeKind = ArrayResizeRuntime(NodeId)
        If RuntimeKind = 0 Then Continue For
        Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
        Dim As LongInt Slot = Schema27Rows(Schema27Find("N", LTrim(Str(NodeId)))).WorkOrdinal
        If PhaseRow = 0 OrElse Schema27Number(PhaseRow, 4) <> 1 OrElse Slot < 1 OrElse UnknownPhases(PhaseRow) OrElse Reachable(Slot) = 0 Then Continue For
        Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", LTrim(Str(NodeId))), 3))
        Dim As Integer LoopDepth = ArrayResizeLoopDepth(StatementRow, WorkLeft)
        If LoopDepth < 1 Then Continue For
        Dim As ULongInt Dimensions
        Dim As Integer NegativeValue
        If MemorySizeInteger(MemorySemanticUnwrap(MemorySizeArgument(NodeId, 4, WorkLeft), WorkLeft), Dimensions, NegativeValue) = 0 OrElse _
           NegativeValue OrElse Dimensions < 1 OrElse Dimensions > 8 Then Continue For
        Dim As LongInt CountRow = Schema27Find("K", "node", LTrim(Str(NodeId)), "argument-count")
        If Schema27Number(CountRow, 4) <> 5 + 2 * Dimensions Then Continue For
        Dim As LongInt ParameterIndex = ContractParameterAt(ContractNodes(NodeId).SymbolId, 5)
        If ParameterIndex < 0 OrElse ContractParameters(ParameterIndex).ModeText <> "vararg" Then Continue For
        Dim As LongInt ArgumentId = ContractNodes(NodeId).RightId
        Dim As Integer HasUnitGrowth, HasGeometricGrowth, ValidBounds = -1
        ' FBC's cdecl ARG chain is in reverse call order. These four selected
        ' runtime contracts end with lower/upper pairs, so each even chain
        ' offset is an upper bound. Dimension count bounds the traversal.
        For BoundIndex As Integer = 0 To CInt(Dimensions * 2) - 1
            WorkLeft -= 1
            If WorkLeft < 0 OrElse ArgumentId < 1 OrElse ArgumentId > UBound(ContractNodes) Then ValidBounds = 0: Exit For
            If ContractNodes(ArgumentId).ClassId <> 22 OrElse ContractNodes(ArgumentId).SymbolId <> ContractParameters(ParameterIndex).SymbolId Then ValidBounds = 0: Exit For
            If (BoundIndex Mod 2) = 0 Then
                Dim As LongInt InputRow = Schema27Find("E", Schema27Value(Schema27Find("K", "node", LTrim(Str(ArgumentId)), "call-argument-expression"), 4))
                Dim As Integer BoundKind = ArrayResizeBound(InputRow, OriginHeads(), NextOrigins(), WorkLeft)
                If BoundKind = 1 Then HasUnitGrowth = -1
                If BoundKind = 2 Then HasGeometricGrowth = -1
            End If
            ArgumentId = ContractNodes(ArgumentId).RightId
        Next BoundIndex
        If ValidBounds = 0 OrElse HasGeometricGrowth Then Continue For
        If LoopDepth > 1 Then Pending(StatementRow) Or= 1
        If RuntimeKind = 2 Then Pending(StatementRow) Or= 4
        If RuntimeKind = 2 AndAlso HasUnitGrowth Then Pending(StatementRow) Or= 2
    Next NodeId
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: array resize work budget exceeded for " + RootPath: Exit Sub
    For StatementRow As LongInt = 1 To UBound(Pending)
        Dim As String SitePath
        Dim As Integer SiteLine, SiteColumn
        If Pending(StatementRow) = 0 Then Continue For
        EmptyBodyReportSite RootPath, StatementRow, SitePath, SiteLine, SiteColumn
        If Pending(StatementRow) And 4 Then ConstantReportAt SitePath, SiteLine, SiteColumn, "FBL523", _
            "compiler-selected ReDim Preserve occurs inside a loop without observed geometric capacity growth; review repeated allocation and copying.", "arrays"
        If Pending(StatementRow) And 1 Then ConstantReportAt SitePath, SiteLine, SiteColumn, "FBL-ARR-008", _
            "compiler-selected dynamic array resizing occurs inside nested loops; review allocation cost.", "arr"
        If Pending(StatementRow) And 2 Then ForSemanticReport RootPath, StatementRow, 0, "FBL-LOOP-009", _
            "compiler-selected ReDim Preserve uses an upper bound incremented by one inside a loop; review capacity growth."
    Next StatementRow
End Sub

#EndIf
' end of fb_linter_array_resize_rules.bi
