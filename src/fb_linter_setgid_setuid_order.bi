' Project: fb-linter privilege ordering policy
' File: fb_linter_setgid_setuid_order.bi
' Purpose: Detect a likely failed group-ID drop after the user ID was dropped.
' Responsibilities: Resolve exact POSIX C calls, preserve path state and honor
' proved failure branches for the immediately remembered setuid result.
' This file intentionally does NOT match procedure spellings, infer saved-ID
' behavior or widen the checker to stored getuid and getgid values.
'
' LLVM's SetgidSetuidOrder checker remembers the last relevant privilege call.
' A direct setgid(getgid()) after setuid(getuid()) is suspicious because the
' earlier user-ID change may remove the authority needed to change the group.
' Other privilege-setting calls reset that narrow state machine.
#Ifndef FB_LINTER_SETGID_SETUID_ORDER_BI
#Define FB_LINTER_SETGID_SETUID_ORDER_BI
#Include Once "fb_linter_semantic_native_calls.bi"
#Include Once "fb_linter_semantic_flow_graph.bi"
#Include Once "fb_linter_semantic_if_conditions.bi"

Const SETGID_SETUID_ORDER_RULE_ID As String = "FBL-SEC-029"
Const SETGID_SETUID_ORDER_WORK_LIMIT As LongInt = 64000000
Const SETGID_SETUID_ORDER_STATE_LIMIT As LongInt = 524288

Const PRIVILEGE_EVENT_NONE As UByte = 0
Const PRIVILEGE_EVENT_SETUID As UByte = 1
Const PRIVILEGE_EVENT_SETGID As UByte = 2
Const PRIVILEGE_EVENT_RESET As UByte = 3

Const PRIVILEGE_STATE_IRRELEVANT As LongInt = 0
Const PRIVILEGE_STATE_SETGID As LongInt = 1
Const PRIVILEGE_STATE_SETUID As LongInt = 2
Const PRIVILEGE_STATE_TRACKED_BASE As LongInt = 3

Type SetgidSetuidFinding
    Path As String
    LineNumber As LongInt
    ColumnNumber As LongInt
End Type

' -------------------------------------------------------------------------
' Exact selected C calls and original nested arguments
' -------------------------------------------------------------------------

