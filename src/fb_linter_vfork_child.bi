' Project: fb-linter vfork child safety
' File: fb_linter_vfork_child.bi
' Purpose: Detect prohibited operations reached in a proved vfork child path.
' Responsibilities: Resolve exact C calls and propagate bounded child state.
' This file intentionally does NOT treat a vfork occurrence as a child proof.
'
' A successful vfork returns zero in the child while the parent receives a
' positive process identifier. Until exec or _exit, the child shares the
' parent's address space and stack. Only the result variable may be modified,
' and ordinary calls or a procedure return are prohibited.
#Ifndef FB_LINTER_VFORK_CHILD_BI
#Define FB_LINTER_VFORK_CHILD_BI
#Include Once "fb_linter_semantic_native_calls.bi"
#Include Once "fb_linter_semantic_flow_graph.bi"
#Include Once "fb_linter_semantic_if_conditions.bi"

Const VFORK_CHILD_RULE_ID As String = "FBL-SEC-031"
Const VFORK_CHILD_WORK_LIMIT As LongInt = 64 * 1000000
Const VFORK_CHILD_STATE_LIMIT As LongInt = 524288
Const VFORK_CHILD_MACRO_DEPTH_LIMIT As Integer = 64

Const VFORK_CALL_OTHER As UByte = 1
Const VFORK_CALL_START As UByte = 2
Const VFORK_CALL_EXIT As UByte = 3
Const VFORK_CALL_EXEC As UByte = 4

Const VFORK_FINDING_CALL As UByte = 1
Const VFORK_FINDING_WRITE As UByte = 2
Const VFORK_FINDING_RETURN As UByte = 3

Type VforkChildFinding
    Path As String
    LineNumber As LongInt
    ColumnNumber As LongInt
    Kind As UByte
    NameText As String
End Type

' -------------------------------------------------------------------------
' Exact selected calls and physical sites
' -------------------------------------------------------------------------

Private Function VforkChildArity(ByRef Calls As SemanticCallIndex, _
    ByVal Slot As LongInt, ByVal Expected As Integer, _
    ByRef WorkLeft As LongInt) As Integer
    If Slot < 1 OrElse Slot > Calls.NodeCount OrElse Expected < 0 Then Return 0
    Dim As String ProcedureText = Schema27Value(Calls.Nodes(Slot).RowIndex, 9)
    If ProcedureText = "0" OrElse _
       Schema27Find("G", ProcedureText, "-1") <> 0 Then Return 0
    Dim As LongInt Seen
    For Ordinal As Integer = 0 To Expected - 1
        WorkLeft -= 1
        If WorkLeft < 0 OrElse _
           Schema27Find("G", ProcedureText, LTrim(Str(Ordinal))) = 0 Then _
            Return 0
        Seen += 1
    Next Ordinal
    Dim As LongInt RowIndex = Schema27First("G")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 1) = ProcedureText Then
            If Schema27Number(RowIndex, 3) < 0 OrElse _
               Schema27Number(RowIndex, 3) >= Expected OrElse _
               Schema27Value(RowIndex, 4) = "vararg" Then Return 0
            Seen -= 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return (Seen = 0)
End Function

Private Function VforkChildVariadic(ByRef Calls As SemanticCallIndex, _
    ByVal Slot As LongInt, ByVal Required As Integer, _
    ByRef WorkLeft As LongInt) As Integer
    If Slot < 1 OrElse Slot > Calls.NodeCount OrElse Required < 1 Then Return 0
    Dim As String ProcedureText = Schema27Value(Calls.Nodes(Slot).RowIndex, 9)
    If ProcedureText = "0" Then Return 0
    For Ordinal As Integer = 0 To Required - 1
        WorkLeft -= 1
        Dim As LongInt FormalRow = Schema27Find("G", ProcedureText, _
            LTrim(Str(Ordinal)))
        If WorkLeft < 0 OrElse FormalRow = 0 OrElse _
           Schema27Value(FormalRow, 4) = "vararg" Then _
            Return 0
    Next Ordinal
    Dim As LongInt VarargRow = Schema27Find("G", ProcedureText, _
        LTrim(Str(Required)))
    If VarargRow = 0 OrElse Schema27Value(VarargRow, 4) <> "vararg" Then Return 0
    Dim As LongInt Seen = Required + 1
    Dim As LongInt RowIndex = Schema27First("G")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 1) = ProcedureText Then
            If Schema27Number(RowIndex, 3) < 0 OrElse _
               Schema27Number(RowIndex, 3) > Required Then Return 0
            Seen -= 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return (Seen = 0)
End Function

