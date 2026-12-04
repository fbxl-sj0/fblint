' Project: fb-linter transfer amount analysis
' File: fb_linter_io_amount_flow.bi
' Purpose: Prove whether a newly written local transfer count can be read.
' Responsibilities: Compiler binding accesses, native CFG paths and overwrite kills.
' This file intentionally does NOT infer aliases or external call effects.
#Ifndef FB_LINTER_IO_AMOUNT_FLOW_BI
#Define FB_LINTER_IO_AMOUNT_FLOW_BI

Const IO_AMOUNT_WORK_LIMIT As LongInt = 64000000
Const IO_AMOUNT_MEMORY_LIMIT As LongInt = 268435456
Const IO_AMOUNT_FINDING_LIMIT As LongInt = 100000
Const IO_AMOUNT_READ As UByte = 1
Const IO_AMOUNT_WRITE As UByte = 2
Const IO_AMOUNT_ESCAPE As UByte = 4
Const IO_AMOUNT_OPAQUE_STORAGE_ATTRIBUTES As LongInt = FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or _
    FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT

Type IoAmountAccess
    SymbolId As Long
    StatementRow As Long
    LocationRow As Long
    NextAccess As Long
    NextLocation As Long
    Flags As UByte
    Generated As UByte
End Type

Type IoAmountAccessIndex
    Heads(Any) As Long
    Unsafe(Any) As UByte
    Accesses(Any) As IoAmountAccess
    RootPhases(Any) As Long
    RootSlots(Any) As Long
    LocationHeads(Any) As Long
    StatementFlags(Any) As UByte
    Touched(Any) As Long
    TouchedCount As Long
    CurrentSymbol As Long
    OpaqueProcedures(Any) As UByte
    CheckedRoots(Any) As UByte
    AssignmentWrites(Any) As Long
    GetWrites(Any) As Long
End Type

Private Function IoAmountLocationHash(ByVal SymbolId As LongInt, ByVal LocationRow As LongInt) As Long
    Dim As ULongInt KeyValue = CULngInt(SymbolId) * 65599ULL
    KeyValue Xor= CULngInt(Schema27Number(LocationRow, 10))
    KeyValue Xor= CULngInt(Schema27Number(LocationRow, 4)) * 33ULL
    Return CLng(KeyValue Mod 65521ULL)
End Function