Private Function SetgidSetuidArity(ByRef Calls As SemanticCallIndex, _
    ByVal Slot As LongInt, ByVal Expected As Integer, _
    ByRef WorkLeft As LongInt) As Integer
    If Slot < 1 OrElse Slot > Calls.NodeCount OrElse Expected < 0 Then Return 0
    Dim As String ProcedureText = Schema27Value(Calls.Nodes(Slot).RowIndex, 9)
    Dim As LongInt ProcedureId = ValLng(ProcedureText)
    If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) OrElse _
       ContractSymbols(ProcedureId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
       ContractSymbols(ProcedureId).ExplicitCount <> Expected OrElse _
       Schema27Find("G", ProcedureText, "-1") <> 0 Then Return 0

    ' ContractRememberParameter merges repeated observations of a formal by
    ' procedure and ordinal. Count that normalized list instead of wire rows:
    ' the producer may report the same formal more than once as facts arrive.
    Dim As LongInt ParameterSlot = ContractSymbols(ProcedureId).FirstParameter
    Dim As LongInt Seen = 0
    Do While ParameterSlot > 0
        WorkLeft -= 1
        Dim As LongInt ParameterIndex = ParameterSlot - 1
        If WorkLeft < 0 OrElse ParameterIndex < 0 OrElse _
           ParameterIndex >= ContractParameterCount Then Return 0
        With ContractParameters(ParameterIndex)
            If .Ordinal < 0 OrElse .Ordinal >= Expected Then Return 0
            Seen += 1
            If Seen > Expected Then Return 0
            ParameterSlot = .NextParameter
        End With
    Loop
    Return (Seen = Expected)
End Function

Private Function SetgidSetuidNestedGetter(ByRef Calls As SemanticCallIndex, _
    ByVal Slot As LongInt, ByRef GetterAlias As String, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt ArgumentSlot
    Dim As SemanticExpressionFact ArgumentFact, Ungrouped
    If SemanticCallArgument(Calls, Slot, 0, ArgumentSlot, ArgumentFact, _
       WorkLeft, FailureText) = 0 Then Return 0
    If SemanticExpressionUngroup(ArgumentFact, Ungrouped, WorkLeft) = 0 Then _
        Return 0
    Dim As LongInt GetterSlot = Calls.Nodes(ArgumentSlot).LeftSlot
    If GetterSlot < 1 OrElse GetterSlot > Calls.NodeCount OrElse _
       Calls.Nodes(GetterSlot).SourceAmbiguous OrElse _
       Calls.Nodes(GetterSlot).ExpressionId <> Ungrouped.Identity OrElse _
       Ungrouped.ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL OrElse _
       Ungrouped.SymbolId <> Schema27Number(Calls.Nodes(GetterSlot).RowIndex, 9) OrElse _
       SetgidSetuidArity(Calls, GetterSlot, 0, WorkLeft) = 0 Then Return 0
    Dim As String AliasText = SemanticCallExternalAlias(Calls, GetterSlot, _
        WorkLeft, FailureText)
    Return (AliasText = GetterAlias)
End Function

Private Function SetgidSetuidResultSymbol(ByRef Calls As SemanticCallIndex, _
    ByVal Slot As LongInt) As LongInt
    If Slot < 1 OrElse Slot > Calls.NodeCount OrElse _
       Calls.Nodes(Slot).ExpressionId < 1 Then Return 0
    Dim As SemanticExpressionFact CallFact
    Dim As SemanticSourceAssignment Assignment
    If SemanticExpressionRead(Calls.Nodes(Slot).ExpressionId, CallFact) = 0 OrElse _
       SemanticExpressionSourceAssignment(CallFact, Assignment) = 0 Then Return 0
    If Assignment.Kind <> "assignment" AndAlso _
       Assignment.Kind <> "initializer" Then Return 0
    Dim As LongInt SymbolId = Assignment.NamedSymbolId
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        Dim As LongInt Rejected = FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
           .ArrayRank <> 0 OrElse .SubTypeId <> 0 OrElse _
           (.DataTypeId And &h1e0) <> 0 OrElse _
           (.Attributes And Rejected) <> 0 OrElse _
           (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) = 0 Then Return 0
    End With
    Return SymbolId
End Function

Private Function SetgidSetuidCallLocation(ByRef Calls As SemanticCallIndex, _
    ByVal Slot As LongInt, ByRef LocationRow As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    LocationRow = 0
    If SemanticCallMappedTargetLocation(Calls, Slot, LocationRow, WorkLeft, _
       FailureText) = 0 Then Return 0
    If LocationRow = 0 AndAlso Calls.Nodes(Slot).ExpressionId > 0 Then
        Dim As SemanticExpressionFact Fact
        Dim As SemanticExpressionOrigin Origin
        If SemanticExpressionRead(Calls.Nodes(Slot).ExpressionId, Fact) = 0 OrElse _
           SemanticExpressionGetOrigin(Fact, Origin, WorkLeft) = 0 Then
            FailureText = "setgid call origin is unavailable": Return 0
        End If
        LocationRow = Origin.LocationRow
    End If
    If LocationRow = 0 OrElse Schema27Value(LocationRow, 11) <> "mapped" Then
        FailureText = "setgid call has no mapped source location": Return 0
    End If
    Return -1
End Function

Private Function SetgidSetuidIndexEvents(ByRef Calls As SemanticCallIndex, _
    Events() As UByte, ResultSymbols() As LongInt, CallSlots() As LongInt, _
    Locations() As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    ReDim Events(0 To UBound(ContractNodes))
    ReDim ResultSymbols(0 To UBound(ContractNodes))
    ReDim CallSlots(0 To UBound(ContractNodes))
    ReDim Locations(0 To UBound(ContractNodes))
    For Slot As LongInt = 1 To Calls.NodeCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Calls.Nodes(Slot).SourceAmbiguous Then Continue For
        Dim As String AliasText = SemanticCallExternalAlias(Calls, Slot, _
            WorkLeft, FailureText)
        If WorkLeft < 0 OrElse Len(FailureText) Then Return 0
        Dim As Integer Arity = -1
        Select Case AliasText
        Case "setuid", "setgid", "seteuid", "setegid": Arity = 1
        Case "setreuid", "setregid": Arity = 2
        Case "setresuid", "setresgid": Arity = 3
        End Select
        If Arity < 0 OrElse _
           SetgidSetuidArity(Calls, Slot, Arity, WorkLeft) = 0 Then Continue For
        Dim As LongInt NodeId = Schema27Number(Calls.Nodes(Slot).RowIndex, 1)
        If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then
            FailureText = "privilege call identity is out of range": Return 0
        End If
        Dim As LongInt RootId = ContractNodes(NodeId).RootId
        If RootId < 1 OrElse RootId > UBound(Events) Then
            FailureText = "privilege call root is unavailable": Return 0
        End If
        Dim As UByte EventKind = PRIVILEGE_EVENT_RESET
        If AliasText = "setuid" Then
            Dim As String GetterAlias = "getuid"
            If SetgidSetuidNestedGetter(Calls, Slot, GetterAlias, WorkLeft, _
               FailureText) Then EventKind = PRIVILEGE_EVENT_SETUID
        ElseIf AliasText = "setgid" Then
            Dim As String GetterAlias = "getgid"
            If SetgidSetuidNestedGetter(Calls, Slot, GetterAlias, WorkLeft, _
               FailureText) Then EventKind = PRIVILEGE_EVENT_SETGID
        End If
        If WorkLeft < 0 OrElse Len(FailureText) Then Return 0
        ' Several relevant calls inside one lowered root have an evaluation
        ' order that this policy does not reconstruct. Resetting is safe and
        ' prevents a source-order guess from becoming a security diagnostic.
        If Events(RootId) <> PRIVILEGE_EVENT_NONE Then
            Events(RootId) = PRIVILEGE_EVENT_RESET
            ResultSymbols(RootId) = 0: CallSlots(RootId) = 0
            Locations(RootId) = 0
            Continue For
        End If
        Events(RootId) = EventKind: CallSlots(RootId) = Slot
        If EventKind = PRIVILEGE_EVENT_SETUID Then _
            ResultSymbols(RootId) = SetgidSetuidResultSymbol(Calls, Slot)
        If EventKind = PRIVILEGE_EVENT_SETGID Then
            If SetgidSetuidCallLocation(Calls, Slot, Locations(RootId), _
               WorkLeft, FailureText) = 0 Then Return 0
        End If
    Next Slot
    Return -1
End Function

' -------------------------------------------------------------------------
' Source result tests and result-variable invalidation
' -------------------------------------------------------------------------

Private Function SetgidSetuidBoundSymbol(ByRef Fact As SemanticExpressionFact, _
    ByRef WorkLeft As LongInt) As LongInt
    Dim As SemanticExpressionFact Atom
    If SemanticExpressionUngroup(Fact, Atom, WorkLeft) = 0 OrElse _
       Atom.OperatorRow <> 0 OrElse SemanticExpressionIsInteger(Atom) = 0 Then _
        Return 0
    Dim As LongInt PropertyRow = Schema27Find("K", "expression", _
        LTrim(Str(Atom.Identity)), "bound-value-symbol")
    Dim As LongInt SymbolId = Schema27Number(PropertyRow, 4)
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) OrElse _
       SemanticSourceNameSymbol(SymbolId) <> SymbolId Then Return 0
    Return SymbolId
End Function

Private Function SetgidSetuidZeroRelation(ByRef OperatorText As String, _
    ByVal VariableOnLeft As Integer, ByVal Magnitude As ULongInt, _
    ByVal NegativeValue As Integer) As Integer
    Dim As Integer Comparison
    If Magnitude = 0 Then
        Comparison = 0
    ElseIf NegativeValue Then
        Comparison = IIf(VariableOnLeft, 1, -1)
    Else
        Comparison = IIf(VariableOnLeft, -1, 1)
    End If
    Select Case OperatorText
    Case "equal": Return (Comparison = 0)
    Case "not-equal": Return (Comparison <> 0)
    Case "less-than": Return (Comparison < 0)
    Case "less-or-equal": Return (Comparison <= 0)
    Case "greater-than": Return (Comparison > 0)
    Case "greater-or-equal": Return (Comparison >= 0)
    End Select
    Return 0
End Function

Private Function SetgidSetuidCondition(ByVal ExpressionRow As LongInt, _
    ByRef SymbolId As LongInt, ByRef ZeroIsTrue As Integer, _
    ByRef WorkLeft As LongInt) As Integer
    SymbolId = 0: ZeroIsTrue = 0
    Dim As SemanticExpressionFact Fact, SourceFact
    If SemanticExpressionRead(Schema27Number(ExpressionRow, 1), Fact) = 0 OrElse _
       SemanticExpressionUngroup(Fact, SourceFact, WorkLeft) = 0 Then Return 0
    SymbolId = SetgidSetuidBoundSymbol(SourceFact, WorkLeft)
    If SymbolId > 0 Then
        ZeroIsTrue = 0
        Return -1
    End If
    If SourceFact.OperatorRow = 0 OrElse _
       Schema27Value(SourceFact.OperatorRow, 2) <> "binary" Then Return 0
    Dim As String OperatorText = Schema27Value(SourceFact.OperatorRow, 3)
    If Schema20Choice(OperatorText, _
       "|equal|not-equal|less-than|less-or-equal|greater-than|greater-or-equal|") = 0 Then _
        Return 0
    Dim As SemanticExpressionFact LeftFact, RightFact, LeftAtom, RightAtom
    If SemanticExpressionRead(Schema27Number(SourceFact.OperatorRow, 4), _
       LeftFact) = 0 OrElse _
       SemanticExpressionRead(Schema27Number(SourceFact.OperatorRow, 5), _
       RightFact) = 0 OrElse _
       SemanticExpressionUngroup(LeftFact, LeftAtom, WorkLeft) = 0 OrElse _
       SemanticExpressionUngroup(RightFact, RightAtom, WorkLeft) = 0 Then Return 0
    Dim As LongInt LeftSymbol = SetgidSetuidBoundSymbol(LeftAtom, WorkLeft)
    Dim As LongInt RightSymbol = SetgidSetuidBoundSymbol(RightAtom, WorkLeft)
    Dim As LongInt ConstantRow
    Dim As Integer VariableOnLeft
    If LeftSymbol > 0 AndAlso RightSymbol = 0 Then
        SymbolId = LeftSymbol: ConstantRow = RightAtom.RowIndex
        VariableOnLeft = -1
    ElseIf RightSymbol > 0 AndAlso LeftSymbol = 0 Then
        SymbolId = RightSymbol: ConstantRow = LeftAtom.RowIndex
        VariableOnLeft = 0
    Else
        SymbolId = 0: Return 0
    End If
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If NumericSemanticInteger(ConstantRow, Magnitude, NegativeValue) = 0 Then
        SymbolId = 0: Return 0
    End If
    ZeroIsTrue = SetgidSetuidZeroRelation(OperatorText, VariableOnLeft, _
        Magnitude, NegativeValue)
    Return -1
End Function

Private Function SetgidSetuidIndexConditions(ConditionSymbols() As LongInt, _
    ZeroTruth() As UByte, ConditionKnown() As UByte, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim ConditionSymbols(0 To Schema27RowCount)
    ReDim ZeroTruth(0 To Schema27RowCount)
    ReDim ConditionKnown(0 To Schema27RowCount)
    Dim As IfConditionInput Inputs()
    Dim As LongInt InputCount
    If IndexIfConditionInputs(Inputs(), InputCount) = 0 Then
        FailureText = "setuid result conditions are incomplete": Return 0
    End If
    For Slot As LongInt = 1 To InputCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt StatementRow = Inputs(Slot).StatementRow
        Dim As LongInt SymbolId
        Dim As Integer ZeroIsTrue
        If StatementRow < 1 OrElse StatementRow > Schema27RowCount Then
            FailureText = "setuid condition statement is out of range": Return 0
        End If
        If SetgidSetuidCondition(Inputs(Slot).ExpressionRow, SymbolId, _
           ZeroIsTrue, WorkLeft) Then
            ConditionKnown(StatementRow) = 1
            ConditionSymbols(StatementRow) = SymbolId
            ZeroTruth(StatementRow) = IIf(ZeroIsTrue, 1, 0)
        End If
    Next Slot
    Return -1
End Function

' Result variables are ordinary numeric locals, not pointer variables.
' Only a direct local variable can invalidate the tracked result; an unknown
' alias is left to the existing conservative address-exposure handling.
Private Function SetgidSetuidWrittenScalar(ByVal NodeId As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    NodeId = MemorySemanticUnwrap(NodeId, WorkLeft)
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse .ByteOffset <> 0 Then Return 0
        Dim As LongInt SymbolId = .SymbolId
        If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
        With ContractSymbols(SymbolId)
            If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
               .OriginText <> "source" OrElse .StorageText <> "local" OrElse _
               .ArrayRank <> 0 OrElse .SubTypeId <> 0 OrElse _
               (.DataTypeId And &H1E0) <> 0 OrElse _
               (.Attributes And CONTRACT_SYMBOL_ATTRIB_REF) <> 0 Then Return 0
        End With
        Return SymbolId
    End With
End Function

Private Function SetgidSetuidIndexWrites(RootWrites() As LongInt, _
    RootWriteCounts() As LongInt, ByRef WorkLeft As LongInt) As Integer
    ReDim RootWrites(0 To UBound(ContractNodes))
    ReDim RootWriteCounts(0 To UBound(ContractNodes))
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt SymbolId
        Select Case ContractNodes(NodeId).ClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_ASSIGN, _
             FBLINT_SEMANTIC_NODE_CLASS_ADDROF
            SymbolId = SetgidSetuidWrittenScalar(ContractNodes(NodeId).LeftId, _
                WorkLeft)
        End Select
        If SymbolId < 1 Then Continue For
        Dim As LongInt RootId = ContractNodes(NodeId).RootId
        If RootId < 1 OrElse RootId > UBound(RootWrites) Then Return 0
        RootWriteCounts(RootId) += 1
        If RootWrites(RootId) = 0 Then
            RootWrites(RootId) = SymbolId
        ElseIf RootWrites(RootId) <> SymbolId Then
            RootWrites(RootId) = -1
        End If
    Next NodeId
    Return -1
End Function

' -------------------------------------------------------------------------
' Bounded path-state propagation
' -------------------------------------------------------------------------

Private Sub SetgidSetuidQueue(ByVal Slot As LongInt, ByVal State As LongInt, _
    ByVal StateCount As LongInt, Seen() As UByte, QueueSlots() As LongInt, _
    QueueStates() As LongInt, ByRef QueueCount As LongInt, _
    ByRef WriteIndex As LongInt, ByRef WorkLeft As LongInt)
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Slot < 1 OrElse State < 0 OrElse _
       State >= StateCount Then Exit Sub
    Dim As LongInt Key = (Slot - 1) * StateCount + State
    If Key < 0 OrElse Key > UBound(Seen) Then WorkLeft = -1: Exit Sub
    If Seen(Key) Then Exit Sub
    If QueueCount >= UBound(QueueSlots) + 1 Then WorkLeft = -1: Exit Sub
    Seen(Key) = 1: QueueSlots(WriteIndex) = Slot
    QueueStates(WriteIndex) = State
    WriteIndex = (WriteIndex + 1) Mod (UBound(QueueSlots) + 1)
    QueueCount += 1
End Sub

Private Function SetgidSetuidBranchShape(ByRef Graph As SemanticFlowGraph, _
    ByVal Slot As LongInt) As Integer
    Dim As Integer FallthroughCount, ConditionalCount, OtherCount
    Dim As LongInt EdgeRow = Graph.Nodes(Slot).FirstSuccessor
    Do While EdgeRow > 0
        Select Case Graph.Edges(EdgeRow).TransferKind
        Case SEMANTIC_FLOW_FALLTHROUGH: FallthroughCount += 1
        Case SEMANTIC_FLOW_CONDITIONAL: ConditionalCount += 1
        Case Else: OtherCount += 1
        End Select
        EdgeRow = Graph.Edges(EdgeRow).NextSuccessor
    Loop
    Return (FallthroughCount = 1 AndAlso ConditionalCount = 1 AndAlso _
        OtherCount = 0)
End Function

Private Function SetgidSetuidAnalyzePhase(ByRef Graph As SemanticFlowGraph, _
    Events() As UByte, ResultSymbols() As LongInt, CallSlots() As LongInt, _
    Locations() As LongInt, RootWrites() As LongInt, _
    RootWriteCounts() As LongInt, ConditionSymbols() As LongInt, _
    ZeroTruth() As UByte, ConditionKnown() As UByte, Reported() As UByte, _
    Pending() As SetgidSetuidFinding, ByRef PendingCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If Graph.NodeCount = 0 OrElse Graph.HasUnknown Then Return -1
    Dim As LongInt DenseSymbols()
    ReDim DenseSymbols(0 To UBound(ContractSymbols))
    Dim As LongInt Symbols()
    ReDim Symbols(0 To Graph.NodeCount)
    Dim As LongInt SymbolCount
    For Slot As LongInt = 1 To Graph.NodeCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt RootId = Graph.Nodes(Slot).RootIdentity
        If RootId < 1 OrElse RootId > UBound(Events) Then
            FailureText = "privilege graph root is out of range": Return 0
        End If
        If Events(RootId) = PRIVILEGE_EVENT_SETUID AndAlso _
           ResultSymbols(RootId) > 0 AndAlso _
           RootWriteCounts(RootId) <= 1 Then
            Dim As LongInt SymbolId = ResultSymbols(RootId)
            If DenseSymbols(SymbolId) = 0 Then
                SymbolCount += 1: DenseSymbols(SymbolId) = SymbolCount
                Symbols(SymbolCount) = SymbolId
            End If
        End If
    Next Slot
    Dim As LongInt StateCount = PRIVILEGE_STATE_TRACKED_BASE + SymbolCount
    If StateCount < PRIVILEGE_STATE_TRACKED_BASE OrElse _
       Graph.NodeCount > SETGID_SETUID_ORDER_STATE_LIMIT \ StateCount Then
        FailureText = "privilege path state exceeds its bounded capacity": Return 0
    End If
    Dim As LongInt Capacity = Graph.NodeCount * StateCount
    Dim As UByte Seen()
    Dim As LongInt QueueSlots(), QueueStates()
    ReDim Seen(0 To Capacity - 1)
    ReDim QueueSlots(0 To Capacity - 1)
    ReDim QueueStates(0 To Capacity - 1)
    Dim As LongInt QueueCount, ReadIndex, WriteIndex
    SetgidSetuidQueue 1, PRIVILEGE_STATE_IRRELEVANT, StateCount, _
        Seen(), QueueSlots(), QueueStates(), QueueCount, WriteIndex, WorkLeft
    Do While QueueCount > 0 AndAlso WorkLeft >= 0
        Dim As LongInt Slot = QueueSlots(ReadIndex)
        Dim As LongInt State = QueueStates(ReadIndex)
        ReadIndex = (ReadIndex + 1) Mod Capacity: QueueCount -= 1
        Dim As LongInt RootId = Graph.Nodes(Slot).RootIdentity
        If State >= PRIVILEGE_STATE_TRACKED_BASE Then
            Dim As LongInt TrackedSymbol = _
                Symbols(State - PRIVILEGE_STATE_TRACKED_BASE + 1)
            If RootWrites(RootId) = -1 OrElse _
               RootWrites(RootId) = TrackedSymbol Then _
                State = PRIVILEGE_STATE_SETUID
        End If
        Select Case Events(RootId)
        Case PRIVILEGE_EVENT_RESET
            State = PRIVILEGE_STATE_IRRELEVANT
        Case PRIVILEGE_EVENT_SETUID
            If State = PRIVILEGE_STATE_SETGID Then
                State = PRIVILEGE_STATE_IRRELEVANT
            Else
                Dim As LongInt SymbolId = ResultSymbols(RootId)
                If SymbolId > 0 AndAlso RootWriteCounts(RootId) <= 1 AndAlso _
                   DenseSymbols(SymbolId) > 0 Then
                    State = PRIVILEGE_STATE_TRACKED_BASE + _
                        DenseSymbols(SymbolId) - 1
                Else
                    State = PRIVILEGE_STATE_SETUID
                End If
            End If
        Case PRIVILEGE_EVENT_SETGID
            If State >= PRIVILEGE_STATE_SETUID Then
                Dim As LongInt CallSlot = CallSlots(RootId)
                If CallSlot < 1 OrElse CallSlot > UBound(Reported) OrElse _
                   Locations(RootId) = 0 Then
                    FailureText = "suspicious setgid call has no report site"
                    Return 0
                End If
                If Reported(CallSlot) = 0 Then
                    Dim As LongInt LocationRow = Locations(RootId)
                    Dim As LongInt SourceRow = Schema27Find("SRC", _
                        Schema27Value(LocationRow, 4))
                    Dim As LongInt FileRow = Schema27Find("FILE", _
                        Schema27Value(SourceRow, 3))
                    If FileRow = 0 OrElse _
                       Schema27Number(LocationRow, 5) < 1 OrElse _
                       Schema27Number(LocationRow, 6) < 0 Then
                        FailureText = "suspicious setgid location is incomplete"
                        Return 0
                    End If
                    Pending(PendingCount).Path = Schema27Value(FileRow, 2)
                    Pending(PendingCount).LineNumber = _
                        Schema27Number(LocationRow, 5)
                    Pending(PendingCount).ColumnNumber = _
                        Schema27Number(LocationRow, 6) + 1
                    PendingCount += 1: Reported(CallSlot) = 1
                End If
                State = PRIVILEGE_STATE_IRRELEVANT
            Else
                State = PRIVILEGE_STATE_SETGID
            End If
        End Select
        Dim As LongInt StatementRow = Schema27Find("ST", _
            LTrim(Str(Graph.Nodes(Slot).StatementIdentity)))
        Dim As Integer Refines = (StatementRow > 0 AndAlso _
            ConditionKnown(StatementRow) AndAlso _
            SetgidSetuidBranchShape(Graph, Slot))
        Dim As LongInt EdgeRow = Graph.Nodes(Slot).FirstSuccessor
        Do While EdgeRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit Do
            Dim As LongInt TargetSlot = Graph.Edges(EdgeRow).TargetSlot
            If TargetSlot > 0 Then
                Dim As LongInt EdgeState = State
                If Refines AndAlso State >= PRIVILEGE_STATE_TRACKED_BASE AndAlso _
                   Symbols(State - PRIVILEGE_STATE_TRACKED_BASE + 1) = _
                   ConditionSymbols(StatementRow) Then
                    Dim As Integer ExcludesZero
                    If Graph.Edges(EdgeRow).TransferKind = _
                       SEMANTIC_FLOW_FALLTHROUGH Then
                        ExcludesZero = (ZeroTruth(StatementRow) = 0)
                    ElseIf Graph.Edges(EdgeRow).TransferKind = _
                       SEMANTIC_FLOW_CONDITIONAL Then
                        ExcludesZero = (ZeroTruth(StatementRow) <> 0)
                    End If
                    If ExcludesZero Then _
                        EdgeState = PRIVILEGE_STATE_IRRELEVANT
                End If
                SetgidSetuidQueue TargetSlot, EdgeState, StateCount, Seen(), _
                    QueueSlots(), QueueStates(), QueueCount, WriteIndex, WorkLeft
            End If
            EdgeRow = Graph.Edges(EdgeRow).NextSuccessor
        Loop
    Loop
    If WorkLeft < 0 Then Return 0
    Return -1
End Function

' -------------------------------------------------------------------------
' Rule orchestration and atomic publication
' -------------------------------------------------------------------------

Sub RunSetgidSetuidOrderChecks(ByRef RootPath As String)
    Dim As String RuleId = SETGID_SETUID_ORDER_RULE_ID
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled(RuleId, "sec") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse _
       ContractFactsComplete = 0 Then Exit Sub
    Dim As LongInt WorkLeft = SETGID_SETUID_ORDER_WORK_LIMIT
    Dim As String FailureText
    Dim As LongInt ModuleRow = Schema27First("M")
    Do While ModuleRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Do
        Dim As LongInt ModuleOrdinal = Schema27Rows(ModuleRow).ModuleOrdinal
        If ExpressionReceiptCapability(ModuleOrdinal, _
           "procedure-linkage") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, _
           "selected-call-argument-inputs") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, _
           "parsed-expression-origins") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, _
           "source-assignment-targets") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, _
           "if-condition-inputs") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, _
           "statement-control-operations") = 0 Then
            FailureText = "privilege ordering inputs are unavailable": Exit Do
        End If
        ModuleRow = Schema27Rows(ModuleRow).NextTag
    Loop
    If WorkLeft < 0 Then FailureText = "privilege input budget exceeded"
    If Len(FailureText) Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As SemanticCallIndex Calls
    Dim As SemanticFlowIndex Flow
    If SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 OrElse _
       SemanticFlowIndexBuild(Flow, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As UByte Events(), ZeroTruth(), ConditionKnown()
    Dim As LongInt ResultSymbols(), CallSlots(), Locations()
    Dim As LongInt RootWrites(), RootWriteCounts(), ConditionSymbols()
    If SetgidSetuidIndexEvents(Calls, Events(), ResultSymbols(), CallSlots(), _
       Locations(), WorkLeft, FailureText) = 0 OrElse _
       SetgidSetuidIndexWrites(RootWrites(), RootWriteCounts(), WorkLeft) = 0 OrElse _
       SetgidSetuidIndexConditions(ConditionSymbols(), ZeroTruth(), _
       ConditionKnown(), WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then _
            FailureText = "privilege ordering index is incomplete"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As SetgidSetuidFinding Pending()
    ReDim Pending(0 To Calls.NodeCount)
    Dim As UByte Reported()
    ReDim Reported(0 To Calls.NodeCount)
    Dim As LongInt PendingCount
    Dim As LongInt PhaseRow = Schema27First("PH")
    Do While PhaseRow > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Do
        If Schema27Number(PhaseRow, 4) = 1 Then
            Dim As SemanticFlowGraph Graph
            If SemanticFlowGraphBuildReachability(Flow, _
               Schema27Number(PhaseRow, 1), Graph, WorkLeft, FailureText) = 0 Then _
                Exit Do
            If SetgidSetuidAnalyzePhase(Graph, Events(), ResultSymbols(), _
               CallSlots(), Locations(), RootWrites(), RootWriteCounts(), _
               ConditionSymbols(), ZeroTruth(), ConditionKnown(), Reported(), _
               Pending(), PendingCount, WorkLeft, FailureText) = 0 Then Exit Do
        End If
        PhaseRow = Schema27Rows(PhaseRow).NextTag
    Loop
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then _
        FailureText = "privilege path traversal budget exceeded"
    If Len(FailureText) Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As String MessageText = "setgid(getgid()) follows setuid(getuid()) on an accepted path; the earlier user-ID drop may make the group-ID drop fail. Change the group ID before changing the user ID and check both results."
    If PendingCount > 0 Then
        BeginFindingPublicationPlan WorkLeft
        For Slot As LongInt = 0 To PendingCount - 1
            If PlanFindingPublication(Pending(Slot).Path, _
               Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, RuleId, _
               MessageText) = 0 Then Exit For
        Next Slot
        If FinishFindingPublicationPlan() = 0 Then
            RecordAnalysisFailure "fb-linter: privilege finding publication failed for " + RootPath
            Exit Sub
        End If
    End If
    ConstantInitializeReporting
    Dim As String CategoryText = "sec"
    For Slot As LongInt = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, _
            Pending(Slot).ColumnNumber, RuleId, MessageText, CategoryText, _
            SEVERITY_WARNING
    Next Slot
End Sub

#EndIf
' end of fb_linter_setgid_setuid_order.bi
