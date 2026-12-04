' Project: fb-linter redundant branch conditions
' File: fb_linter_redundant_conditions.bi
' Purpose: Prove local integer truth facts at nested IF conditions.
' Responsibilities: Original operands, true-arm ancestry, storage effects and flow.
' This file intentionally does NOT parse predicates or rewrite operand effects.
#Ifndef FB_LINTER_REDUNDANT_CONDITIONS_BI
#Define FB_LINTER_REDUNDANT_CONDITIONS_BI

Const REDUNDANT_CONDITION_WORK_LIMIT As LongInt = 48000000
Const REDUNDANT_CONDITION_SYMBOL_LIMIT As Integer = 64
Const REDUNDANT_CONDITION_FINDING_LIMIT As LongInt = 4096

Type RedundantConditionWrite
    SymbolId As LongInt
    FlowSlot As LongInt
    NextWrite As LongInt
End Type

Private Function RedundantConditionSymbol(ByVal ExpressionRow As LongInt, ByVal ProcedureId As LongInt, _
    ByRef Graph As PointerGuardGraph, Aliases() As LongInt, ByRef WorkLeft As LongInt) As LongInt
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT - 1
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        ExpressionRow = PointerGuardResolve(ExpressionRow, Graph, WorkLeft)
        If ExpressionRow = 0 Then Return 0
        Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
        If Schema27Value(OperandRow, 2) <> "group" Then Exit For
        ExpressionRow = Schema27Find("E", Schema27Value(OperandRow, 4))
        If Depth = MEMORY_SEMANTIC_DEPTH_LIMIT - 1 Then WorkLeft = -1: Return 0
    Next Depth
    If Schema27Find("EX", Schema27Value(ExpressionRow, 1)) > 0 OrElse _
       Schema27Number(ExpressionRow, 8) <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse _
       Schema27Number(ExpressionRow, 14) <> 0 Then Return 0
    Dim As ConversionNumericType ValueType
    If NumericComparisonType(ExpressionRow, ValueType) = 0 OrElse ValueType.IsFloating Then Return 0
    Dim As LongInt SymbolId = ContractResolveSymbol(Schema27Number(ExpressionRow, 13), Aliases(), WorkLeft)
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) OrElse BooleanPredicateStableSymbol(SymbolId) = 0 Then Return 0
    If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) OrElse ContractSymbols(ProcedureId).BodyHasOpaqueCode Then Return 0
    With ContractSymbols(SymbolId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse .ArrayRank <> 0 OrElse .SubTypeId <> 0 OrElse _
           (.DataTypeId And &H1E0) <> 0 OrElse (.Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM)) <> 0 Then Return 0
    End With
    If IfChainSymbolOwner(SymbolId, ProcedureId, WorkLeft) = 0 Then Return 0
    Return SymbolId
End Function

Private Sub RedundantConditionOperands(ByVal ExpressionRow As LongInt, ByVal ProcedureId As LongInt, _
    ByVal OuterCondition As Integer, ByRef Graph As PointerGuardGraph, Aliases() As LongInt, _
    Symbols() As LongInt, ByRef SymbolCount As Integer, ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0)
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth >= MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Exit Sub
    ExpressionRow = PointerGuardResolve(ExpressionRow, Graph, WorkLeft)
    If ExpressionRow = 0 Then Exit Sub
    Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
    Dim As String KindText = Schema27Value(OperandRow, 2), OperationText = Schema27Value(OperandRow, 3)
    If KindText = "group" Then
        RedundantConditionOperands Schema27Find("E", Schema27Value(OperandRow, 4)), ProcedureId, _
            OuterCondition, Graph, Aliases(), Symbols(), SymbolCount, WorkLeft, Depth + 1
        Exit Sub
    End If
    Dim As Integer IsLogical
    If KindText = "binary" AndAlso Schema27Value(ExpressionRow, 11) <> "overloaded" Then
        IsLogical = (OperationText = "logical-and" OrElse (OuterCondition = 0 AndAlso OperationText = "logical-or"))
        If OperationText = "and" OrElse (OuterCondition = 0 AndAlso OperationText = "or") Then
            Dim As ConversionNumericType LeftType, RightType
            If NumericComparisonType(Schema27Find("E", Schema27Value(OperandRow, 4)), LeftType) AndAlso _
               NumericComparisonType(Schema27Find("E", Schema27Value(OperandRow, 5)), RightType) Then _
                IsLogical = LeftType.IsBoolean AndAlso RightType.IsBoolean
        End If
    End If
    If IsLogical Then
        RedundantConditionOperands Schema27Find("E", Schema27Value(OperandRow, 4)), ProcedureId, _
            OuterCondition, Graph, Aliases(), Symbols(), SymbolCount, WorkLeft, Depth + 1
        RedundantConditionOperands Schema27Find("E", Schema27Value(OperandRow, 5)), ProcedureId, _
            OuterCondition, Graph, Aliases(), Symbols(), SymbolCount, WorkLeft, Depth + 1
        Exit Sub
    End If
    Dim As LongInt SymbolId = RedundantConditionSymbol(ExpressionRow, ProcedureId, Graph, Aliases(), WorkLeft)
    If SymbolId = 0 Then Exit Sub
    For Index As Integer = 0 To SymbolCount - 1
        If Symbols(Index) = SymbolId Then Exit Sub
    Next Index
    If SymbolCount >= REDUNDANT_CONDITION_SYMBOL_LIMIT Then WorkLeft = -1: Exit Sub
    Symbols(SymbolCount) = SymbolId: SymbolCount += 1
