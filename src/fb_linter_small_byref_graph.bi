' Project: fb-linter small immutable reference policy
' File: fb_linter_small_byref_graph.bi
' Purpose: Trace reference aliases and returned references to input storage.
' Responsibilities: Target copy sizes, bounded dependencies and native uses.
' This file intentionally does NOT guess lifetimes from names or source text.
#Ifndef FB_LINTER_SMALL_BYREF_GRAPH_BI
#Define FB_LINTER_SMALL_BYREF_GRAPH_BI

Const SMALL_REF_WORK_LIMIT As LongInt = 128000000
Const SMALL_REF_EDGE_LIMIT As LongInt = 2000000
Const SMALL_REF_SITE_LIMIT As LongInt = 100000
Const SMALL_REF_HAS_RTTI As LongInt = &H00400000 ' FB_SYMBSTATS_HASRTTI.
Const SMALL_REF_MEMBER As Integer = 19 ' AST_NODECLASS_FIELD.
Const SMALL_REF_INDEX As Integer = 18 ' AST_NODECLASS_IDX.
Const SMALL_REF_ARGUMENT As Integer = 22 ' AST_NODECLASS_ARG.
Const SMALL_REF_MEMORY As Integer = 12 ' AST_NODECLASS_MEM.

Type SmallRefEdge
    SourceId As Long
    NextEdge As Long
End Type
Type SmallRefGraph
    Heads(Any) As Long
    UnsafeUses(Any) As UByte
    Edges(Any) As SmallRefEdge
    Count As LongInt
    SymbolBound As LongInt
End Type

Function ParseSmallRefLimit(ByRef OptionName As String, ByRef TextValue As String) As LongInt
    ' Layout sizes use signed 64-bit bytes. Check each decimal step before
    ' multiplying, including the maximum representable configuration value.
    Const MaximumValue As LongInt = &H7FFFFFFFFFFFFFFFll
    If LCase(Trim(TextValue)) = "auto" OrElse LCase(Trim(TextValue)) = Chr(34) + "auto" + Chr(34) Then Return -1
    Dim As LongInt ResultValue
    Dim As Integer IsValid = (Len(TextValue) > 0)
    For Position As Integer = 1 To Len(TextValue)
        Dim As Integer DigitValue = Asc(Mid(TextValue, Position, 1)) - Asc("0")
        If DigitValue < 0 OrElse DigitValue > 9 Then IsValid = 0: Exit For
        If ResultValue > (MaximumValue - DigitValue) \ 10 Then IsValid = 0: Exit For
        ResultValue = ResultValue * 10 + DigitValue
    Next Position
    If IsValid = 0 Then
        Print "fb-linter: "; OptionName; " requires a non-negative 64-bit byte count: "; TextValue
        End 2
    End If
    Return ResultValue
End Function