Private Function VforkChildResultSymbol(ByRef Calls As SemanticCallIndex, _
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
           (.DataTypeId And &H1E0) <> 0 OrElse _
           (.Attributes And Rejected) <> 0 OrElse _
           (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) = 0 Then Return 0
    End With
    Return SymbolId
End Function

Private Function VforkChildCallLocation(ByRef Calls As SemanticCallIndex, _
    ByVal Slot As LongInt, ByVal BindingId As LongInt, _
    ByVal MacroId As LongInt, _
    ByRef LocationRow As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    LocationRow = 0
    If Calls.Nodes(Slot).ExpressionId = 0 Then
        Dim As String NodeText = Schema27Value(Calls.Nodes(Slot).RowIndex, 1)
        Dim As String BindingText = LTrim(Str(BindingId))
        Dim As String StatementText = Schema27Value( _
            Schema27Find("OWN", "node", NodeText), 3)
        If BindingId < 1 AndAlso MacroId > 0 Then
            ' A macro-expanded statement has no ordinary source binding. The
            ' compiler instead relates its statement and selected symbol to
            ' one expansion. Report the first mapped physical invocation in
            ' that bounded expansion ancestry.
            Dim As String MacroText = LTrim(Str(MacroId))
            For Depth As Integer = 0 To VFORK_CHILD_MACRO_DEPTH_LIMIT - 1
                WorkLeft -= 1
                If WorkLeft < 0 Then Return 0
                Dim As LongInt MacroRow = Schema27Find("MI", MacroText)
                If MacroRow = 0 OrElse Schema27Value(MacroRow, 7) <> "normal" Then _
                    Exit For
                LocationRow = Schema27Find("LOC", "macro-attempt", _
                    MacroText, "invocation")
                If LocationRow > 0 AndAlso _
                   Schema27Value(LocationRow, 11) = "mapped" Then Return -1
                MacroText = Schema27Value(MacroRow, 2)
                If MacroText = "0" Then Exit For
            Next Depth
            FailureText = "vfork child macro call has no physical invocation"
            Return 0
        End If
        If BindingId < 1 OrElse Len(StatementText) = 0 OrElse _
           Schema27Value(Schema27Find("OWN", "binding", BindingText), 3) <> _
               StatementText Then
            FailureText = "vfork child statement call binding is unavailable"
            Return 0
        End If
        Dim As LongInt StatementLocation = Schema27Find("LOC", "statement", _
            StatementText, "range")
        Dim As LongInt BindingLocation = Schema27Find("LOC", "binding", _
            BindingText, "range")
        If Schema27Value(StatementLocation, 11) <> "mapped" OrElse _
           Schema27Value(BindingLocation, 11) <> "mapped" OrElse _
           Schema27Value(BindingLocation, 4) <> _
               Schema27Value(StatementLocation, 4) OrElse _
           Schema27Number(BindingLocation, 9) < _
               Schema27Number(StatementLocation, 9) OrElse _
           Schema27Number(BindingLocation, 10) > _
               Schema27Number(StatementLocation, 10) Then
            FailureText = "vfork child statement call location is unavailable"
            Return 0
        End If
        LocationRow = BindingLocation
        Return -1
    End If
    If SemanticCallMappedTargetLocation(Calls, Slot, LocationRow, WorkLeft, _
       FailureText) = 0 Then Return 0
    If LocationRow = 0 AndAlso Calls.Nodes(Slot).ExpressionId > 0 Then
        Dim As SemanticExpressionFact Fact
        Dim As SemanticExpressionOrigin Origin
        If SemanticExpressionRead(Calls.Nodes(Slot).ExpressionId, Fact) = 0 OrElse _
           SemanticExpressionGetOrigin(Fact, Origin, WorkLeft) = 0 Then
            FailureText = "vfork child call origin is unavailable": Return 0
        End If
        LocationRow = Origin.LocationRow
    End If
    If LocationRow = 0 OrElse Schema27Value(LocationRow, 11) <> "mapped" Then
        FailureText = "vfork child call has no mapped source location": Return 0
    End If
    Return -1
End Function

Private Function VforkChildMacroReference(ByVal NodeId As LongInt, _
    ByVal SymbolId As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As LongInt
    Dim As String NodeText = LTrim(Str(NodeId))
    Dim As String StatementText = Schema27Value( _
        Schema27Find("OWN", "node", NodeText), 3)
    If Len(StatementText) = 0 Then Return 0
    Dim As LongInt StartRow = Schema27Find("MR", "statement", _
        StatementText, "start")
    If StartRow = 0 Then Return 0
    Dim As LongInt EndRow = Schema27Find("MR", "statement", _
        StatementText, "end")
    Dim As LongInt MacroId = Schema27Number(StartRow, 3)
    If EndRow = 0 OrElse MacroId < 1 OrElse _
       Schema27Number(EndRow, 3) <> MacroId OrElse _
       Schema27Find("MI", LTrim(Str(MacroId))) = 0 Then
        FailureText = "vfork child macro statement relation is incomplete"
        Return -1
    End If
    Dim As String SymbolText = LTrim(Str(SymbolId))
    Dim As String MacroText = LTrim(Str(MacroId))
    Dim As LongInt ReferenceCount, RowIndex = Schema27First("MR")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return -1
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso _
           Schema27Value(RowIndex, 2) = SymbolText AndAlso _
           Schema27Value(RowIndex, 3) = MacroText AndAlso _
           Left(Schema27Value(RowIndex, 4), Len("reference-")) = _
               "reference-" Then ReferenceCount += 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If ReferenceCount = 0 Then
        FailureText = "vfork child macro call relation is unavailable"
        Return -1
    End If
    Return MacroId
End Function

Private Function VforkChildAppendLocation(ByVal LocationRow As LongInt, _
    ByVal Kind As UByte, ByRef NameText As String, _
    Pending() As VforkChildFinding, ByRef PendingCount As LongInt, _
    ByRef FailureText As String) As Integer
    If LocationRow < 1 OrElse PendingCount > UBound(Pending) Then Return 0
    Dim As LongInt SourceRow = Schema27Find("SRC", _
        Schema27Value(LocationRow, 4))
    Dim As LongInt FileRow = Schema27Find("FILE", _
        Schema27Value(SourceRow, 3))
    If FileRow = 0 OrElse Schema27Number(LocationRow, 5) < 1 OrElse _
       Schema27Number(LocationRow, 6) < 0 Then
        FailureText = "vfork child finding location is incomplete": Return 0
    End If
    With Pending(PendingCount)
        .Path = Schema27Value(FileRow, 2)
        .LineNumber = Schema27Number(LocationRow, 5)
        .ColumnNumber = Schema27Number(LocationRow, 6) + 1
        .Kind = Kind: .NameText = NameText
    End With
    PendingCount += 1
    Return -1
End Function

Private Function VforkChildCallKind(ByRef Calls As SemanticCallIndex, _
    ByVal Slot As LongInt, ByRef AliasText As String, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As UByte
    AliasText = SemanticCallExternalAlias(Calls, Slot, WorkLeft, FailureText, -1)
    If WorkLeft < 0 OrElse Len(FailureText) Then Return 0
    Select Case AliasText
    Case "vfork"
        If VforkChildArity(Calls, Slot, 0, WorkLeft) Then Return VFORK_CALL_START
    Case "_Exit", "_exit"
        If VforkChildArity(Calls, Slot, 1, WorkLeft) Then Return VFORK_CALL_EXIT
    Case "execv", "execvp"
        If VforkChildArity(Calls, Slot, 2, WorkLeft) Then Return VFORK_CALL_EXEC
    Case "execve", "execvpe"
        If VforkChildArity(Calls, Slot, 3, WorkLeft) Then Return VFORK_CALL_EXEC
    Case "execl", "execlp", "execle"
        If VforkChildVariadic(Calls, Slot, 2, WorkLeft) Then Return VFORK_CALL_EXEC
    End Select
    Return VFORK_CALL_OTHER
End Function

Private Function VforkChildIndexCalls(ByRef Calls As SemanticCallIndex, _
    RootFirst() As LongInt, RootCallCounts() As LongInt, _
    CallNext() As LongInt, CallKinds() As UByte, _
    CallLocations() As LongInt, CallNames() As String, _
    RootOrigins() As LongInt, OriginSymbols() As LongInt, _
    OriginExpressions() As LongInt, ByRef OriginCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim RootFirst(0 To UBound(ContractNodes))
    ReDim RootCallCounts(0 To UBound(ContractNodes))
    ReDim CallNext(0 To Calls.NodeCount)
    ReDim CallKinds(0 To Calls.NodeCount)
    ReDim CallLocations(0 To Calls.NodeCount)
    ReDim CallNames(0 To Calls.NodeCount)
    ReDim RootOrigins(0 To UBound(ContractNodes))
    ReDim OriginSymbols(0 To Calls.NodeCount)
    ReDim OriginExpressions(0 To Calls.NodeCount)
    Dim As LongInt NodeBindings()
    ReDim NodeBindings(0 To UBound(ContractNodes))
    Dim As LongInt LinkRow = Schema27First("H")
    Do While LinkRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema27Value(LinkRow, 1) = "node" AndAlso _
           Schema27Value(LinkRow, 3) = "binding" AndAlso _
           Schema27Value(LinkRow, 5) = "source-binding" Then
            Dim As LongInt LinkedNode = Schema27Number(LinkRow, 2)
            Dim As LongInt BindingId = Schema27Number(LinkRow, 4)
            If LinkedNode < 1 OrElse LinkedNode > UBound(NodeBindings) OrElse _
               BindingId < 1 OrElse BindingId > Schema27Count("B") Then
                FailureText = "vfork child source binding is out of range"
                Return 0
            End If
            If NodeBindings(LinkedNode) <> 0 AndAlso _
               NodeBindings(LinkedNode) <> BindingId Then
                FailureText = "vfork child source binding is ambiguous"
                Return 0
            End If
            NodeBindings(LinkedNode) = BindingId
        End If
        LinkRow = Schema27Rows(LinkRow).NextTag
    Loop
    For Slot As LongInt = 1 To Calls.NodeCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Calls.Nodes(Slot).SourceAmbiguous Then Continue For
        Dim As LongInt NodeId = Schema27Number(Calls.Nodes(Slot).RowIndex, 1)
        If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then
            FailureText = "vfork child call identity is out of range": Return 0
        End If
        If Schema27Number(Calls.Nodes(Slot).RowIndex, 4) <> _
           FBLINT_SEMANTIC_NODE_CLASS_CALL OrElse _
           Len(Schema27Property(LTrim(Str(NodeId)), "call-kind")) = 0 Then _
            Continue For
        If Calls.Nodes(Slot).ExpressionId > 0 Then
            Dim As SemanticExpressionFact Fact
            If SemanticExpressionRead(Calls.Nodes(Slot).ExpressionId, Fact) = 0 OrElse _
               Fact.ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL OrElse _
               Fact.SymbolId <> _
                   Schema27Number(Calls.Nodes(Slot).RowIndex, 9) Then _
                Continue For
        ElseIf NodeBindings(NodeId) = 0 Then
            Dim As LongInt CalleeSlot = Calls.Nodes(Slot).LeftSlot
            If CalleeSlot >= 1 AndAlso CalleeSlot <= Calls.NodeCount Then
                Dim As LongInt CalleeNode = Schema27Number( _
                    Calls.Nodes(CalleeSlot).RowIndex, 1)
                If CalleeNode >= 1 AndAlso _
                   CalleeNode <= UBound(NodeBindings) AndAlso _
                   NodeBindings(CalleeNode) > 0 AndAlso _
                   Schema27Value(Schema27Find("OWN", "node", _
                       LTrim(Str(CalleeNode))), 3) = _
                   Schema27Value(Schema27Find("OWN", "node", _
                       LTrim(Str(NodeId))), 3) Then _
                    NodeBindings(NodeId) = NodeBindings(CalleeNode)
            End If
        End If
        Dim As LongInt MacroId
        If Calls.Nodes(Slot).ExpressionId = 0 AndAlso _
           NodeBindings(NodeId) = 0 Then
            MacroId = VforkChildMacroReference(NodeId, _
                Schema27Number(Calls.Nodes(Slot).RowIndex, 9), _
                WorkLeft, FailureText)
            If MacroId < 0 OrElse WorkLeft < 0 Then Return 0
            If MacroId = 0 Then Continue For
        End If
        Dim As LongInt RootId = ContractNodes(NodeId).RootId
        If RootId < 1 OrElse RootId > UBound(RootFirst) Then
            FailureText = "vfork child call root is unavailable": Return 0
        End If
        Dim As String AliasText
        Dim As UByte Kind = VforkChildCallKind(Calls, Slot, AliasText, _
            WorkLeft, FailureText)
        If Kind = 0 Then Return 0
        If VforkChildCallLocation(Calls, Slot, NodeBindings(NodeId), MacroId, _
           CallLocations(Slot), _
           WorkLeft, FailureText) = 0 Then Return 0
        If Len(AliasText) Then
            CallNames(Slot) = AliasText
        Else
            Dim As String NameSymbol = _
                Schema27Value(Calls.Nodes(Slot).RowIndex, 9)
            If Calls.Nodes(Slot).LeftSlot > 0 Then _
                NameSymbol = Schema27Value( _
                    Calls.Nodes(Calls.Nodes(Slot).LeftSlot).RowIndex, 9)
            CallNames(Slot) = Schema27Value(Schema27Find("T", NameSymbol), 2)
            If Len(CallNames(Slot)) = 0 Then CallNames(Slot) = "indirect call"
        End If
        CallKinds(Slot) = Kind
        CallNext(Slot) = RootFirst(RootId): RootFirst(RootId) = Slot
        RootCallCounts(RootId) += 1
        If Kind = VFORK_CALL_START Then
            OriginCount += 1
            OriginSymbols(OriginCount) = VforkChildResultSymbol(Calls, Slot)
            OriginExpressions(OriginCount) = Calls.Nodes(Slot).ExpressionId
            If RootOrigins(RootId) = 0 Then
                RootOrigins(RootId) = OriginCount
            Else
                RootOrigins(RootId) = -1
            End If
        End If
    Next Slot
    Return -1
End Function

' -------------------------------------------------------------------------
' Source assignments, returns and result conditions
' -------------------------------------------------------------------------

Private Function VforkChildIndexWrites(RootWrites() As LongInt, _
    RootWriteCounts() As LongInt, RootWriteLocations() As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim RootWrites(0 To UBound(ContractNodes))
    ReDim RootWriteCounts(0 To UBound(ContractNodes))
    ReDim RootWriteLocations(0 To UBound(ContractNodes))
    Dim As LongInt MaxExpressionId, RowIndex = Schema27First("E")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema27Number(RowIndex, 1) > MaxExpressionId Then _
            MaxExpressionId = Schema27Number(RowIndex, 1)
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As LongInt ExpressionNodes()
    ReDim ExpressionNodes(0 To MaxExpressionId)
    Dim As LongInt StatementAssignmentRoots()
    ReDim StatementAssignmentRoots(0 To Schema27RowCount)
    Dim As LongInt StatementRoots()
    ReDim StatementRoots(0 To Schema27RowCount)
    RowIndex = Schema27First("N")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt NodeId = Schema27Number(RowIndex, 1)
        Dim As LongInt StatementId = Schema27Number( _
            Schema27Find("OWN", "node", LTrim(Str(NodeId))), 3)
        If Schema27Value(RowIndex, 3) = "root" AndAlso StatementId > 0 Then
            If StatementId > UBound(StatementRoots) Then
                FailureText = "vfork child statement root owner is out of range"
                Return 0
            End If
            If StatementRoots(StatementId) <> 0 AndAlso _
               StatementRoots(StatementId) <> NodeId Then
                StatementRoots(StatementId) = -1
            Else
                StatementRoots(StatementId) = NodeId
            End If
        End If
        If Schema27Property(LTrim(Str(NodeId)), "kind") = "assignment" Then
            If StatementId < 1 OrElse StatementId > Schema27RowCount OrElse _
               NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then
                FailureText = "vfork child assignment owner is out of range"
                Return 0
            End If
            Dim As LongInt RootId = ContractNodes(NodeId).RootId
            If RootId < 1 OrElse RootId > UBound(RootWrites) Then
                FailureText = "vfork child assignment root is out of range"
                Return 0
            End If
            If StatementAssignmentRoots(StatementId) <> 0 AndAlso _
               StatementAssignmentRoots(StatementId) <> RootId Then
                StatementAssignmentRoots(StatementId) = -1
            Else
                StatementAssignmentRoots(StatementId) = RootId
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 1) = "node" AndAlso _
           Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt ExpressionId = Schema27Number(RowIndex, 4)
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            If ExpressionId > 0 AndAlso ExpressionId <= MaxExpressionId AndAlso _
               NodeId > 0 AndAlso NodeId <= UBound(ContractNodes) Then _
                ExpressionNodes(ExpressionId) = NodeId
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 1) = "expression" AndAlso _
           Schema27Value(RowIndex, 3) = "source-assignment-symbol" Then
            Dim As LongInt ExpressionId = Schema27Number(RowIndex, 2)
            Dim As LongInt SymbolId = Schema27Number(RowIndex, 4)
            If ExpressionId < 1 OrElse ExpressionId > MaxExpressionId OrElse _
               SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then
                FailureText = "vfork child assignment binding is invalid": Return 0
            End If
            Dim As LongInt NodeId = ExpressionNodes(ExpressionId)
            Dim As LongInt RootId
            If NodeId > 0 AndAlso NodeId <= UBound(ContractNodes) Then
                RootId = ContractNodes(NodeId).RootId
            Else
                Dim As LongInt ExpressionRow = Schema27Find("E", _
                    LTrim(Str(ExpressionId)))
                Dim As LongInt StatementId = Schema27Number( _
                    Schema27Find("OWN", "expression", _
                    LTrim(Str(ExpressionId))), 3)
                If ExpressionRow = 0 OrElse StatementId < 1 OrElse _
                   StatementId > UBound(StatementAssignmentRoots) Then
                    FailureText = "vfork child assignment expression is unavailable"
                    Return 0
                End If
                RootId = StatementAssignmentRoots(StatementId)
                If RootId < 1 Then RootId = StatementRoots(StatementId)
            End If
            If RootId < 1 OrElse RootId > UBound(RootWrites) Then
                FailureText = "vfork child assignment root is unavailable": Return 0
            End If
            RootWriteCounts(RootId) += 1
            If RootWrites(RootId) = 0 Then
                RootWrites(RootId) = SymbolId
            ElseIf RootWrites(RootId) <> SymbolId Then
                RootWrites(RootId) = -1
            End If
            If RootWriteLocations(RootId) = 0 Then
                Dim As SemanticExpressionFact Fact
                Dim As SemanticExpressionOrigin Origin
                If SemanticExpressionRead(ExpressionId, Fact) = 0 OrElse _
                   SemanticExpressionGetOrigin(Fact, Origin, WorkLeft) = 0 OrElse _
                   Origin.LocationRow = 0 Then
                    FailureText = "vfork child assignment origin is unavailable": Return 0
                End If
                RootWriteLocations(RootId) = Origin.LocationRow
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("LOC")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As String LocationKind = Schema27Value(RowIndex, 3)
        If Schema27Value(RowIndex, 1) = "statement" AndAlso _
           Left(LocationKind, Len("assignment-operator:")) = _
               "assignment-operator:" Then
            Dim As LongInt StatementId = Schema27Number(RowIndex, 2)
            If StatementId < 1 OrElse _
               StatementId > UBound(StatementAssignmentRoots) Then
                FailureText = "vfork child source assignment is out of range"
                Return 0
            End If
            Dim As LongInt RootId = StatementAssignmentRoots(StatementId)
            ' Win32 can lower a compound assignment as a binary root while
            ' retaining exact source assignment operator and destination
            ' receipts. The unique statement root is the compiler-owned
            ' fallback; an ambiguous statement still refuses analysis.
            If RootId < 1 Then RootId = StatementRoots(StatementId)
            If RootId < 1 OrElse RootId > UBound(RootWrites) Then
                FailureText = "vfork child source assignment root is unavailable for statement " + _
                    LTrim(Str(StatementId))
                Return 0
            End If
            If RootWriteCounts(RootId) = 0 Then
                Dim As String OrdinalText = Mid(LocationKind, _
                    Len("assignment-operator:") + 1)
                Dim As LongInt DestinationLocation = Schema27Find("LOC", _
                    "statement", LTrim(Str(StatementId)), _
                    "assignment-destination:" + OrdinalText)
                If Schema27Value(DestinationLocation, 11) <> "mapped" Then
                    FailureText = "vfork child assignment destination is unavailable"
                    Return 0
                End If
                RootWriteCounts(RootId) = 1
                RootWrites(RootId) = -1
                RootWriteLocations(RootId) = DestinationLocation
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Private Function VforkChildBoundSymbol(ByRef Fact As SemanticExpressionFact, _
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

Private Function VforkChildZeroRelation(ByRef OperatorText As String, _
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

Private Function VforkChildConditionAtom(ByRef Fact As SemanticExpressionFact, _
    ByRef SymbolId As LongInt, ByRef CallExpression As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As SemanticExpressionFact Atom
    If SemanticExpressionUngroup(Fact, Atom, WorkLeft) = 0 Then Return 0
    SymbolId = VforkChildBoundSymbol(Atom, WorkLeft)
    If SymbolId > 0 Then Return -1
    If Atom.ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL AndAlso _
       Atom.Identity > 0 Then
        CallExpression = Atom.Identity: Return -1
    End If
    Return 0
End Function

Private Function VforkChildCondition(ByVal ExpressionRow As LongInt, _
    ByRef SymbolId As LongInt, ByRef CallExpression As LongInt, _
    ByRef ZeroIsTrue As Integer, ByRef WorkLeft As LongInt) As Integer
    SymbolId = 0: CallExpression = 0: ZeroIsTrue = 0
    Dim As SemanticExpressionFact Fact, SourceFact
    If SemanticExpressionRead(Schema27Number(ExpressionRow, 1), Fact) = 0 OrElse _
       SemanticExpressionUngroup(Fact, SourceFact, WorkLeft) = 0 Then Return 0
    Dim As Integer Negated
    Do
        If VforkChildConditionAtom(SourceFact, SymbolId, CallExpression, _
           WorkLeft) Then
            ZeroIsTrue = Negated: Return -1
        End If
        If SourceFact.OperatorRow = 0 OrElse _
           Schema27Value(SourceFact.OperatorRow, 2) <> "unary" OrElse _
           Schema27Value(SourceFact.OperatorRow, 3) <> "not" Then Exit Do
        Dim As SemanticExpressionFact OperandFact
        If SemanticExpressionRead( _
           Schema27Number(SourceFact.OperatorRow, 4), OperandFact) = 0 OrElse _
           SemanticExpressionUngroup(OperandFact, SourceFact, WorkLeft) = 0 Then _
            Return 0
        Negated = Not Negated
    Loop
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
    Dim As LongInt LeftSymbol, RightSymbol, LeftCall, RightCall
    VforkChildConditionAtom LeftAtom, LeftSymbol, LeftCall, WorkLeft
    VforkChildConditionAtom RightAtom, RightSymbol, RightCall, WorkLeft
    Dim As LongInt ConstantRow
    Dim As Integer VariableOnLeft
    If (LeftSymbol > 0 OrElse LeftCall > 0) AndAlso _
       RightSymbol = 0 AndAlso RightCall = 0 Then
        SymbolId = LeftSymbol: CallExpression = LeftCall
        ConstantRow = RightAtom.RowIndex: VariableOnLeft = -1
    ElseIf (RightSymbol > 0 OrElse RightCall > 0) AndAlso _
           LeftSymbol = 0 AndAlso LeftCall = 0 Then
        SymbolId = RightSymbol: CallExpression = RightCall
        ConstantRow = LeftAtom.RowIndex: VariableOnLeft = 0
    Else
        SymbolId = 0: CallExpression = 0: Return 0
    End If
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If NumericSemanticInteger(ConstantRow, Magnitude, NegativeValue) = 0 Then
        SymbolId = 0: CallExpression = 0: Return 0
    End If
    ZeroIsTrue = VforkChildZeroRelation(OperatorText, VariableOnLeft, _
        Magnitude, NegativeValue)
    If Negated Then ZeroIsTrue = Not ZeroIsTrue
    Return -1
End Function

Private Function VforkChildIndexConditions(ConditionSymbols() As LongInt, _
    ConditionCalls() As LongInt, ZeroTruth() As UByte, _
    ConditionKnown() As UByte, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    ReDim ConditionSymbols(0 To Schema27RowCount)
    ReDim ConditionCalls(0 To Schema27RowCount)
    ReDim ZeroTruth(0 To Schema27RowCount)
    ReDim ConditionKnown(0 To Schema27RowCount)
    Dim As IfConditionInput Inputs()
    Dim As LongInt InputCount
    If IndexIfConditionInputs(Inputs(), InputCount) = 0 Then
        FailureText = "vfork child conditions are incomplete": Return 0
    End If
    For Slot As LongInt = 1 To InputCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt StatementRow = Inputs(Slot).StatementRow
        Dim As LongInt SymbolId, CallExpression
        Dim As Integer ZeroIsTrue
        If StatementRow < 1 OrElse StatementRow > Schema27RowCount Then
            FailureText = "vfork condition statement is out of range": Return 0
        End If
        If VforkChildCondition(Inputs(Slot).ExpressionRow, SymbolId, _
           CallExpression, ZeroIsTrue, WorkLeft) Then
            ConditionKnown(StatementRow) = 1
            ConditionSymbols(StatementRow) = SymbolId
            ConditionCalls(StatementRow) = CallExpression
            ZeroTruth(StatementRow) = IIf(ZeroIsTrue, 1, 0)
        End If
    Next Slot
    Return -1
End Function

Private Function VforkChildDecimal(ByRef TextValue As String, _
    ByRef Result As LongInt, ByVal Minimum As LongInt = 0) As Integer
    If Schema20Decimal(TextValue, 0) = 0 OrElse _
       FblintParseSemanticInteger(TextValue, Result) = 0 Then Return 0
    Return (Result >= Minimum)
End Function

Private Function VforkChildIndexSelectConditions( _
    SelectSymbols() As LongInt, SelectCalls() As LongInt, _
    SelectFallthrough() As UByte, SelectState() As UByte, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim SelectSymbols(0 To UBound(ContractNodes))
    ReDim SelectCalls(0 To UBound(ContractNodes))
    ReDim SelectFallthrough(0 To UBound(ContractNodes))
    ReDim SelectState(0 To UBound(ContractNodes))
    Dim As LongInt SelectorSymbols(0 To Schema27RowCount)
    Dim As LongInt SelectorCalls(0 To Schema27RowCount)
    Dim As LongInt ClauseConstructs(0 To Schema27RowCount)
    Dim As UByte ClauseZeroMatches(0 To Schema27RowCount)
    Dim As UByte ClauseStates(0 To Schema27RowCount)

    Dim As LongInt MaxExpressionId, RowIndex = Schema27First("E")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema27Number(RowIndex, 1) > MaxExpressionId Then _
            MaxExpressionId = Schema27Number(RowIndex, 1)
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As LongInt ExpressionNodes(0 To MaxExpressionId)
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 1) = "node" AndAlso _
           Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt ExpressionId = Schema27Number(RowIndex, 4)
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            If ExpressionId > 0 AndAlso ExpressionId <= MaxExpressionId AndAlso _
               NodeId > 0 AndAlso NodeId <= UBound(ContractNodes) Then
                Dim As LongInt RootId = ContractNodes(NodeId).RootId
                If ExpressionNodes(ExpressionId) <> 0 AndAlso _
                   ExpressionNodes(ExpressionId) <> RootId Then
                    ExpressionNodes(ExpressionId) = -1
                Else
                    ExpressionNodes(ExpressionId) = RootId
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As String PropertyText = Schema27Value(RowIndex, 3)
        If Left(PropertyText, Len("select-case-input:")) = _
           "select-case-input:" Then
            Dim As LongInt ConstructId
            If VforkChildDecimal(Mid(PropertyText, _
               Len("select-case-input:") + 1), ConstructId, 1) = 0 OrElse _
               ConstructId > Schema27RowCount OrElse _
               FblintTsvFieldCount(Schema27Value(RowIndex, 4)) <> 4 Then
                FailureText = "vfork select input is malformed": Return 0
            End If
            Dim As LongInt SelectorId
            If VforkChildDecimal(FblintTsvField( _
               Schema27Value(RowIndex, 4), 1), SelectorId, 1) = 0 Then
                FailureText = "vfork select expression is malformed": Return 0
            End If
            Dim As SemanticExpressionFact SelectorFact
            If SemanticExpressionRead(SelectorId, SelectorFact) = 0 Then
                FailureText = "vfork select expression is unavailable": Return 0
            End If
            VforkChildConditionAtom SelectorFact, SelectorSymbols(ConstructId), _
                SelectorCalls(ConstructId), WorkLeft
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As String PropertyText = Schema27Value(RowIndex, 3)
        If Left(PropertyText, Len("select-case-clause:")) = _
           "select-case-clause:" Then
            Dim As LongInt StatementId
            If VforkChildDecimal(Mid(PropertyText, _
               Len("select-case-clause:") + 1), StatementId, 1) = 0 OrElse _
               StatementId > Schema27RowCount OrElse _
               FblintTsvFieldCount(Schema27Value(RowIndex, 4)) <> 4 Then
                FailureText = "vfork select clause is malformed": Return 0
            End If
            Dim As LongInt ConstructId, ElseValue, AlternativeCount
            If VforkChildDecimal(FblintTsvField( _
               Schema27Value(RowIndex, 4), 0), ConstructId, 1) = 0 OrElse _
               ConstructId > Schema27RowCount OrElse _
               VforkChildDecimal(FblintTsvField( _
               Schema27Value(RowIndex, 4), 2), ElseValue) = 0 OrElse _
               VforkChildDecimal(FblintTsvField( _
               Schema27Value(RowIndex, 4), 3), AlternativeCount) = 0 Then
                FailureText = "vfork select clause payload is malformed": Return 0
            End If
            ClauseConstructs(StatementId) = ConstructId
            If ElseValue = 0 AndAlso AlternativeCount = 1 Then
                ClauseStates(StatementId) = 1
            ElseIf ElseValue = 0 Then
                ClauseStates(StatementId) = 2
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As String PropertyText = Schema27Value(RowIndex, 3)
        If Left(PropertyText, Len("select-case-alternative:")) = _
           "select-case-alternative:" Then
            Dim As String TailText = Mid(PropertyText, _
                Len("select-case-alternative:") + 1)
            Dim As LongInt Separator = InStr(TailText, ":")
            Dim As LongInt StatementId, AlternativeOrdinal
            If Separator = 0 OrElse _
               VforkChildDecimal(Left(TailText, Separator - 1), _
               StatementId, 1) = 0 OrElse StatementId > Schema27RowCount OrElse _
               VforkChildDecimal(Mid(TailText, Separator + 1), _
               AlternativeOrdinal, 1) = 0 OrElse _
               FblintTsvFieldCount(Schema27Value(RowIndex, 4)) <> 6 Then
                FailureText = "vfork select alternative is malformed": Return 0
            End If
            If ClauseStates(StatementId) = 1 Then
                Dim As LongInt ConstructId, OperationCode, ConstantId
                If AlternativeOrdinal <> 1 OrElse _
                   VforkChildDecimal(FblintTsvField( _
                   Schema27Value(RowIndex, 4), 0), ConstructId, 1) = 0 OrElse _
                   ConstructId <> ClauseConstructs(StatementId) OrElse _
                   FblintTsvField(Schema27Value(RowIndex, 4), 1) <> "value" OrElse _
                   VforkChildDecimal(FblintTsvField( _
                   Schema27Value(RowIndex, 4), 2), OperationCode) = 0 OrElse _
                   OperationCode <> 45 OrElse _
                   VforkChildDecimal(FblintTsvField( _
                   Schema27Value(RowIndex, 4), 3), ConstantId, 1) = 0 Then
                    ClauseStates(StatementId) = 2
                Else
                    Dim As ULongInt Magnitude
                    Dim As Integer NegativeValue
                    Dim As LongInt ConstantRow = Schema27Find("E", _
                        LTrim(Str(ConstantId)))
                    If NumericSemanticInteger(ConstantRow, Magnitude, _
                       NegativeValue) = 0 Then
                        ClauseStates(StatementId) = 2
                    Else
                        ClauseZeroMatches(StatementId) = _
                            IIf(Magnitude = 0, 1, 0)
                    End If
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As String PropertyText = Schema27Value(RowIndex, 3)
        If Left(PropertyText, Len("select-case-comparison:")) = _
           "select-case-comparison:" Then
            Dim As String TailText = Mid(PropertyText, _
                Len("select-case-comparison:") + 1)
            Dim As LongInt Separator = InStr(TailText, ":")
            Dim As LongInt StatementId
            If Separator = 0 OrElse _
               VforkChildDecimal(Left(TailText, Separator - 1), _
               StatementId, 1) = 0 OrElse StatementId > Schema27RowCount OrElse _
               FblintTsvFieldCount(Schema27Value(RowIndex, 4)) <> 8 Then
                FailureText = "vfork select comparison is malformed": Return 0
            End If
            Dim As LongInt ConstructId, LeftId, RightId
            If VforkChildDecimal(FblintTsvField( _
               Schema27Value(RowIndex, 4), 0), ConstructId, 1) = 0 OrElse _
               ConstructId > Schema27RowCount Then
                FailureText = "vfork select comparison payload is malformed"
                Return 0
            End If
            If SelectorSymbols(ConstructId) = 0 AndAlso _
               SelectorCalls(ConstructId) = 0 Then Continue Do
            If VforkChildDecimal(FblintTsvField( _
               Schema27Value(RowIndex, 4), 6), LeftId, 1) = 0 OrElse _
               VforkChildDecimal(FblintTsvField( _
               Schema27Value(RowIndex, 4), 7), RightId, 1) = 0 OrElse _
               LeftId > MaxExpressionId OrElse RightId > MaxExpressionId Then
                FailureText = "vfork select comparison payload is malformed"
                Return 0
            End If
            Dim As LongInt RootId = ExpressionNodes(LeftId)
            If RootId < 1 Then RootId = ExpressionNodes(RightId)
            If RootId < 1 OrElse RootId > UBound(SelectState) OrElse _
               (ExpressionNodes(LeftId) > 0 AndAlso _
                ExpressionNodes(RightId) > 0 AndAlso _
                ExpressionNodes(LeftId) <> ExpressionNodes(RightId)) Then
                FailureText = "vfork select comparison root is unavailable"
                Return 0
            End If
            SelectSymbols(RootId) = SelectorSymbols(ConstructId)
            SelectCalls(RootId) = SelectorCalls(ConstructId)
            Dim As String DirectionText = FblintTsvField( _
                Schema27Value(RowIndex, 4), 2)
            If ClauseConstructs(StatementId) <> ConstructId OrElse _
               ClauseStates(StatementId) <> 1 OrElse _
               (DirectionText <> "fallthrough" AndAlso _
                DirectionText <> "conditional-label") Then
                SelectState(RootId) = 2
            Else
                SelectState(RootId) = 1
                Dim As Integer MatchZero = ClauseZeroMatches(StatementId)
                SelectFallthrough(RootId) = IIf( _
                    (DirectionText = "fallthrough") = (MatchZero <> 0), 1, 0)
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Private Function VforkChildIndexReturns(ReturnStatements() As UByte, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim ReturnStatements(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("SOP")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 2) = "procedure-return" OrElse _
           Schema27Value(RowIndex, 2) = "procedure-explicit-exit" Then
            Dim As LongInt StatementId = Schema27Number(RowIndex, 1)
            If StatementId < 1 OrElse StatementId > Schema27RowCount OrElse _
               Schema27Find("ST", LTrim(Str(StatementId))) = 0 Then
                FailureText = "vfork child return statement is unavailable"
                Return 0
            End If
            ReturnStatements(StatementId) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

' -------------------------------------------------------------------------
' Bounded child-state propagation
' -------------------------------------------------------------------------

Private Sub VforkChildQueue(ByVal Slot As LongInt, ByVal State As LongInt, _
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

Private Function VforkChildBranchShape(ByRef Graph As SemanticFlowGraph, _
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

Private Function VforkChildAnalyzePhase(ByRef Graph As SemanticFlowGraph, _
    RootFirst() As LongInt, RootCallCounts() As LongInt, _
    CallNext() As LongInt, CallKinds() As UByte, _
    CallLocations() As LongInt, CallNames() As String, _
    RootOrigins() As LongInt, OriginSymbols() As LongInt, _
    OriginExpressions() As LongInt, ByVal OriginCount As LongInt, _
    RootWrites() As LongInt, RootWriteCounts() As LongInt, _
    RootWriteLocations() As LongInt, ConditionSymbols() As LongInt, _
    ConditionCalls() As LongInt, ZeroTruth() As UByte, _
    ConditionKnown() As UByte, SelectSymbols() As LongInt, _
    SelectCalls() As LongInt, SelectFallthrough() As UByte, _
    SelectState() As UByte, ReturnStatements() As UByte, _
    ReportedCalls() As UByte, _
    ReportedWrites() As UByte, ReportedReturns() As UByte, _
    Pending() As VforkChildFinding, ByRef PendingCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If Graph.NodeCount = 0 Then Return -1
    If Graph.HasUnknown Then
        For Slot As LongInt = 1 To Graph.NodeCount
            Dim As LongInt OpaqueRoot = Graph.Nodes(Slot).RootIdentity
            If OpaqueRoot > 0 AndAlso OpaqueRoot <= UBound(RootOrigins) AndAlso _
               RootOrigins(OpaqueRoot) <> 0 Then
                FailureText = "vfork child control flow is opaque"
                Return 0
            End If
        Next Slot
        Return -1
    End If
    Dim As LongInt StateCount = 1 + 2 * OriginCount
    If StateCount < 1 OrElse _
       Graph.NodeCount > VFORK_CHILD_STATE_LIMIT \ StateCount Then
        FailureText = "vfork child path state exceeds its bounded capacity"
        Return 0
    End If
    Dim As LongInt Capacity = Graph.NodeCount * StateCount
    Dim As UByte Seen()
    Dim As LongInt QueueSlots(), QueueStates()
    ReDim Seen(0 To Capacity - 1)
    ReDim QueueSlots(0 To Capacity - 1)
    ReDim QueueStates(0 To Capacity - 1)
    Dim As LongInt QueueCount, ReadIndex, WriteIndex
    VforkChildQueue 1, 0, StateCount, Seen(), QueueSlots(), QueueStates(), _
        QueueCount, WriteIndex, WorkLeft
    Do While QueueCount > 0 AndAlso WorkLeft >= 0
        Dim As LongInt Slot = QueueSlots(ReadIndex)
        Dim As LongInt State = QueueStates(ReadIndex)
        ReadIndex = (ReadIndex + 1) Mod Capacity: QueueCount -= 1
        Dim As LongInt RootId = Graph.Nodes(Slot).RootIdentity
        If RootId < 1 OrElse RootId > UBound(RootOrigins) Then
            FailureText = "vfork child flow root is out of range"
            Return 0
        End If
        Dim As LongInt Origin
        Dim As Integer ValidResult
        If State > 0 Then
            If State <= OriginCount Then
                Origin = State: ValidResult = -1
            Else
                Origin = State - OriginCount
            End If
        End If

        Dim As Integer Terminates, ForbiddenCall
        Dim As LongInt CallSlot = RootFirst(RootId)
        Do While CallSlot > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit Do
            If CallKinds(CallSlot) = VFORK_CALL_EXIT Then Terminates = -1
            If State > 0 AndAlso _
               (CallKinds(CallSlot) = VFORK_CALL_OTHER OrElse _
                CallKinds(CallSlot) = VFORK_CALL_START) Then
                ForbiddenCall = -1
                If ReportedCalls(CallSlot) = 0 Then
                    If VforkChildAppendLocation(CallLocations(CallSlot), _
                       VFORK_FINDING_CALL, CallNames(CallSlot), Pending(), _
                       PendingCount, FailureText) = 0 Then Return 0
                    ReportedCalls(CallSlot) = 1
                End If
            End If
            CallSlot = CallNext(CallSlot)
        Loop
        If WorkLeft < 0 Then Exit Do

        ' Clang emits an error node for a prohibited operation, so that path
        ' does not continue and produce a cascade of secondary reports.
        If ForbiddenCall Then Continue Do

        Dim As Integer ForbiddenWrite
        If State > 0 AndAlso RootWriteCounts(RootId) > 0 Then
            If RootWrites(RootId) <> OriginSymbols(Origin) Then
                If ReportedWrites(RootId) = 0 Then
                    Dim As String EmptyName
                    If VforkChildAppendLocation(RootWriteLocations(RootId), _
                       VFORK_FINDING_WRITE, EmptyName, Pending(), PendingCount, _
                       FailureText) = 0 Then Return 0
                    ReportedWrites(RootId) = 1
                End If
                ForbiddenWrite = -1
            ElseIf RootOrigins(RootId) = 0 Then
                State = OriginCount + Origin
                ValidResult = 0
            End If
        End If
        If ForbiddenWrite Then Continue Do

        Dim As LongInt StatementRow = Schema27Find("ST", _
            LTrim(Str(Graph.Nodes(Slot).StatementIdentity)))
        If State > 0 AndAlso Terminates = 0 AndAlso ForbiddenCall = 0 AndAlso _
           StatementRow > 0 AndAlso _
           Graph.Nodes(Slot).StatementIdentity > 0 AndAlso _
           Graph.Nodes(Slot).StatementIdentity <= UBound(ReturnStatements) AndAlso _
           ReturnStatements(Graph.Nodes(Slot).StatementIdentity) Then
            If ReportedReturns(StatementRow) = 0 Then
                Dim As LongInt LocationRow = Schema27Find("LOC", "statement", _
                    Schema27Value(StatementRow, 1), "range")
                If LocationRow = 0 Then
                    FailureText = "vfork child return location is unavailable"
                    Return 0
                End If
                Dim As String EmptyName
                If VforkChildAppendLocation(LocationRow, VFORK_FINDING_RETURN, _
                   EmptyName, Pending(), PendingCount, FailureText) = 0 Then Return 0
                ReportedReturns(StatementRow) = 1
            End If
            Continue Do
        End If

        If Terminates Then Continue Do
        Dim As LongInt FirstState = State, SecondState = -1
        If State = 0 AndAlso RootOrigins(RootId) > 0 AndAlso _
           RootCallCounts(RootId) = 1 Then
            SecondState = RootOrigins(RootId)
        End If
        For WhichState As Integer = 0 To 1
            Dim As LongInt EdgeState = IIf(WhichState = 0, FirstState, SecondState)
            If EdgeState < 0 Then Continue For
            Dim As LongInt EdgeOrigin
            Dim As Integer EdgeValid
            If EdgeState > 0 Then
                If EdgeState <= OriginCount Then
                    EdgeOrigin = EdgeState: EdgeValid = -1
                Else
                    EdgeOrigin = EdgeState - OriginCount
                End If
            End If
            Dim As Integer SelectMatches = (EdgeValid AndAlso _
                RootId <= UBound(SelectState) AndAlso _
                ((SelectSymbols(RootId) > 0 AndAlso _
                  SelectSymbols(RootId) = OriginSymbols(EdgeOrigin)) OrElse _
                 (SelectCalls(RootId) > 0 AndAlso _
                  SelectCalls(RootId) = OriginExpressions(EdgeOrigin))))
            If SelectMatches AndAlso SelectState(RootId) = 2 Then
                FailureText = "vfork child select routing is incomplete"
                Return 0
            End If
            Dim As Integer IfRefines = (StatementRow > 0 AndAlso EdgeValid AndAlso _
                ConditionKnown(StatementRow) AndAlso _
                VforkChildBranchShape(Graph, Slot) AndAlso _
                ((ConditionSymbols(StatementRow) > 0 AndAlso _
                  ConditionSymbols(StatementRow) = OriginSymbols(EdgeOrigin)) OrElse _
                 (ConditionCalls(StatementRow) > 0 AndAlso _
                  ConditionCalls(StatementRow) = OriginExpressions(EdgeOrigin))))
            Dim As Integer SelectRefines = (SelectMatches AndAlso _
                SelectState(RootId) = 1 AndAlso _
                VforkChildBranchShape(Graph, Slot))
            Dim As Integer Refines = (IfRefines OrElse SelectRefines)
            Dim As Integer TakeFallthrough
            If SelectRefines Then
                TakeFallthrough = (SelectFallthrough(RootId) <> 0)
            ElseIf IfRefines Then
                TakeFallthrough = (ZeroTruth(StatementRow) <> 0)
            End If
            Dim As LongInt EdgeRow = Graph.Nodes(Slot).FirstSuccessor
            Do While EdgeRow > 0
                WorkLeft -= 1
                If WorkLeft < 0 Then Exit Do
                Dim As LongInt TargetSlot = Graph.Edges(EdgeRow).TargetSlot
                If TargetSlot > 0 Then
                    Dim As Integer IncludeState = -1
                    If Refines Then
                        If Graph.Edges(EdgeRow).TransferKind = _
                           SEMANTIC_FLOW_FALLTHROUGH Then
                            IncludeState = TakeFallthrough
                        ElseIf Graph.Edges(EdgeRow).TransferKind = _
                           SEMANTIC_FLOW_CONDITIONAL Then
                            IncludeState = Not TakeFallthrough
                        End If
                    End If
                    If IncludeState Then VforkChildQueue TargetSlot, EdgeState, _
                        StateCount, Seen(), QueueSlots(), QueueStates(), _
                        QueueCount, WriteIndex, WorkLeft
                End If
                EdgeRow = Graph.Edges(EdgeRow).NextSuccessor
            Loop
        Next WhichState
    Loop
    Return (WorkLeft >= 0)
End Function

' -------------------------------------------------------------------------
' Rule orchestration and atomic publication
' -------------------------------------------------------------------------

Sub RunVforkChildChecks(ByRef RootPath As String)
    Dim As String RuleId = VFORK_CHILD_RULE_ID
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled(RuleId, "sec") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse _
       ContractFactsComplete = 0 Then Exit Sub
    Dim As LongInt WorkLeft = VFORK_CHILD_WORK_LIMIT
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
            "source-assignment-inputs") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, _
           "if-condition-inputs") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, _
            "select-case-inputs") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, _
           "statement-control-operations") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, _
           "procedure-exit-inputs") = 0 Then
            FailureText = "vfork child inputs are unavailable": Exit Do
        End If
        ModuleRow = Schema27Rows(ModuleRow).NextTag
    Loop
    If WorkLeft < 0 Then FailureText = "vfork child input budget exceeded"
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
    Dim As LongInt RootFirst(), RootCallCounts(), CallNext(), CallLocations()
    Dim As LongInt RootOrigins(), OriginSymbols(), OriginExpressions()
    Dim As UByte CallKinds()
    Dim As String CallNames()
    Dim As LongInt OriginCount
    If VforkChildIndexCalls(Calls, RootFirst(), RootCallCounts(), CallNext(), _
       CallKinds(), CallLocations(), CallNames(), RootOrigins(), _
       OriginSymbols(), OriginExpressions(), OriginCount, WorkLeft, _
       FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    If OriginCount = 0 Then Exit Sub

    Dim As LongInt RootWrites(), RootWriteCounts(), RootWriteLocations()
    Dim As LongInt ConditionSymbols(), ConditionCalls()
    Dim As LongInt SelectSymbols(), SelectCalls()
    Dim As UByte ZeroTruth(), ConditionKnown(), SelectFallthrough()
    Dim As UByte SelectState(), ReturnStatements()
    If VforkChildIndexWrites(RootWrites(), RootWriteCounts(), _
       RootWriteLocations(), WorkLeft, FailureText) = 0 OrElse _
       VforkChildIndexConditions(ConditionSymbols(), ConditionCalls(), _
       ZeroTruth(), ConditionKnown(), WorkLeft, FailureText) = 0 OrElse _
       VforkChildIndexSelectConditions(SelectSymbols(), SelectCalls(), _
       SelectFallthrough(), SelectState(), WorkLeft, FailureText) = 0 OrElse _
       VforkChildIndexReturns(ReturnStatements(), WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    Dim As VforkChildFinding Pending()
    ReDim Pending(0 To Calls.NodeCount + Schema27Count("K") + _
        Schema27Count("SOP"))
    Dim As UByte ReportedCalls(), ReportedWrites(), ReportedReturns()
    ReDim ReportedCalls(0 To Calls.NodeCount)
    ReDim ReportedWrites(0 To UBound(ContractNodes))
    ReDim ReportedReturns(0 To Schema27RowCount)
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
            If VforkChildAnalyzePhase(Graph, RootFirst(), RootCallCounts(), _
               CallNext(), CallKinds(), CallLocations(), CallNames(), _
               RootOrigins(), OriginSymbols(), OriginExpressions(), _
               OriginCount, RootWrites(), RootWriteCounts(), _
               RootWriteLocations(), ConditionSymbols(), ConditionCalls(), _
               ZeroTruth(), ConditionKnown(), SelectSymbols(), SelectCalls(), _
               SelectFallthrough(), SelectState(), ReturnStatements(), _
               ReportedCalls(), _
               ReportedWrites(), ReportedReturns(), Pending(), PendingCount, _
               WorkLeft, FailureText) = 0 Then Exit Do
        End If
        PhaseRow = Schema27Rows(PhaseRow).NextTag
    Loop
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then _
        FailureText = "vfork child traversal budget exceeded"
    If Len(FailureText) Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    BeginFindingPublicationPlan WorkLeft
    For Index As LongInt = 0 To PendingCount - 1
        Dim As String MessageText
        Select Case Pending(Index).Kind
        Case VFORK_FINDING_CALL
            MessageText = "Call to '" + Pending(Index).NameText + _
                "' is reached in a proved vfork child path. Only _Exit, _exit, " + _
                "or the exec family may be called before process replacement; no automatic rewrite."
        Case VFORK_FINDING_WRITE
            MessageText = "An assignment is reached in a proved vfork child path. " + _
                "Only the variable receiving vfork's result may be modified before _exit or exec; no automatic rewrite."
        Case VFORK_FINDING_RETURN
            MessageText = "A procedure return is reached in a proved vfork child path. " + _
                "Call _exit or replace the process with exec instead; no automatic rewrite."
        End Select
        If PlanFindingPublication(Pending(Index).Path, _
           Pending(Index).LineNumber, Pending(Index).ColumnNumber, RuleId, _
           MessageText) = 0 Then Exit For
    Next Index
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: vfork child publication failed for " + RootPath
        Exit Sub
    End If
    ConstantInitializeReporting
    Dim As String CategoryText = "sec"
    For Index As LongInt = 0 To PendingCount - 1
        Dim As String MessageText
        Select Case Pending(Index).Kind
        Case VFORK_FINDING_CALL
            MessageText = "Call to '" + Pending(Index).NameText + _
                "' is reached in a proved vfork child path. Only _Exit, _exit, " + _
                "or the exec family may be called before process replacement; no automatic rewrite."
        Case VFORK_FINDING_WRITE
            MessageText = "An assignment is reached in a proved vfork child path. " + _
                "Only the variable receiving vfork's result may be modified before _exit or exec; no automatic rewrite."
        Case VFORK_FINDING_RETURN
            MessageText = "A procedure return is reached in a proved vfork child path. " + _
                "Call _exit or replace the process with exec instead; no automatic rewrite."
        End Select
        ConstantReportAt Pending(Index).Path, Pending(Index).LineNumber, _
            Pending(Index).ColumnNumber, RuleId, MessageText, CategoryText, _
            SEVERITY_WARNING
    Next Index
End Sub

#EndIf
' end of fb_linter_vfork_child.bi
