' Project: fb-linter native integral value flow
' File: fb_linter_integral_value_flow.bi
' Purpose: Query native scalar bits at accepted executable program points.
' Responsibilities: Typed stores, call-clobbered storage and CFG joins.
' This file intentionally does NOT parse source, predict aliases or model callees.
#Ifndef FB_LINTER_INTEGRAL_VALUE_FLOW_BI
#Define FB_LINTER_INTEGRAL_VALUE_FLOW_BI
#Include Once "fb_linter_semantic_flow_graph.bi"
#Include Once "fb_linter_integral_arithmetic.bi"

' The provider owns one synchronous phase snapshot. It has no shared cache.
' Two cell vectors own at most 2 * CELL_LIMIT * SizeOf(SemanticKnownBits) bytes.
' Entry values are unknown, even if a source declaration has an initializer;
' only a proved executable store or initialization can establish its value.
Const INTEGRAL_FLOW_VARIABLE_LIMIT As LongInt = 1024
Const INTEGRAL_FLOW_CELL_LIMIT As LongInt = 131072

Type IntegralValueFlow
    Graph As SemanticFlowGraph
    VariableCount As LongInt
    VariableSlots(Any) As LongInt
    Types(Any) As SemanticKnownBits
    UnsafeVariables(Any) As UByte
    CallClobbered(Any) As UByte
    Incoming(Any) As SemanticKnownBits
    Outgoing(Any) As SemanticKnownBits
    Seen(Any) As UByte
    Ready As Integer
End Type

' -------------------------------------------------------------------------
' Native storage identity and effect boundaries
' -------------------------------------------------------------------------

Private Function IntegralFlowCandidate(ByVal SymbolId As LongInt) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        If .ClassId <> 1 OrElse .OriginText <> "source" OrElse _
           .ArrayRank <> 0 OrElse (.DataTypeId And &h1e0) <> 0 Then Return 0
        If Schema20Choice(.StorageText, "|local|static|shared|global|external|") = 0 Then Return 0
        If .StorageText = "local" AndAlso (.Attributes And &h80) = 0 Then Return 0
        ' symb.bi LOCAL=0x80, PARAMVARBYVAL=0x8000. A value parameter owns
        ' its scalar copy; reference/descriptor parameters do not. Shared,
        ' static and external objects are admitted but remain call-clobbered.
        Dim As LongInt Rejected = &h4 Or &h1000 Or &h2000 Or _
            &h4000 Or &h10000 Or &h20000 Or &h40000 Or &h80000
        If (.Attributes And Rejected) <> 0 Then Return 0
        Select Case .DataTypeId And 31
        Case 2, 3, 5, 6, 8 To 14: Return -1
        End Select
    End With
    Return 0
End Function

Private Function IntegralFlowVariable(ByRef Flow As IntegralValueFlow, ByVal SymbolId As LongInt) As LongInt
    Dim As LongInt RowIndex = Schema27Find("T", LTrim(Str(SymbolId)))
    If RowIndex < 1 OrElse RowIndex > UBound(Flow.VariableSlots) Then Return 0
    Return Flow.VariableSlots(RowIndex)
End Function

' A direct store to a separate local object cannot overwrite an accessible
' integer elsewhere. This also applies to untracked local pointer slots:
' storing @flags in a pointer is an observation, not a write through it.
' Require the complete native object type/extent rather than trusting its name.
Private Function IntegralFlowOwnedDestination(ByRef Calls As SemanticCallIndex, ByVal Slot As LongInt) As Integer
    Dim As LongInt RowIndex = Calls.Nodes(Slot).RowIndex, SymbolId = Schema27Number(RowIndex, 9)
    If Schema27Number(RowIndex, 4) <> 17 OrElse SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        If .ClassId <> 1 OrElse .OriginText <> "source" OrElse .StorageText <> "local" OrElse _
           (.Attributes And &h80) = 0 OrElse .ArrayRank <> 0 OrElse .ElementBytes < 1 Then Return 0
        Dim As LongInt Rejected = &h1 Or &h2 Or &h4 Or &h8 Or &h10 Or &h1000 Or &h2000 Or _
            &h4000 Or &h10000 Or &h20000 Or &h40000 Or &h80000
        If (.Attributes And Rejected) <> 0 OrElse Schema27Number(RowIndex, 8) <> .DataTypeId OrElse _
           Schema27Property(Schema27Value(RowIndex, 1), "byte-offset") <> "0" Then Return 0
        Dim As LongInt TypeRow = Schema27Find("NT", "node", Schema27Value(RowIndex, 1), "value")
        ' NT field5 is nominal subtype; field6 is pointer depth. Comparing a
        ' pointer's depth to the symbol's subtype would reject every Ptr slot.
        Return (TypeRow > 0 AndAlso Schema27Number(TypeRow, 5) = .SubTypeId AndAlso Schema27Number(TypeRow, 9) = .ElementBytes)
    End With