Private Function IoAmountIndexAccesses(ByRef Context As IoAmountAccessIndex, ByRef Flow As SemanticFlowIndex, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim Context.Heads(0 To UBound(ContractSymbols)), Context.Unsafe(0 To UBound(ContractSymbols))
    ReDim Context.Accesses(0 To Schema27Count("B"))
    ReDim Context.LocationHeads(0 To 65520)
    ReDim Context.StatementFlags(0 To Schema27RowCount), Context.Touched(0 To Schema27Count("B"))
    ReDim Context.RootPhases(0 To UBound(ContractNodes)), Context.RootSlots(0 To UBound(ContractNodes))
    ReDim Context.OpaqueProcedures(0 To UBound(ContractSymbols))
    ReDim Context.CheckedRoots(0 To UBound(ContractNodes))
    ReDim Context.AssignmentWrites(0 To UBound(ContractNodes)), Context.GetWrites(0 To UBound(ContractNodes))
    For Slot As LongInt = 1 To Flow.NodeCount
        If SemanticFlowChargeWork(WorkLeft) = 0 Then Return 0
        Dim As LongInt RootId = Flow.Nodes(Slot).RootIdentity
        If RootId < 1 OrElse RootId > UBound(Context.RootPhases) Then FailureText = "transfer amount CFG root is invalid": Return 0
        If Context.RootPhases(RootId) Then FailureText = "transfer amount CFG root is repeated": Return 0
        Context.RootPhases(RootId) = CLng(Schema27Number(Flow.Nodes(Slot).PhaseRow, 1))
        Context.RootSlots(RootId) = CLng(Flow.Nodes(Slot).Ordinal + 1)
        Dim As LongInt PhaseRow = Flow.Nodes(Slot).PhaseRow
        Dim As LongInt ProcedureId = EnumCanonicalSymbolId(Schema27Number(PhaseRow, 2))
        If Schema27Number(PhaseRow, 4) <> 1 OrElse Flow.OpaqueProcedures(Schema27Find("T", Schema27Value(PhaseRow, 2))) Then
            Context.OpaqueProcedures(ProcedureId) = 1
        End If
    Next Slot
    ' Stable lexer identities cover legacy error control even when a later
    ' OPTION NOKEYWORD removes its name from the mutable keyword table.
    Dim As LongInt StatementRow = Schema27First("ST")
    Do While StatementRow > 0
        If SemanticFlowChargeWork(WorkLeft) = 0 Then Return 0
        Select Case Schema27Number(StatementRow, 9)
        Case 344, 396, 500, 504 ' ASM, GOSUB, ON, RESUME in core/fbint.bi.
            Context.OpaqueProcedures(EnumCanonicalSymbolId(Schema27Number(StatementRow, 4))) = 1
        End Select
        StatementRow = Schema27Rows(StatementRow).NextTag
    Loop
    Dim As LongInt RowIndex = Schema27First("B"), BindingId
    Do While RowIndex > 0
        If SemanticFlowChargeWork(WorkLeft) = 0 Then Return 0
        BindingId += 1
        Dim As LongInt SymbolId = EnumCanonicalSymbolId(Schema27Number(RowIndex, 1))
        If SymbolId > 0 AndAlso Schema27Value(RowIndex, 2) = "reference" Then
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find( _
                "OWN", "binding", LTrim(Str(BindingId))), 3))
            Dim As String RoleText = Schema27Value(Schema27Find("ACC", LTrim(Str(BindingId))), 2)
            Dim As UByte Flags
            Select Case RoleText
            Case "read": Flags = IO_AMOUNT_READ
            Case "write": Flags = IO_AMOUNT_WRITE
            Case "read-write": Flags = IO_AMOUNT_READ Or IO_AMOUNT_WRITE
            Case "address", "byref": Flags = IO_AMOUNT_ESCAPE
            Case Else: Context.Unsafe(SymbolId) = 1
            End Select
            If StatementRow = 0 Then Context.Unsafe(SymbolId) = 1
            If Flags And IO_AMOUNT_ESCAPE Then Context.Unsafe(SymbolId) = 1
            Dim As LongInt LocationRow = Schema27Find("LOC", "binding", LTrim(Str(BindingId)), "range")
            If Schema27Value(LocationRow, 11) <> "mapped" Then Context.Unsafe(SymbolId) = 1
            Context.Accesses(BindingId).StatementRow = CLng(StatementRow)
            Context.Accesses(BindingId).SymbolId = CLng(SymbolId)
            Context.Accesses(BindingId).LocationRow = CLng(LocationRow)
            Context.Accesses(BindingId).Flags = Flags
            Context.Accesses(BindingId).NextAccess = Context.Heads(SymbolId)
            Context.Heads(SymbolId) = CLng(BindingId)
            If LocationRow > 0 Then
                Dim As Long HashSlot = IoAmountLocationHash(SymbolId, LocationRow)
                Context.Accesses(BindingId).NextLocation = Context.LocationHeads(HashSlot)
                Context.LocationHeads(HashSlot) = CLng(BindingId)
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("MR")
    Do While RowIndex > 0
        If SemanticFlowChargeWork(WorkLeft) = 0 Then Return 0
        If Schema27Value(RowIndex, 1) = "binding" Then
            Dim As LongInt BindingSlot = Schema27Number(RowIndex, 2)
            If BindingSlot < 1 OrElse BindingSlot > UBound(Context.Accesses) Then FailureText = "transfer amount macro binding is invalid": Return 0
            Context.Accesses(BindingSlot).Generated = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' Original physical variable observations independently close reference
    ' bindings. Removing a read binding must not turn a used count into an
    ' apparently unused value. Synthesized, unlocated observations are not
    ' additional source references; generated accesses remain unknown.
    RowIndex = Schema27First("E")
    Do While RowIndex > 0
        If SemanticFlowChargeWork(WorkLeft) = 0 Then Return 0
        Dim As LongInt SymbolId = EnumCanonicalSymbolId(Schema27Number(RowIndex, 13))
        If Schema27Number(RowIndex, 8) = 17 AndAlso SymbolId > 0 AndAlso _
           ContractSymbols(SymbolId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso _
           ContractSymbols(SymbolId).StorageText = "local" AndAlso _
           (ContractSymbols(SymbolId).Attributes And IO_AMOUNT_OPAQUE_STORAGE_ATTRIBUTES) = 0 AndAlso Context.Unsafe(SymbolId) = 0 Then
            Dim As LongInt LocationRow = Schema27Find("LOC", "expression", Schema27Value(RowIndex, 1), "range")
            Dim As LongInt MacroRow = Schema27Find("MR", "expression", Schema27Value(RowIndex, 1), "start")
            If MacroRow Then Context.Unsafe(SymbolId) = 1
            Dim As Integer OriginalReference = (Schema27Number(RowIndex, 2) = 1 OrElse _
                Schema27Find("K", "expression", Schema27Value(RowIndex, 1), "bound-value-symbol") > 0)
            Dim As LongInt PredecessorRow = Schema27Alias(Schema27Key("expression-predecessor", Schema27Value(RowIndex, 1)))
            Dim As LongInt PreviousExpression = Schema27Find("E", Schema27Value(PredecessorRow, 4))
            ' Selected numeric operands are additional typed snapshots at the
            ' operator's location. Their earlier variable occurrence owns the
            ' binding; the operator anchor is not a second written reference.
            Dim As Integer DerivedReference = (PreviousExpression > 0 AndAlso _
                Schema27Number(PreviousExpression, 8) = 17 AndAlso _
                EnumCanonicalSymbolId(Schema27Number(PreviousExpression, 13)) = SymbolId)
            If OriginalReference AndAlso MacroRow = 0 AndAlso Schema27Value(LocationRow, 11) = "mapped" AndAlso _
               DerivedReference = 0 AndAlso Schema27Find("EX", Schema27Value(RowIndex, 1)) = 0 Then
                Dim As LongInt BindingSlot = Context.LocationHeads(IoAmountLocationHash(SymbolId, LocationRow))
                Dim As Integer Found
                Do While BindingSlot > 0
                    If SemanticFlowChargeWork(WorkLeft) = 0 Then Return 0
                    Dim As LongInt OtherRow = Context.Accesses(BindingSlot).LocationRow
                    If Context.Accesses(BindingSlot).SymbolId = SymbolId AndAlso _
                       Schema27Value(OtherRow, 4) = Schema27Value(LocationRow, 4) AndAlso _
                       Schema27Number(OtherRow, 9) >= Schema27Number(LocationRow, 9) AndAlso _
                       Schema27Value(OtherRow, 10) = Schema27Value(LocationRow, 10) AndAlso _
                       Context.Accesses(BindingSlot).StatementRow = Schema27Find("ST", Schema27Value(Schema27Find( _
                           "OWN", "expression", Schema27Value(RowIndex, 1)), 3)) Then Found = -1: Exit Do
                    BindingSlot = Context.Accesses(BindingSlot).NextLocation
                Loop
                If Found = 0 Then FailureText = "transfer amount source binding coverage is incomplete": Return 0
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Private Function IoAmountPrepareSymbol(ByRef Context As IoAmountAccessIndex, ByVal SymbolId As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    If Context.CurrentSymbol = SymbolId Then Return -1
    For Slot As LongInt = 0 To Context.TouchedCount - 1
        If SemanticFlowChargeWork(WorkLeft) = 0 Then Return 0
        Context.StatementFlags(Context.Touched(Slot)) = 0
    Next Slot
    Context.TouchedCount = 0
    Dim As LongInt AccessId = Context.Heads(SymbolId)
    Do While AccessId > 0
        If SemanticFlowChargeWork(WorkLeft) = 0 Then Return 0
        Dim As LongInt StatementRow = Context.Accesses(AccessId).StatementRow
        If Context.StatementFlags(StatementRow) = 0 Then
            Context.Touched(Context.TouchedCount) = CLng(StatementRow): Context.TouchedCount += 1
        End If
        Context.StatementFlags(StatementRow) Or= Context.Accesses(AccessId).Flags
        AccessId = Context.Accesses(AccessId).NextAccess
    Loop
    Context.CurrentSymbol = CLng(SymbolId)
    Return -1
End Function

Private Function IoAmountLocal(ByRef Fact As SemanticExpressionFact) As LongInt
    Dim As LongInt SymbolId = EnumCanonicalSymbolId(Fact.SymbolId)
    If Fact.ClassId <> 17 OrElse Fact.PointerDepth <> 0 OrElse SymbolId < 1 Then Return 0
    With ContractSymbols(SymbolId)
        ' References can be observed through aliases. Function-result and
        ' temporary storage also have implicit consumers outside source B
        ' references, including the ABI return register and generated arguments.
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse .StorageText <> "local" OrElse _
           .ArrayRank <> 0 OrElse .ArrayIsRuntime OrElse _
           (.Attributes And IO_AMOUNT_OPAQUE_STORAGE_ATTRIBUTES) Then Return 0
    End With
    Return SymbolId
End Function

' Return1 for a possible read,0 for no read before overwrite/exit,-1 for unknown.
' Reachability is a may proof: one path that consumes the value keeps it quiet.
' No path is invented across source roots, procedures, unknown transfers or
' escaping storage. Loop backedges use the same visited set as forward edges.
Private Function IoAmountValueUsed(ByRef Context As IoAmountAccessIndex, ByRef Graph As SemanticFlowGraph, _
    ByVal StartSlot As LongInt, ByVal SymbolId As LongInt, ByVal StatementRow As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String, ByVal BeforeRootAssignment As Integer = 0) As Integer
    If SemanticFlowGraphLive(Graph) = 0 OrElse Context.Unsafe(SymbolId) OrElse _
       Context.OpaqueProcedures(EnumCanonicalSymbolId(Graph.ProcedureIdentity)) Then Return -1
    If StartSlot < 1 OrElse StartSlot > Graph.NodeCount OrElse Graph.Nodes(StartSlot).Reachable = 0 Then Return -1
    If IoAmountPrepareSymbol(Context, SymbolId, WorkLeft) = 0 Then Return -1
    ' A compound expression can consume the just-written value in the same
    ' native root. Binding roles do not order its subexpressions completely.
    If Context.StatementFlags(StatementRow) And IO_AMOUNT_READ Then Return -1
    If Graph.Nodes(StartSlot).HasUnknown AndAlso Context.CheckedRoots(Graph.Nodes(StartSlot).RootIdentity) = 0 Then Return -1
    If BeforeRootAssignment AndAlso Context.AssignmentWrites(Graph.Nodes(StartSlot).RootIdentity) = SymbolId Then Return 0
    Dim As UByte Seen()
    Dim As Long Queue()
    ReDim Seen(0 To Graph.NodeCount), Queue(0 To Graph.NodeCount)
    Dim As LongInt Head, Tail, EdgeId = Graph.Nodes(StartSlot).FirstSuccessor
    Do While EdgeId > 0
        If SemanticFlowChargeWork(WorkLeft) = 0 Then Return -1
        Dim As LongInt Target = Graph.Edges(EdgeId).TargetSlot
        If Target > 0 AndAlso Seen(Target) = 0 Then Seen(Target) = 1: Queue(Tail) = CLng(Target): Tail += 1
        EdgeId = Graph.Edges(EdgeId).NextSuccessor
    Loop
    Do While Head < Tail
        If SemanticFlowChargeWork(WorkLeft) = 0 Then Return -1
        Dim As LongInt Slot = Queue(Head): Head += 1
        Dim As LongInt RootId = Graph.Nodes(Slot).RootIdentity
        If Graph.Nodes(Slot).HasUnknown AndAlso Context.CheckedRoots(RootId) = 0 Then Return -1
        Dim As LongInt OwnerRow = Schema27Find("ST", LTrim(Str(Graph.Nodes(Slot).StatementIdentity)))
        Dim As UByte Flags = Context.StatementFlags(OwnerRow)
        ' The GET/assignment has already written its result. Other native
        ' roots owned by that same source statement (such as IF SCOPEBEGIN)
        ' must not replay that write. A loop back to the operation itself is
        ' a new write and still kills this occurrence's value.
        If OwnerRow = StatementRow AndAlso Slot <> StartSlot Then Flags = 0
        If Flags And (IO_AMOUNT_READ Or IO_AMOUNT_ESCAPE) Then Return 1
        If (Flags And IO_AMOUNT_WRITE) AndAlso _
           (Context.AssignmentWrites(RootId) = SymbolId OrElse Context.GetWrites(RootId) = SymbolId) Then Continue Do
        EdgeId = Graph.Nodes(Slot).FirstSuccessor
        Do While EdgeId > 0
            If SemanticFlowChargeWork(WorkLeft) = 0 Then Return -1
            Dim As LongInt Target = Graph.Edges(EdgeId).TargetSlot
            If Target > 0 AndAlso Seen(Target) = 0 Then Seen(Target) = 1: Queue(Tail) = CLng(Target): Tail += 1
            EdgeId = Graph.Edges(EdgeId).NextSuccessor
        Loop
    Loop
    If WorkLeft < 0 Then FailureText = "transfer amount path budget exceeded": Return -1
    Return 0
End Function

#EndIf
' end of fb_linter_io_amount_flow.bi