End Sub

Private Function RedundantConditionAddressSymbol(ByVal NodeId As LongInt, Aliases() As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    NodeId = MemorySemanticUnwrap(NodeId, WorkLeft)
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    If ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR Then Return 0
    Return ContractResolveSymbol(ContractNodes(NodeId).SymbolId, Aliases(), WorkLeft)
End Function

Private Sub RedundantConditionAddWrite(ByVal SymbolId As LongInt, ByVal FlowSlot As LongInt, _
    Heads() As LongInt, Writes() As RedundantConditionWrite, ByRef WriteCount As LongInt, ByRef WorkLeft As LongInt)
    WorkLeft -= 1: If WorkLeft < 0 OrElse SymbolId < 1 OrElse SymbolId > UBound(Heads) Then Exit Sub
    If WriteCount >= UBound(Writes) Then WorkLeft = -1: Exit Sub
    WriteCount += 1
    Writes(WriteCount).SymbolId = SymbolId: Writes(WriteCount).FlowSlot = FlowSlot
    Writes(WriteCount).NextWrite = Heads(SymbolId): Heads(SymbolId) = WriteCount
End Sub

Private Function RedundantConditionEffects(Aliases() As LongInt, Escapes() As UByte, Heads() As LongInt, _
    Writes() As RedundantConditionWrite, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt BindingCount = Schema27Count("B"), BindingRows(0 To BindingCount), WriteCount
    Dim As String Roles(0 To BindingCount)
    ReDim Writes(0 To BindingCount + UBound(ContractNodes))
    Dim As LongInt RowIndex = Schema27First("B"), Ordinal
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Ordinal += 1: BindingRows(Ordinal) = RowIndex
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("ACC")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Ordinal = Schema27Number(RowIndex, 1)
        If Ordinal < 1 OrElse Ordinal > BindingCount Then FailureText = "redundant condition access binding is unavailable": Return 0
        Dim As String RoleText = Schema27Value(RowIndex, 2)
        If Len(Roles(Ordinal)) = 0 Then Roles(Ordinal) = RoleText Else If Roles(Ordinal) <> RoleText Then Roles(Ordinal) = "unknown"
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Ordinal = 1 To BindingCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        RowIndex = BindingRows(Ordinal)
        If Schema27Value(RowIndex, 2) <> "reference" Then Continue For
        Dim As LongInt SymbolId = ContractResolveSymbol(Schema27Number(RowIndex, 1), Aliases(), WorkLeft)
        If SymbolId < 1 OrElse SymbolId > UBound(Escapes) Then Continue For
        If Schema20Choice(Roles(Ordinal), "|read|write|read-write|callee|") = 0 Then Escapes(SymbolId) = 1
    Next Ordinal
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema27Number(MemorySemanticPhase(NodeId), 4) <> 1 Then Continue For
        Dim As LongInt TargetId, SymbolId
        With ContractNodes(NodeId)
            Select Case .ClassId
            Case FBLINT_SEMANTIC_NODE_CLASS_OFFSET
                SymbolId = ContractResolveSymbol(.SymbolId, Aliases(), WorkLeft)
                If SymbolId > 0 AndAlso SymbolId <= UBound(Escapes) Then Escapes(SymbolId) = 1
            Case FBLINT_SEMANTIC_NODE_CLASS_ADDROF
                SymbolId = RedundantConditionAddressSymbol(.LeftId, Aliases(), WorkLeft)
                If SymbolId > 0 AndAlso SymbolId <= UBound(Escapes) Then Escapes(SymbolId) = 1
            Case FBLINT_SEMANTIC_NODE_CLASS_ASSIGN
                TargetId = .LeftId
            Case FBLINT_SEMANTIC_NODE_CLASS_BOP
                If .OperatorOptionsKnown AndAlso (.OperatorOptions And 1) = 0 AndAlso .BranchTargetId = 0 Then TargetId = .LeftId
            End Select
        End With
        If TargetId > 0 Then
            SymbolId = RedundantConditionAddressSymbol(TargetId, Aliases(), WorkLeft)
            Dim As LongInt FlowSlot = Schema27Rows(Schema27Find("N", LTrim(Str(NodeId)))).WorkOrdinal
            RedundantConditionAddWrite SymbolId, FlowSlot, Heads(), Writes(), WriteCount, WorkLeft
            If SymbolId > 0 AndAlso FlowSlot = 0 Then Escapes(SymbolId) = 1
        End If
    Next NodeId
    Return (WorkLeft >= 0)
End Function

Private Function RedundantConditionBypass(Blocks() As CompilerControlBlock, ByVal EntrySlot As LongInt, _
    ByVal ForbiddenSlot As LongInt, ByVal InnerSlot As LongInt, Queue() As LongInt, Marks() As LongInt, _
    ByVal Stamp As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt Count, ReadIndex
    Dim As Integer HasUnknown
    ControlFlowQueue EntrySlot, Queue(), Marks(), Stamp, Count, WorkLeft
    Do While ReadIndex < Count
        WorkLeft -= 1: If WorkLeft < 0 Then Return -1
        Dim As LongInt Slot = Queue(ReadIndex): ReadIndex += 1
        If Slot = ForbiddenSlot Then Continue Do
        If Slot = InnerSlot Then Return -1
        If QueueCompilerControlSuccessors(Blocks(), Slot, Queue(), Marks(), Stamp, Count, HasUnknown, WorkLeft) = 0 Then Return -1
    Loop
    Return HasUnknown
End Function

Private Function RedundantConditionPreserved(Blocks() As CompilerControlBlock, ByVal OuterSlot As LongInt, _
    ByVal TrueEntry As LongInt, ByVal InnerSlot As LongInt, ByVal SymbolId As LongInt, Heads() As LongInt, _
    Writes() As RedundantConditionWrite, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt BlockCount = UBound(Blocks), Count, ReadIndex
    Dim As LongInt Queue(0 To BlockCount * 2), Successors(0 To BlockCount), Marks(0 To BlockCount), Stamp
    Dim As UByte States(0 To BlockCount), Dirty(0 To BlockCount)
    Dim As LongInt WriteSlot = Heads(SymbolId)
    Do While WriteSlot > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt Slot = Writes(WriteSlot).FlowSlot
        If Slot < 1 OrElse Slot > BlockCount Then Return 0
        Dirty(Slot) = 1: WriteSlot = Writes(WriteSlot).NextWrite
    Loop
    Queue(0) = TrueEntry * 2: Count = 1: States(TrueEntry) = 1
    Dim As Integer ReachesInner
    Do While ReadIndex < Count
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt Encoded = Queue(ReadIndex): ReadIndex += 1
        Dim As LongInt Slot = Encoded \ 2, Killed = Encoded And 1
        ' Re-evaluating the outer predicate establishes a new fact. A write
        ' after this inner IF matters only if control can re-enter the inner
        ' condition without going through that new outer test.
        If Slot = OuterSlot Then Continue Do
        If Slot = InnerSlot Then
            If Killed OrElse Dirty(Slot) Then Return 0
            ReachesInner = -1
        End If
        If Dirty(Slot) Then Killed = 1
        Dim As LongInt SuccessorCount
        Dim As Integer HasUnknown
        Stamp += 1
        If QueueCompilerControlSuccessors(Blocks(), Slot, Successors(), Marks(), Stamp, SuccessorCount, HasUnknown, WorkLeft) = 0 OrElse HasUnknown Then Return 0
        For Index As LongInt = 0 To SuccessorCount - 1
            Dim As LongInt Target = Successors(Index), BitValue = 1 Shl Killed
            If (States(Target) And BitValue) <> 0 Then Continue For
            If Count > UBound(Queue) Then WorkLeft = -1: Return 0
            States(Target) Or= CByte(BitValue): Queue(Count) = Target * 2 + Killed: Count += 1
        Next Index
    Loop
    Return ReachesInner
End Function

Private Function RedundantConditionLocation(ByVal StatementRow As LongInt, ByRef WorkLeft As LongInt) As LongInt
    Dim As String Identity = Schema27Value(StatementRow, 1)
    Dim As LongInt LocationRow = Schema27Find("LOC", "statement", Identity, "opening-token")
    Dim As LongInt MacroRow = Schema27Find("MI", Schema27Value(Schema27Find("MR", "statement", Identity, "start"), 3))
    ' Logical #Line coordinates are not a physical diagnostic site. A macro
    ' statement instead belongs to its outermost observed invocation token.
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT - 1
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If MacroRow = 0 Then Exit For
        LocationRow = Schema27Find("LOC", "macro-attempt", Schema27Value(MacroRow, 1), "name")
        MacroRow = Schema27Find("MI", Schema27Value(MacroRow, 2))
    Next Depth
    If MacroRow > 0 Then WorkLeft = -1: Return 0
    If Schema27Value(LocationRow, 11) <> "mapped" Then Return 0
    Return LocationRow
End Function

Private Sub NestedConditionCheckRoot(ByRef RootPath As String)
    Dim As String FailureText, RuleId = "FBL-BOOL-022"
    Dim As LongInt WorkLeft = REDUNDANT_CONDITION_WORK_LIMIT
    Dim As String Required(0 To 6) = {"typed-source-expressions", "parsed-expression-origins", _
        "if-condition-inputs", "if-arm-inputs", "direct-source-writes", "statement-control-operations", "lowered-ast"}
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then FailureText = "redundant condition checks need complete ownership"
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Index As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Index)) = 0 Then FailureText = "redundant condition input is unavailable: " + Required(Index): Exit For
        Next Index
        If Len(FailureText) Then Exit For
        If Schema20Choice(Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "source-access-roles"), 3), "|available|partial|") = 0 Then FailureText = "redundant condition access roles are unavailable"
    Next ModuleOrdinal
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As IfConditionInput Inputs()
    Dim As IfArmInput Arms()
    Dim As LongInt InputCount, ArmCount
    If IndexIfConditionInputs(Inputs(), InputCount) = 0 OrElse IndexIfArmInputs(Arms(), ArmCount) = 0 Then
        RecordAnalysisFailure "fb-linter: redundant condition branch coverage is incomplete for " + RootPath: Exit Sub
    End If
    Dim As LongInt MaxExpressionId, OriginHeads(), NextOrigins()
    Dim As UByte Unevaluated()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    Erase OriginHeads: Erase NextOrigins
    Dim As PointerGuardGraph Expressions
    If PointerGuardIndex(Expressions, Unevaluated(), WorkLeft, FailureText) = 0 Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As CompilerControlBlock Blocks()
    Dim As LongInt BlockCount, NativeWork
    If IndexCompilerControlFlow(Blocks(), BlockCount, NativeWork, FailureText) = 0 Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    PointerFlowConditionalBlocks Blocks(), BlockCount, NativeWork
    Dim As LongInt Reachable()
    Dim As UByte UnknownPhases(), NoReturnProcedures()
    If ApplyCompilerNoReturnCalls(Blocks(), BlockCount, Reachable(), UnknownPhases(), NoReturnProcedures(), NativeWork) = 0 OrElse _
       NativeWork < 0 OrElse NativeWork > CONTROL_FLOW_WORK_LIMIT OrElse _
       CONTROL_FLOW_WORK_LIMIT - NativeWork > WorkLeft Then
        RecordAnalysisFailure "fb-linter: redundant condition flow is incomplete for " + RootPath: Exit Sub
    End If
    WorkLeft -= CONTROL_FLOW_WORK_LIMIT - NativeWork
    Dim As LongInt Aliases(0 To UBound(ContractSymbols)), Heads(0 To UBound(ContractSymbols))
    Dim As UByte Escapes(0 To UBound(ContractSymbols))
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Schema27Value(RowIndex, 5) = "canonical-symbol" Then Aliases(Schema27Number(RowIndex, 2)) = Schema27Number(RowIndex, 4)
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As RedundantConditionWrite Writes()
    If RedundantConditionEffects(Aliases(), Escapes(), Heads(), Writes(), WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: redundant condition effects are incomplete for " + RootPath: Exit Sub
    End If
    Dim As LongInt InputSlots(0 To Schema27RowCount), ConditionSlots(0 To Schema27RowCount), TrueEntries(0 To Schema27RowCount)
    For Index As LongInt = 1 To InputCount
        InputSlots(Inputs(Index).StatementRow) = Index
    Next Index
    For Slot As LongInt = 1 To BlockCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        Dim As LongInt HeaderRow = Blocks(Slot).OwnerRow
        If HeaderRow = 0 OrElse InputSlots(HeaderRow) = 0 Then Continue For
        Dim As LongInt NodeId = Schema27Number(Blocks(Slot).NodeRow, 1)
        With ContractNodes(NodeId)
            If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_BOP OrElse .BranchTargetId = 0 OrElse .OperatorText <> "equal" OrElse .InverseBranch Then Continue For
            Dim As ULongInt Magnitude
            Dim As Integer NegativeValue
            If MemorySizeInteger(.RightId, Magnitude, NegativeValue) = 0 OrElse Magnitude <> 0 Then Continue For
        End With
        Dim As LongInt EdgeRow = Blocks(Slot).FirstEdge, TrueSlot
        Do While EdgeRow > 0
            If Schema27Value(EdgeRow, 4) = "fallthrough" Then TrueSlot = Schema27Rows(EdgeRow).WorkValue
            EdgeRow = Schema27Rows(EdgeRow).WorkCount
        Loop
        If ConditionSlots(HeaderRow) <> 0 Then ConditionSlots(HeaderRow) = -1: Continue For
        ConditionSlots(HeaderRow) = Slot: TrueEntries(HeaderRow) = TrueSlot
    Next Slot
    Dim As FormalSpanFinding Sites(0 To REDUNDANT_CONDITION_FINDING_LIMIT - 1)
    Dim As LongInt SiteCount, Queue(0 To BlockCount), Marks(0 To BlockCount), Stamp
    For InnerIndex As LongInt = 1 To InputCount
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        Dim As LongInt HeaderRow = Inputs(InnerIndex).StatementRow, InnerSlot = ConditionSlots(HeaderRow)
        If InnerSlot < 1 Then Continue For
        Dim As LongInt PhaseRow = Blocks(InnerSlot).PhaseRow
        If UnknownPhases(PhaseRow) OrElse Reachable(InnerSlot) = 0 Then Continue For
        Dim As LongInt ProcedureId = Schema27Number(HeaderRow, 4), Symbols(0 To REDUNDANT_CONDITION_SYMBOL_LIMIT - 1)
        Dim As Integer SymbolCount
        RedundantConditionOperands Inputs(InnerIndex).ExpressionRow, ProcedureId, 0, Expressions, Aliases(), Symbols(), SymbolCount, WorkLeft
        Dim As LongInt AncestorStatement = HeaderRow
        Dim As Integer Found
        For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT - 1
            WorkLeft -= 1: If WorkLeft < 0 OrElse AncestorStatement = 0 OrElse Found Then Exit For
            Dim As LongInt MemberRow = Schema27Find("K", "symbol", LTrim(Str(ProcedureId)), "if-arm-statement:" + Schema27Value(AncestorStatement, 1))
            Dim As String Payload = Schema27Value(MemberRow, 4)
            Dim As LongInt OuterBlock = Schema27Find("BLK", FblintTsvField(Payload, 0))
            If OuterBlock = 0 Then
                Dim As LongInt ParentBlock = Schema27Find("BLK", Schema27Value(AncestorStatement, 3))
                If ParentBlock = 0 OrElse Schema27Value(ParentBlock, 5) = "procedure" Then Exit For
                AncestorStatement = Schema27Find("ST", Schema27Value(ParentBlock, 3))
                Continue For
            End If
            Dim As LongInt OuterHeader = Schema27Find("ST", Schema27Value(OuterBlock, 3)), OuterIndex = InputSlots(OuterHeader)
            AncestorStatement = OuterHeader
            If FblintTsvField(Payload, 1) <> "1" OrElse OuterIndex = 0 Then Continue For
            Dim As LongInt OuterSlot = ConditionSlots(OuterHeader), TrueEntry = TrueEntries(OuterHeader)
            If OuterSlot < 1 OrElse TrueEntry < 1 OrElse Blocks(OuterSlot).PhaseRow <> PhaseRow Then Continue For
            Dim As LongInt EntryRow = Schema27Alias(Schema27Key("block-ordinal", Schema27Value(PhaseRow, 1), "0"))
            Dim As LongInt EntrySlot = Schema27Rows(EntryRow).WorkOrdinal
            Stamp += 1
            If RedundantConditionBypass(Blocks(), EntrySlot, TrueEntry, InnerSlot, Queue(), Marks(), Stamp, WorkLeft) Then Continue For
            Dim As LongInt OuterSymbols(0 To REDUNDANT_CONDITION_SYMBOL_LIMIT - 1)
            Dim As Integer OuterCount
            RedundantConditionOperands Inputs(OuterIndex).ExpressionRow, ProcedureId, -1, Expressions, Aliases(), OuterSymbols(), OuterCount, WorkLeft
            For Index As Integer = 0 To SymbolCount - 1
                Dim As LongInt SymbolId = Symbols(Index)
                If Escapes(SymbolId) Then Continue For
                For OuterSymbol As Integer = 0 To OuterCount - 1
                    If OuterSymbols(OuterSymbol) <> SymbolId Then Continue For
                    If RedundantConditionPreserved(Blocks(), OuterSlot, TrueEntry, InnerSlot, SymbolId, Heads(), Writes(), WorkLeft) Then Found = -1
                    Exit For
                Next OuterSymbol
                If Found Then Exit For
            Next Index
        Next Depth
        If Found Then
            If SiteCount >= REDUNDANT_CONDITION_FINDING_LIMIT Then FailureText = "redundant condition finding limit exceeded": Exit For
            Dim As LongInt LocationRow = RedundantConditionLocation(HeaderRow, WorkLeft)
            If LocationRow = 0 Then FailureText = "redundant condition physical IF site is unavailable": Exit For
            Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
            Sites(SiteCount).Path = Schema27Value(Schema27Find("FILE", Schema27Value(SourceRow, 3)), 2)
            Sites(SiteCount).LineNumber = Schema27Number(LocationRow, 5)
            Sites(SiteCount).ColumnNumber = Schema27Number(LocationRow, 6) + 1
            SiteCount += 1
        End If
    Next InnerIndex
    If WorkLeft < 0 Then FailureText = "redundant condition work budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String Message = "This IF retests local integer storage already known to be nonzero on the enclosing true path; preserve other operand effects when simplifying."
    BeginFindingPublicationPlan WorkLeft
    For Index As LongInt = 0 To SiteCount - 1
        If PlanFindingPublication(Sites(Index).Path, Sites(Index).LineNumber, Sites(Index).ColumnNumber, RuleId, Message) = 0 Then Exit For
    Next Index
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: redundant condition publication failed for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Index As LongInt = 0 To SiteCount - 1
        ConstantReportAt Sites(Index).Path, Sites(Index).LineNumber, Sites(Index).ColumnNumber, RuleId, Message, "bool"
    Next Index
End Sub
#EndIf
' end of fb_linter_redundant_conditions.bi