End Function

' A DECL-owned fill writes the declared object and does not retain its address.
' Validate the whole native path and extent; a general MEM operation or a
' source pointer assignment must not inherit this nonescape proof.
Private Function IntegralFlowZeroInitialization(ByRef Calls As SemanticCallIndex, ByVal DeclarationSlot As LongInt, _
    ByRef VariableSlot As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    VariableSlot = 0
    If DeclarationSlot < 1 OrElse DeclarationSlot > Calls.NodeCount Then Return 0
    Dim As LongInt DeclarationRow = Calls.Nodes(DeclarationSlot).RowIndex
    If Schema27Number(DeclarationRow, 4) <> 24 Then Return 0
    Dim As LongInt SymbolId = Schema27Number(DeclarationRow, 9)
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        If .ClassId <> 1 OrElse .StorageText <> "local" OrElse (.Attributes And &h80) = 0 OrElse _
           (.Attributes And (&h1 Or &h2 Or &h8 Or &h10 Or &h4000 Or &h8000 Or &h10000 Or &h20000 Or &h40000 Or &h80000)) <> 0 OrElse _
           .ArrayRank <> 0 OrElse .ElementBytes < 1 Then Return 0
    End With
    Dim As LongInt MemorySlot = Calls.Nodes(DeclarationSlot).LeftSlot
    If MemorySlot = 0 OrElse Calls.Nodes(DeclarationSlot).RightSlot <> 0 Then Return 0
    Dim As LongInt MemoryRow = Calls.Nodes(MemorySlot).RowIndex
    If Schema27Number(MemoryRow, 4) <> 12 OrElse _
       Schema27Property(Schema27Value(MemoryRow, 1), "memory-operation") <> "fill" OrElse _
       Schema27Property(Schema27Value(MemoryRow, 1), "fill-byte") <> "0" Then Return 0
    Dim As LongInt AddressSlot = Calls.Nodes(MemorySlot).LeftSlot, SizeSlot = Calls.Nodes(MemorySlot).RightSlot
    If AddressSlot = 0 OrElse SizeSlot = 0 OrElse _
       Schema27Number(Calls.Nodes(AddressSlot).RowIndex, 4) <> 6 OrElse Calls.Nodes(AddressSlot).RightSlot <> 0 Then Return 0
    Dim As LongInt CandidateSlot = Calls.Nodes(AddressSlot).LeftSlot
    If CandidateSlot = 0 Then Return 0
    Dim As LongInt VariableRow = Calls.Nodes(CandidateSlot).RowIndex
    If Schema27Number(VariableRow, 4) <> 17 OrElse Schema27Number(VariableRow, 9) <> SymbolId OrElse _
       Schema27Number(VariableRow, 8) <> ContractSymbols(SymbolId).DataTypeId OrElse _
       Schema27Property(Schema27Value(VariableRow, 1), "byte-offset") <> "0" Then Return 0
    Dim As SemanticKnownBits SizeValue
    If SemanticNativeKnownBits(Calls, SizeSlot, SizeValue, WorkLeft, FailureText) = 0 Then Return 0
    If SizeValue.Bits = 0 OrElse (SizeValue.OneBits Or SizeValue.ZeroBits) <> SemanticKnownBitsMask(SizeValue.Bits) OrElse _
       SizeValue.OneBits <> CULngInt(ContractSymbols(SymbolId).ElementBytes) Then Return 0
    VariableSlot = CandidateSlot
    Return -1
End Function

' This is not a callee-purity test. An automatic scalar whose address never
' leaves this phase is not accessible to a callee. Its value survives an
' unrelated call even when that call changes globals, heap or I/O state.
' Reject explicit writes and compiler copyback packets: those can modify the
' caller after argument evaluation without exposing the original slot itself.
Private Function IntegralFlowPrivateEffects(ByRef Calls As SemanticCallIndex, ByVal Slot As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String, ByRef HasCalls As Integer, ByVal Depth As Integer = 0) As Integer
    If Slot = 0 Then Return -1
    If Depth > 64 Then FailureText = "integral flow effect depth exceeded": Return 0
    If SemanticValueSpendWork(WorkLeft, "integral flow effect budget exceeded", FailureText) = 0 Then Return 0
    Dim As LongInt RowIndex = Calls.Nodes(Slot).RowIndex, ClassId = Schema27Number(RowIndex, 4)
    Select Case ClassId
    Case 16, 17, 23: Return (Calls.Nodes(Slot).LeftSlot = 0 AndAlso Calls.Nodes(Slot).RightSlot = 0)
    Case 3, 4
        If Schema27Value(RowIndex, 7) <> "builtin" Then Return 0
    Case 5, 6, 10, 15, 18 To 20, 22
    Case 9
        HasCalls = -1
        Dim As String CopybackText = Schema27Property(Schema27Value(RowIndex, 1), "copyback-count")
        If Len(CopybackText) = 0 Then FailureText = "integral flow call copyback state is missing": Return 0
        If CopybackText <> "0" Then Return 0
    Case Else: Return 0
    End Select
    If IntegralFlowPrivateEffects(Calls, Calls.Nodes(Slot).LeftSlot, WorkLeft, FailureText, HasCalls, Depth + 1) = 0 Then Return 0
    Return IntegralFlowPrivateEffects(Calls, Calls.Nodes(Slot).RightSlot, WorkLeft, FailureText, HasCalls, Depth + 1)
End Function

' Address-exposed scalars can retain a proved value until an effect can write
' them. Exposure is phase-wide, so an earlier call may conservatively lose a
' value before the actual address observation. Retyped/offset VAR snapshots
' still exclude the whole scalar: they cannot mean a complete typed slot.
Private Function IntegralFlowIndexVariables(ByRef Calls As SemanticCallIndex, ByRef Flow As IntegralValueFlow, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim Flow.VariableSlots(0 To Schema27RowCount)
    ReDim Flow.Types(0 To INTEGRAL_FLOW_VARIABLE_LIMIT)
    ReDim Flow.UnsafeVariables(0 To INTEGRAL_FLOW_VARIABLE_LIMIT)
    ReDim Flow.CallClobbered(0 To INTEGRAL_FLOW_VARIABLE_LIMIT)
    For Slot As LongInt = 1 To Calls.NodeCount
        If SemanticValueSpendWork(WorkLeft, "integral flow storage budget exceeded", FailureText) = 0 Then Return 0
        Dim As LongInt RowIndex = Calls.Nodes(Slot).RowIndex
        If Schema27Number(Schema27Find("NP", Schema27Value(RowIndex, 1)), 2) <> Flow.Graph.PhaseIdentity OrElse _
           Schema27Number(RowIndex, 4) <> 17 Then Continue For
        Dim As LongInt SymbolId = Schema27Number(RowIndex, 9)
        If IntegralFlowCandidate(SymbolId) = 0 Then Continue For
        If Schema27Find("NT", "node", Schema27Value(RowIndex, 1), "value") = 0 Then
            FailureText = "integral flow variable type is missing": Return 0
        End If
        Dim As LongInt TypeRow = Schema27Find("T", LTrim(Str(SymbolId))), VariableSlot = Flow.VariableSlots(TypeRow)
        If TypeRow = 0 Then FailureText = "integral flow storage identity is missing": Return 0
        If VariableSlot = 0 Then
            If Flow.VariableCount >= INTEGRAL_FLOW_VARIABLE_LIMIT Then FailureText = "integral flow variable limit exceeded": Return 0
            Flow.VariableCount += 1: VariableSlot = Flow.VariableCount: Flow.VariableSlots(TypeRow) = VariableSlot
            If SemanticNativeKnownBits(Calls, Slot, Flow.Types(VariableSlot), WorkLeft, FailureText) = 0 Then Return 0
            If ContractSymbols(SymbolId).StorageText <> "local" OrElse _
               (ContractSymbols(SymbolId).Attributes And (&h1 Or &h2 Or &h8 Or &h10)) <> 0 Then Flow.CallClobbered(VariableSlot) = 1
        End If
        If Schema27Property(Schema27Value(RowIndex, 1), "byte-offset") <> "0" OrElse _
           Schema27Number(RowIndex, 8) <> ContractSymbols(SymbolId).DataTypeId OrElse Flow.Types(VariableSlot).Bits = 0 Then
            Flow.UnsafeVariables(VariableSlot) = 1
            Flow.CallClobbered(VariableSlot) = 1
        End If
        Dim As LongInt ParentId = Schema27Number(RowIndex, 2)
        If Schema27Value(RowIndex, 3) <> "root" Then
            Dim As LongInt ParentRow = Schema27Find("N", LTrim(Str(ParentId)))
            If Schema27Number(ParentRow, 4) = 6 Then
                Dim As LongInt MemoryRow = Schema27Find("N", Schema27Value(ParentRow, 2))
                Dim As LongInt DeclarationRow = Schema27Find("N", Schema27Value(MemoryRow, 2)), InitializedSlot
                Dim As LongInt DeclarationSlot = Calls.RowToNode(DeclarationRow)
                If IntegralFlowZeroInitialization(Calls, DeclarationSlot, InitializedSlot, WorkLeft, FailureText) = 0 OrElse _
                   InitializedSlot <> Slot Then Flow.CallClobbered(VariableSlot) = 1
                If Len(FailureText) Then Return 0
            End If
        End If
    Next Slot
    ' OFFSET can retain an address without an ADDROF/VAR pair. Mark it as
    ' exposed too; declarations themselves are not address exposures.
    For Slot As LongInt = 1 To Calls.NodeCount
        If SemanticValueSpendWork(WorkLeft, "integral flow escape budget exceeded", FailureText) = 0 Then Return 0
        Dim As LongInt RowIndex = Calls.Nodes(Slot).RowIndex
        If Schema27Number(Schema27Find("NP", Schema27Value(RowIndex, 1)), 2) <> Flow.Graph.PhaseIdentity OrElse _
           Schema27Number(RowIndex, 4) <> 23 Then Continue For
        Dim As LongInt VariableSlot = IntegralFlowVariable(Flow, Schema27Number(RowIndex, 9))
        If VariableSlot > 0 Then Flow.CallClobbered(VariableSlot) = 1
    Next Slot
    Return -1
End Function

' -------------------------------------------------------------------------
' Integer expressions evaluated against an incoming automatic-storage state
' -------------------------------------------------------------------------

Private Function IntegralFlowValue(ByRef Calls As SemanticCallIndex, ByRef Flow As IntegralValueFlow, _
    Values() As SemanticKnownBits, ByVal CellBase As LongInt, ByVal Slot As LongInt, ByRef Result As SemanticKnownBits, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String, ByVal Depth As Integer = 0) As Integer
    If Depth > 64 Then FailureText = "integral flow value depth exceeded": Return 0
    If SemanticNativeKnownBits(Calls, Slot, Result, WorkLeft, FailureText) = 0 Then Return 0
    Dim As LongInt RowIndex = Calls.Nodes(Slot).RowIndex, ClassId = Schema27Number(RowIndex, 4)
    If Result.Bits = 0 OrElse ClassId = 16 Then Return -1
    If ClassId = 17 Then
        Dim As LongInt VariableSlot = IntegralFlowVariable(Flow, Schema27Number(RowIndex, 9))
        If VariableSlot > 0 AndAlso Flow.UnsafeVariables(VariableSlot) = 0 Then
            SemanticKnownBitsConvert Values(CellBase + VariableSlot), Result
        End If
        Return -1
    End If
    Dim As String OperatorText = Schema27Value(RowIndex, 6)
    If ClassId <> 5 AndAlso Not (ClassId = 4 AndAlso Schema20Choice(OperatorText, "|not|negate|unary-plus|")) AndAlso _
       Not (ClassId = 3 AndAlso Schema20Choice(OperatorText, "|or|and|xor|equivalence|implication|add|subtract|multiply|integer-divide|modulo|shift-left|shift-right|")) Then Return -1
    If (ClassId = 3 OrElse ClassId = 4) AndAlso Schema27Value(RowIndex, 7) <> "builtin" Then Return -1
    Result.OneBits = 0: Result.ZeroBits = 0
    Dim As LongInt LeftSlot = Calls.Nodes(Slot).LeftSlot, RightSlot = Calls.Nodes(Slot).RightSlot
    If LeftSlot = 0 OrElse (ClassId = 3 AndAlso RightSlot = 0) Then FailureText = "integral flow operand is missing": Return 0
    Dim As SemanticKnownBits LeftValue, RightValue, SelectedLeft = Result, SelectedRight = Result
    If IntegralFlowValue(Calls, Flow, Values(), CellBase, LeftSlot, LeftValue, WorkLeft, FailureText, Depth + 1) = 0 Then Return 0
    SemanticKnownBitsConvert LeftValue, SelectedLeft
    If ClassId = 5 Then Result = SelectedLeft: Return -1
    Dim As ULongInt WordMask = SemanticKnownBitsMask(Result.Bits), ArithmeticWord
    If ClassId = 4 Then
        Select Case OperatorText
        Case "not": Result.OneBits = SelectedLeft.ZeroBits: Result.ZeroBits = SelectedLeft.OneBits
        Case "unary-plus": Result = SelectedLeft
        Case "negate"
            If (SelectedLeft.OneBits Or SelectedLeft.ZeroBits) = WordMask Then
                If IntegralArithmeticApply("subtract", Result.Bits, Result.SignedValue, 0, SelectedLeft.OneBits, ArithmeticWord) Then
                    Result.OneBits = ArithmeticWord: Result.ZeroBits = WordMask Xor ArithmeticWord
                End If
            End If
        End Select
        Return -1
    End If
    If IntegralFlowValue(Calls, Flow, Values(), CellBase, RightSlot, RightValue, WorkLeft, FailureText, Depth + 1) = 0 Then Return 0
    SemanticKnownBitsConvert RightValue, SelectedRight
    Select Case OperatorText
    Case "or": Result.OneBits = SelectedLeft.OneBits Or SelectedRight.OneBits: Result.ZeroBits = SelectedLeft.ZeroBits And SelectedRight.ZeroBits
    Case "and": Result.OneBits = SelectedLeft.OneBits And SelectedRight.OneBits: Result.ZeroBits = SelectedLeft.ZeroBits Or SelectedRight.ZeroBits
    Case "xor", "equivalence"
        Result.OneBits = (SelectedLeft.OneBits And SelectedRight.ZeroBits) Or (SelectedLeft.ZeroBits And SelectedRight.OneBits)
        Result.ZeroBits = (SelectedLeft.OneBits And SelectedRight.OneBits) Or (SelectedLeft.ZeroBits And SelectedRight.ZeroBits)
        If OperatorText = "equivalence" Then Swap Result.OneBits, Result.ZeroBits
    Case "implication": Result.OneBits = SelectedLeft.ZeroBits Or SelectedRight.OneBits: Result.ZeroBits = SelectedLeft.OneBits And SelectedRight.ZeroBits
    Case "add", "subtract", "multiply", "integer-divide", "modulo", "shift-left", "shift-right"
        If (SelectedLeft.OneBits Or SelectedLeft.ZeroBits) = WordMask AndAlso _
           (SelectedRight.OneBits Or SelectedRight.ZeroBits) = WordMask Then
            Dim As ULongInt RightWord = SelectedRight.OneBits
            If OperatorText = "shift-left" OrElse OperatorText = "shift-right" Then
                ' Count conversion must not truncate an unproved high part
                ' into a seemingly valid shift. Use its full selected word.
                If RightValue.Bits = 0 OrElse (RightValue.OneBits Or RightValue.ZeroBits) <> SemanticKnownBitsMask(RightValue.Bits) Then Return -1
                RightWord = RightValue.OneBits
            End If
            If IntegralArithmeticApply(OperatorText, Result.Bits, Result.SignedValue, SelectedLeft.OneBits, RightWord, ArithmeticWord) Then
                Result.OneBits = ArithmeticWord: Result.ZeroBits = WordMask Xor ArithmeticWord
            End If
        End If
    End Select
    Return -1
End Function

Private Sub IntegralFlowForget(ByRef Flow As IntegralValueFlow, Values() As SemanticKnownBits)
    For Slot As LongInt = 1 To Flow.VariableCount
        Values(Slot) = Flow.Types(Slot)
    Next Slot
End Sub

Private Function IntegralFlowForgetAccessible(ByRef Flow As IntegralValueFlow, Values() As SemanticKnownBits, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    For Slot As LongInt = 1 To Flow.VariableCount
        If SemanticValueSpendWork(WorkLeft, "integral flow clobber budget exceeded", FailureText) = 0 Then Return 0
        If Flow.CallClobbered(Slot) Then Values(Slot) = Flow.Types(Slot)
    Next Slot
    Return -1
End Function

Private Function IntegralFlowTransfer(ByRef Calls As SemanticCallIndex, ByRef Flow As IntegralValueFlow, _
    ByVal Slot As LongInt, Values() As SemanticKnownBits, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String, ByVal Depth As Integer = 0) As Integer
    If Slot = 0 Then Return -1
    If Depth > 64 Then FailureText = "integral flow transfer depth exceeded": Return 0
    If SemanticValueSpendWork(WorkLeft, "integral flow transfer budget exceeded", FailureText) = 0 Then Return 0
    Dim As LongInt RowIndex = Calls.Nodes(Slot).RowIndex, ClassId = Schema27Number(RowIndex, 4)
    Dim As LongInt LeftSlot = Calls.Nodes(Slot).LeftSlot, RightSlot = Calls.Nodes(Slot).RightSlot
    Select Case ClassId
    Case 15
        ' Native LINK sequencing is left then right, regardless of its value edge.
        If IntegralFlowTransfer(Calls, Flow, LeftSlot, Values(), WorkLeft, FailureText, Depth + 1) = 0 Then Return 0
        Return IntegralFlowTransfer(Calls, Flow, RightSlot, Values(), WorkLeft, FailureText, Depth + 1)
    Case 2
        If LeftSlot > 0 AndAlso RightSlot > 0 Then
            Dim As LongInt LeftRow = Calls.Nodes(LeftSlot).RowIndex
            Dim As Integer HasCalls = 0
            If Schema27Number(LeftRow, 4) = 17 AndAlso IntegralFlowPrivateEffects(Calls, RightSlot, WorkLeft, FailureText, HasCalls) Then
                If HasCalls Then
                    If IntegralFlowForgetAccessible(Flow, Values(), WorkLeft, FailureText) = 0 Then Return 0
                End If
                Dim As LongInt VariableSlot = IntegralFlowVariable(Flow, Schema27Number(LeftRow, 9))
                If VariableSlot > 0 Then
                    Dim As SemanticKnownBits Value, Selected = Flow.Types(VariableSlot)
                    If Flow.UnsafeVariables(VariableSlot) = 0 Then
                        If IntegralFlowValue(Calls, Flow, Values(), 0, RightSlot, Value, WorkLeft, FailureText) = 0 Then Return 0
                        SemanticKnownBitsConvert Value, Selected
                    End If
                    ' Distinct global/extern symbols can share a C alias.
                    ' Without a storage-disjointness proof, a store through
                    ' one accessible symbol invalidates its possible peers.
                    If Flow.CallClobbered(VariableSlot) Then
                        If IntegralFlowForgetAccessible(Flow, Values(), WorkLeft, FailureText) = 0 Then Return 0
                    End If
                    Values(VariableSlot) = Selected
                Else
                    If IntegralFlowOwnedDestination(Calls, LeftSlot) = 0 Then
                        If IntegralFlowForgetAccessible(Flow, Values(), WorkLeft, FailureText) = 0 Then Return 0
                    End If
                End If
                Return -1
            End If
        End If
    Case 24
        Dim As LongInt VariableSlot = IntegralFlowVariable(Flow, Schema27Number(RowIndex, 9))
        If VariableSlot > 0 Then Values(VariableSlot) = Flow.Types(VariableSlot)
        Dim As LongInt InitializedSlot
        If IntegralFlowZeroInitialization(Calls, Slot, InitializedSlot, WorkLeft, FailureText) Then
            If VariableSlot > 0 AndAlso Flow.UnsafeVariables(VariableSlot) = 0 Then
                Values(VariableSlot).ZeroBits = SemanticKnownBitsMask(Values(VariableSlot).Bits)
            End If
        ElseIf LeftSlot <> 0 Then
            Dim As Integer HasCalls = 0
            If IntegralFlowPrivateEffects(Calls, LeftSlot, WorkLeft, FailureText, HasCalls) = 0 Then
                IntegralFlowForget Flow, Values()
            ElseIf HasCalls Then
                If IntegralFlowForgetAccessible(Flow, Values(), WorkLeft, FailureText) = 0 Then Return 0
            End If
        End If
        If Len(FailureText) Then Return 0
        Return -1
    Case 0, 21, 33, 34: Return -1
    Case 7
        If LeftSlot = 0 AndAlso RightSlot = 0 Then Return -1
    Case Else
        Dim As Integer HasCalls = 0
        If IntegralFlowPrivateEffects(Calls, Slot, WorkLeft, FailureText, HasCalls) Then
            If HasCalls Then
                If IntegralFlowForgetAccessible(Flow, Values(), WorkLeft, FailureText) = 0 Then Return 0
            End If
            Return -1
        End If
    End Select
    ' Unknown writes, copybacks, assembly and conditional expression trees
    ' erase all facts. No callee purity or aliased-storage value is invented.
    IntegralFlowForget Flow, Values()
    Return (Len(FailureText) = 0)
End Function

' -------------------------------------------------------------------------
' Bounded forward fixed point with a separate unreachable-state marker
' -------------------------------------------------------------------------

Private Function IntegralFlowSolve(ByRef Calls As SemanticCallIndex, ByRef Flow As IntegralValueFlow, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt Stride = Flow.VariableCount + 1
    If Flow.Graph.NodeCount + 1 > INTEGRAL_FLOW_CELL_LIMIT \ Stride Then FailureText = "integral flow cell limit exceeded": Return 0
    Dim As LongInt Cells = (Flow.Graph.NodeCount + 1) * Stride
    ReDim Flow.Incoming(0 To Cells - 1), Flow.Outgoing(0 To Cells - 1), Flow.Seen(0 To Flow.Graph.NodeCount)
    Dim As SemanticKnownBits Values(0 To Flow.VariableCount)
    Dim As Integer Changed
    Do
        Changed = 0
        For Block As LongInt = 1 To Flow.Graph.NodeCount
            If Flow.Graph.Nodes(Block).Reachable = 0 Then Continue For
            If SemanticValueSpendWork(WorkLeft, "integral flow fixed point budget exceeded", FailureText) = 0 Then Return 0
            Dim As LongInt CellBase = Block * Stride, EdgeSlot = Flow.Graph.Nodes(Block).FirstPredecessor
            Dim As Integer HasInput = (Block = 1)
            IntegralFlowForget Flow, Values()
            Do While EdgeSlot > 0
                If SemanticValueSpendWork(WorkLeft, "integral flow join budget exceeded", FailureText) = 0 Then Return 0
                Dim As LongInt Predecessor = Flow.Graph.Edges(EdgeSlot).SourceSlot
                If Flow.Seen(Predecessor) Then
                    For VariableSlot As LongInt = 1 To Flow.VariableCount
                        If SemanticValueSpendWork(WorkLeft, "integral flow cell budget exceeded", FailureText) = 0 Then Return 0
                        Dim As LongInt Previous = Predecessor * Stride + VariableSlot
                        If HasInput Then
                            Values(VariableSlot).OneBits And= Flow.Outgoing(Previous).OneBits
                            Values(VariableSlot).ZeroBits And= Flow.Outgoing(Previous).ZeroBits
                        Else
                            Values(VariableSlot) = Flow.Outgoing(Previous)
                        End If
                    Next VariableSlot
                    HasInput = -1
                End If
                EdgeSlot = Flow.Graph.Edges(EdgeSlot).NextPredecessor
            Loop
            If HasInput = 0 Then Continue For
            For VariableSlot As LongInt = 1 To Flow.VariableCount
                Flow.Incoming(CellBase + VariableSlot) = Values(VariableSlot)
            Next VariableSlot
            Dim As LongInt RootRow = Schema27Find("N", LTrim(Str(Flow.Graph.Nodes(Block).RootIdentity)))
            Dim As LongInt RootSlot = Calls.RowToNode(RootRow)
            If RootSlot = 0 Then FailureText = "integral flow root is missing": Return 0
            If IntegralFlowTransfer(Calls, Flow, RootSlot, Values(), WorkLeft, FailureText) = 0 Then Return 0
            If Flow.Seen(Block) = 0 Then Changed = -1
            For VariableSlot As LongInt = 1 To Flow.VariableCount
                If SemanticValueSpendWork(WorkLeft, "integral flow result budget exceeded", FailureText) = 0 Then Return 0
                Dim As LongInt Cell = CellBase + VariableSlot
                If Flow.Outgoing(Cell).OneBits <> Values(VariableSlot).OneBits OrElse _
                   Flow.Outgoing(Cell).ZeroBits <> Values(VariableSlot).ZeroBits Then Changed = -1
                Flow.Outgoing(Cell) = Values(VariableSlot)
            Next VariableSlot
            Flow.Seen(Block) = 1
        Next Block
    Loop While Changed
    Flow.Ready = -1
    Return -1
End Function

Function IntegralFlowBuild(ByRef Calls As SemanticCallIndex, ByRef Index As SemanticFlowIndex, _
    ByVal PhaseId As LongInt, ByRef Flow As IntegralValueFlow, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Flow.Ready = 0: Flow.VariableCount = 0
    If SemanticFlowGraphBuildReachability(Index, PhaseId, Flow.Graph, WorkLeft, FailureText) = 0 Then Return 0
    If Flow.Graph.HasUnknown OrElse Flow.Graph.NodeCount = 0 Then Return -1
    If IntegralFlowIndexVariables(Calls, Flow, WorkLeft, FailureText) = 0 Then Return 0
    If Flow.VariableCount = 0 Then Return -1
    Return IntegralFlowSolve(Calls, Flow, WorkLeft, FailureText)
End Function

Function IntegralFlowCallArgument(ByRef Calls As SemanticCallIndex, ByRef Flow As IntegralValueFlow, _
    ByVal CallSlot As LongInt, ByVal ArgumentValueSlot As LongInt, ByRef Result As SemanticKnownBits, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If SemanticNativeKnownBits(Calls, ArgumentValueSlot, Result, WorkLeft, FailureText) = 0 Then Return 0
    If Flow.Ready = 0 Then Return -1
    If SemanticFlowGraphLive(Flow.Graph) = 0 Then FailureText = "integral flow snapshot is stale": Return 0
    Dim As LongInt CallRow = Calls.Nodes(CallSlot).RowIndex, NodeId = Schema27Number(CallRow, 1)
    Dim As LongInt RootId = ContractNodes(NodeId).RootId, BlockSlot
    For Slot As LongInt = 1 To Flow.Graph.NodeCount
        If SemanticValueSpendWork(WorkLeft, "integral flow call lookup budget exceeded", FailureText) = 0 Then Return 0
        If Flow.Graph.Nodes(Slot).RootIdentity = RootId Then BlockSlot = Slot: Exit For
    Next Slot
    If BlockSlot = 0 OrElse Flow.Seen(BlockSlot) = 0 Then Return -1
    ' Only a root call or a direct scalar result assignment has no prefix to
    ' evaluate. Eligible scalars survive nested calls, not explicit argument
    ' writes or copybacks. This is still not a callee-purity assumption.
    Dim As LongInt RootRow = Schema27Find("N", LTrim(Str(RootId))), RootSlot = Calls.RowToNode(RootRow)
    If RootSlot <> CallSlot Then
        If Schema27Number(RootRow, 4) <> 2 OrElse Calls.Nodes(RootSlot).RightSlot <> CallSlot Then Return -1
        Dim As LongInt LeftSlot = Calls.Nodes(RootSlot).LeftSlot
        If LeftSlot = 0 OrElse Schema27Number(Calls.Nodes(LeftSlot).RowIndex, 4) <> 17 Then Return -1
    End If
    Dim As LongInt ArgumentSlot = Calls.Nodes(CallSlot).RightSlot
    Dim As Integer HasCalls = 0
    Do While ArgumentSlot > 0
        If IntegralFlowPrivateEffects(Calls, Calls.Nodes(ArgumentSlot).LeftSlot, WorkLeft, FailureText, HasCalls) = 0 Then Return (Len(FailureText) = 0)
        ArgumentSlot = Calls.Nodes(ArgumentSlot).RightSlot
    Loop
    If HasCalls Then
        ' Do not mutate the immutable incoming solution. A nested argument
        ' call can alter accessible storage before the protection is loaded;
        ' its ordering relative to other arguments is deliberately unknown.
        Dim As SemanticKnownBits ArgumentValues(0 To Flow.VariableCount)
        For VariableSlot As LongInt = 1 To Flow.VariableCount
            If SemanticValueSpendWork(WorkLeft, "integral flow argument state budget exceeded", FailureText) = 0 Then Return 0
            ArgumentValues(VariableSlot) = Flow.Incoming(BlockSlot * (Flow.VariableCount + 1) + VariableSlot)
        Next VariableSlot
        If IntegralFlowForgetAccessible(Flow, ArgumentValues(), WorkLeft, FailureText) = 0 Then Return 0
        Return IntegralFlowValue(Calls, Flow, ArgumentValues(), 0, ArgumentValueSlot, Result, WorkLeft, FailureText)
    End If
    Return IntegralFlowValue(Calls, Flow, Flow.Incoming(), BlockSlot * (Flow.VariableCount + 1), _
        ArgumentValueSlot, Result, WorkLeft, FailureText)
End Function

#EndIf
' end of fb_linter_integral_value_flow.bi