Private Function SmallRefOwner(ByVal SymbolId As LongInt, ByRef WorkLeft As LongInt) As LongInt
    Dim As LongInt OwnerId = EnumCanonicalSymbolId(ContractSymbols(SymbolId).OwnerId)
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1: If WorkLeft < 0 OrElse OwnerId < 1 Then Return 0
        If ContractSymbols(OwnerId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then Return OwnerId
        If ContractSymbols(OwnerId).ClassId <> 15 Then Return 0 ' Native lexical scope.
        OwnerId = EnumCanonicalSymbolId(ContractSymbols(OwnerId).OwnerId)
    Next Depth
    WorkLeft = -1: Return 0
End Function

Private Function SmallRefBytes(ByVal ParameterId As LongInt, ByVal ModuleOrdinal As LongInt, ByVal PointerBytes As LongInt) As LongInt
    Dim As LongInt Dtype = ContractSymbols(ParameterId).DataTypeId, BaseType = Dtype And 31
    If Dtype And &H1E0 Then Return PointerBytes
    If BaseType = 20 Then
        Dim As LongInt TypeId = EnumCanonicalSymbolId(ContractSymbols(ParameterId).SubTypeId)
        If TypeId < 1 Then Return -1
        With ContractSymbols(TypeId)
            If .CopyConstructorId > 0 OrElse .DestructorId > 0 OrElse (.StatusFlags And SMALL_REF_HAS_RTTI) Then Return 0
            If Schema27Value(Schema27Find("K", "symbol", LTrim(Str(TypeId)), "layout-finalized"), 4) <> "1" Then Return -1
            If .ElementBytes < 1 Then Return -1
            Return .ElementBytes
        End With
    End If
    ' String buffers and managed strings do not have the same ByVal syntax
    ' or ownership contract. Ordinary numeric/Boolean/enum values do.
    If BaseType = 0 OrElse BaseType = 4 OrElse BaseType = 7 OrElse BaseType = 17 OrElse BaseType = 18 OrElse BaseType = 26 Then Return 0
    Return Schema27Number(Schema27Find("Y", LTrim(Str(ModuleOrdinal)), LTrim(Str(BaseType))), 4)
End Function

Private Sub SmallRefDependency(ByVal Destination As LongInt, ByVal Source As LongInt, _
    ByRef Graph As SmallRefGraph, ByRef WorkLeft As LongInt)
    WorkLeft -= 1
    If Destination < 1 OrElse Source < 1 Then Exit Sub
    If Destination > UBound(Graph.Heads) OrElse Source > UBound(Graph.Heads) OrElse Graph.Count >= SMALL_REF_EDGE_LIMIT Then WorkLeft = -1: Exit Sub
    Graph.Count += 1
    If Graph.Count > UBound(Graph.Edges) Then ReDim Preserve Graph.Edges(0 To IIf(UBound(Graph.Edges) * 2 > SMALL_REF_EDGE_LIMIT, _
        SMALL_REF_EDGE_LIMIT, UBound(Graph.Edges) * 2))
    Graph.Edges(Graph.Count).SourceId = CLng(Source)
    Graph.Edges(Graph.Count).NextEdge = Graph.Heads(Destination)
    Graph.Heads(Destination) = CLng(Graph.Count)
End Sub

Private Function SmallRefCall(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt) As LongInt
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1: If WorkLeft < 0 OrElse NodeId < 1 Then Return 0
        If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL Then Return NodeId
        If ContractNodes(NodeId).ClassId <> SMALL_REF_ARGUMENT Then Return 0
        NodeId = ContractNodes(NodeId).ParentId
    Next Depth
    WorkLeft = -1: Return 0
End Function

' The actual lvalue base owns the reference. Array index expressions are
' values and cannot make a returned array element borrow an input index.
Private Function SmallRefAddress(ByVal NodeId As LongInt, ByRef Graph As SmallRefGraph, ByRef WorkLeft As LongInt) As LongInt
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1: If WorkLeft < 0 OrElse NodeId < 1 Then Return 0
        With ContractNodes(NodeId)
            Select Case .ClassId
            Case FBLINT_SEMANTIC_NODE_CLASS_VAR
                Dim As LongInt SymbolId = EnumCanonicalSymbolId(.SymbolId)
                If SymbolId > 0 AndAlso (ContractSymbols(SymbolId).Attributes And _
                    (FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF)) Then Return SymbolId
                Return 0
            Case FBLINT_SEMANTIC_NODE_CLASS_CALL
                Return Graph.SymbolBound + NodeId
            Case FBLINT_SEMANTIC_NODE_CLASS_DEREF, FBLINT_SEMANTIC_NODE_CLASS_ADDROF, _
                 FBLINT_SEMANTIC_NODE_CLASS_CONV, SMALL_REF_MEMBER, SMALL_REF_INDEX
                NodeId = .LeftId
            Case FBLINT_SEMANTIC_NODE_CLASS_BOP
                If (.DataTypeId And &H1E0) = 0 Then Return 0
                NodeId = .LeftId
            Case 15 ' AST_NODECLASS_LINK: the exporter identifies its value edge.
                If .ResultEdge = "right" Then NodeId = .RightId Else NodeId = .LeftId
            Case Else: Return 0
            End Select
        End With
    Next Depth
    WorkLeft = -1: Return 0
End Function

Private Function SmallRefRead(ByVal StartId As LongInt, Modes() As UByte, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt NodeId = StartId
    ' Both a reference variable and a ByRef result initially denote an address.
    ' A remaining native DEREF consumes its value; returning the address does not.
    Dim As Integer AddressValue = -1, FieldValue
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt ParentId = ContractNodes(NodeId).ParentId
        If ParentId < 1 Then Return 0
        With ContractNodes(ParentId)
            Select Case .ClassId
            Case SMALL_REF_MEMBER
                FieldValue = -1
            Case SMALL_REF_INDEX
                If .RightId = NodeId Then Return -1
            Case FBLINT_SEMANTIC_NODE_CLASS_DEREF
                AddressValue = 0
            Case FBLINT_SEMANTIC_NODE_CLASS_ADDROF
                AddressValue = -1
            Case FBLINT_SEMANTIC_NODE_CLASS_CONV
                If AddressValue = 0 AndAlso (ContractNodes(NodeId).DataTypeId And &H1FF) <> 20 Then Return -1
            Case FBLINT_SEMANTIC_NODE_CLASS_BOP, FBLINT_SEMANTIC_NODE_CLASS_UOP
                If AddressValue = 0 AndAlso (.DataTypeId And &H1E0) = 0 AndAlso (.DataTypeId And 31) <> 20 Then Return -1
            Case FBLINT_SEMANTIC_NODE_CLASS_ASSIGN
                If .RightId <> NodeId Then Return 0
                Dim As LongInt TargetId = .LeftId
                If TargetId > 0 Then
                    Dim As LongInt SymbolId = EnumCanonicalSymbolId(ContractNodes(TargetId).SymbolId)
                    If SymbolId > 0 AndAlso (ContractSymbols(SymbolId).Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF) Then _
                        Return (ContractSymbols(SymbolId).DataTypeId And FBLINT_SEMANTIC_DATATYPE_CONST) <> 0
                End If
                Return AddressValue = 0
            Case SMALL_REF_MEMORY
                Return .MemoryOperation = "move" AndAlso .RightId = NodeId
            Case SMALL_REF_ARGUMENT
                Dim As LongInt FormalId = EnumCanonicalSymbolId(.SymbolId)
                If FormalId < 1 Then Return 0
                If Modes(FormalId) = 1 Then
                    If (ContractSymbols(FormalId).DataTypeId And &H1FF) = 20 Then Return -1
                    Return AddressValue = 0
                End If
                Return Modes(FormalId) = 2 AndAlso (ContractSymbols(FormalId).DataTypeId And FBLINT_SEMANTIC_DATATYPE_CONST) <> 0
            Case Else: Return 0
            End Select
        End With
        NodeId = ParentId
    Next Depth
    WorkLeft = -1: Return 0
End Function

Private Sub SmallRefPropagate(ByRef Graph As SmallRefGraph, ByRef WorkLeft As LongInt)
    Dim As Long Queue()
    ReDim Queue(0 To UBound(Graph.Heads))
    Dim As LongInt FirstSlot, LastSlot
    For Vertex As LongInt = 1 To UBound(Graph.Heads)
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Sub
        If Graph.UnsafeUses(Vertex) Then Queue(LastSlot) = CLng(Vertex): LastSlot += 1
    Next Vertex
    Do While FirstSlot < LastSlot AndAlso WorkLeft >= 0
        Dim As LongInt Edge = Graph.Heads(Queue(FirstSlot))
        FirstSlot += 1
        Do While Edge > 0 AndAlso WorkLeft >= 0
            WorkLeft -= 1
            Dim As LongInt Source = Graph.Edges(Edge).SourceId
            If Graph.UnsafeUses(Source) = 0 Then Graph.UnsafeUses(Source) = 1: Queue(LastSlot) = CLng(Source): LastSlot += 1
            Edge = Graph.Edges(Edge).NextEdge
        Loop
    Loop
End Sub

' Known bodies can prove that a reference result is independent of all their
' reference inputs, even through aliases and chains of reference calls.
' Unknown callees retain the conservative possible-input dependency.
Private Function SmallRefDependsOnInput(ByVal Vertex As LongInt, ByVal ProcedureId As LongInt, _
    Owners() As LongInt, CallCallees() As LongInt, Independent() As UByte, Seen() As Long, _
    ByVal Stamp As Long, ByRef Graph As SmallRefGraph, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return -1
    If Vertex < 1 OrElse Seen(Vertex) = Stamp Then Return 0
    Seen(Vertex) = Stamp
    If Vertex <= Graph.SymbolBound Then
        If Owners(Vertex) = ProcedureId AndAlso _
           (ContractSymbols(Vertex).Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF) Then Return -1
    Else
        Dim As LongInt CalleeId = CallCallees(Vertex - Graph.SymbolBound)
        If CalleeId > 0 AndAlso Independent(CalleeId) Then Return 0
    End If
    Dim As LongInt Edge = Graph.Heads(Vertex)
    Do While Edge > 0 AndAlso WorkLeft >= 0
        If SmallRefDependsOnInput(Graph.Edges(Edge).SourceId, ProcedureId, Owners(), CallCallees(), _
            Independent(), Seen(), Stamp, Graph, WorkLeft, Depth + 1) Then Return -1
        Edge = Graph.Edges(Edge).NextEdge
    Loop
    Return 0
End Function

#EndIf
' end of fb_linter_small_byref_graph.bi
