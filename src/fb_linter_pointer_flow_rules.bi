' Project: fb-linter
' File: fb_linter_pointer_flow_rules.bi
' Purpose: Review nullable scalar pointer values in the compiler's execution graph.
' Responsibilities: Guards, assignments and ordered dereference/arithmetic sites.
' This file intentionally does NOT infer heap aliases or external API contracts.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_POINTER_FLOW_RULES_BI
#Define FB_LINTER_POINTER_FLOW_RULES_BI

' Each bit represents one possible value history: null/non-null, ordinary/raw
' allocation, and no unsafe read/prior unsafe read. Keeping these alternatives
' separate prevents a checked allocation on one path from tainting a null value
' assigned on another. Zero denotes an unreachable execution state.
Const POINTER_FLOW_NULL As Integer = &H55
Const POINTER_FLOW_NONNULL As Integer = &HAA
Const POINTER_FLOW_ALLOCATED_NULL As Integer = &H44
Const POINTER_FLOW_PRIOR_READ As Integer = &H50
Const POINTER_FLOW_UNKNOWN As Integer = 3
Const POINTER_FLOW_ALLOCATED As Integer = 12
' Schema 27 exports FBC's ARG node class as 22. Keep the local name beside
' this rule until the shared semantic contract gives ARG a stable constant.
Const POINTER_FLOW_NODE_CLASS_ARGUMENT As LongInt = 22

Type PointerFlowArithmeticContext
    Enabled As Integer
    Heads(Any) As LongInt
    NextSites(Any) As LongInt
    ExpressionRows(Any) As LongInt
    Symbols(Any) As LongInt
    Pending(Any) As UByte
End Type

Declare Function PointerFlowEvaluate(ByVal NodeId As LongInt, ByVal SymbolId As LongInt, _
    ByVal Incoming As Integer, Heads() As LongInt, NextEdges() As LongInt, Findings() As UByte, _
    ByRef Arithmetic As PointerFlowArithmeticContext, _
    ByRef TrueStates As Integer, ByRef FalseStates As Integer, ByRef WorkLeft As LongInt, _
    ByVal Publish As Integer, ByVal Depth As Integer = 0) As Integer

' -------------------------------------------------------------------------
' Canonical local values and conditional branch receipts
' -------------------------------------------------------------------------

Function PointerFlowVariable(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt) As LongInt
    Dim As LongInt SymbolId = MemorySemanticVariable(NodeId, WorkLeft)
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        Dim As LongInt RejectedAttributes = FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC Or POINTER_LIFETIME_ARRAY_PARAMETER
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
           (.DataTypeId And &H1E0) = 0 OrElse .ArrayRank <> 0 OrElse _
           (.Attributes And RejectedAttributes) <> 0 OrElse _
           (.Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL)) = 0 Then Return 0
    End With
    Return SymbolId
End Function

Function PointerFlowPointeeBase(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt) As LongInt
    Dim As Integer Depth
    Do While NodeId > 0 AndAlso NodeId <= UBound(ContractNodes)
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
        With ContractNodes(NodeId)
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV Then
                NodeId = .LeftId
            ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_BOP AndAlso (.DataTypeId And &H1E0) <> 0 AndAlso _
                   (.OperatorText = "add" OrElse .OperatorText = "subtract") Then
                ' Indexed pointers lower to a scaled offset from the original
                ' address. A nonzero offset cannot validate a null base value.
                NodeId = .LeftId
            Else
                Return PointerFlowVariable(NodeId, WorkLeft)
            End If
        End With
    Loop
    Return 0
End Function

Function PointerFlowZero(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt) As Integer
    NodeId = MemorySemanticUnwrap(NodeId, WorkLeft)
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    Return (MemorySizeInteger(NodeId, Magnitude, NegativeValue) <> 0 AndAlso Magnitude = 0)
End Function

Function PointerFlowGuard(ByVal NodeId As LongInt, ByVal SymbolId As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_BOP OrElse _
           (.OperatorText <> "equal" AndAlso .OperatorText <> "not-equal") Then Return 0
        If (PointerFlowVariable(.LeftId, WorkLeft) = SymbolId AndAlso PointerFlowZero(.RightId, WorkLeft)) OrElse _
           (PointerFlowVariable(.RightId, WorkLeft) = SymbolId AndAlso PointerFlowZero(.LeftId, WorkLeft)) Then
            If .OperatorText = "equal" Then Return 1
            Return -1
        End If
    End With
    Return 0
End Function

Function PointerFlowAddressWrite(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt) As LongInt
    Dim As LongInt ParentId = ContractNodes(NodeId).ParentId
    Dim As Integer Depth
    Do While ParentId > 0 AndAlso ContractNodes(ParentId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
        NodeId = ParentId: ParentId = ContractNodes(NodeId).ParentId
    Loop
    If ParentId > 0 AndAlso ContractNodes(ParentId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_MEM AndAlso _
       ContractNodes(ParentId).LeftId = NodeId Then Return ParentId
    If ParentId = 0 OrElse ContractNodes(ParentId).ClassId <> POINTER_FLOW_NODE_CLASS_ARGUMENT Then Return 0
    Dim As LongInt CallId = ContractNodes(ParentId).ParentId
    Do While CallId > 0 AndAlso ContractNodes(CallId).ClassId = POINTER_FLOW_NODE_CLASS_ARGUMENT
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        CallId = ContractNodes(CallId).ParentId
    Loop
    If MemoryRawOperation(CallId) = 0 Then Return 0
    If MemorySizeArgument(CallId, 0, WorkLeft) <> NodeId Then Return 0
    Return CallId
End Function

' Original EX operands survive pointer scaling, integer lowering and constant
' folding. Follow only grouping and pointer-to-pointer casts; an integer cast
' can manufacture an address and therefore does not preserve null state.
Function PointerFlowSourceVariable(ByVal ExpressionRow As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    Dim As Integer Depth
    Do While Depth <= MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse ExpressionRow = 0 Then Return 0
        If (Schema27Number(ExpressionRow, 12) And &H1E0) = 0 Then Return 0
        If Schema27Number(ExpressionRow, 8) = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
            Dim As LongInt SymbolId = Schema27Number(ExpressionRow, 13)
            If SymbolId > 0 AndAlso SymbolId <= UBound(ContractSymbols) Then Return SymbolId
            Return 0
        End If
        Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
        Dim As String KindText = Schema27Value(OperandRow, 2)
        If KindText <> "group" AndAlso KindText <> "cast" Then Return 0
        ExpressionRow = Schema27Find("E", Schema27Value(OperandRow, 4))
        Depth += 1
    Loop
    WorkLeft = -1
    Return 0
End Function

' FreeBASIC lowers pointer difference to integer address arithmetic, so it does
' not inherit C's null pointer-subtraction operation. This rule instead covers
' pointer +/- integer, whose GCC translation still performs C pointer arithmetic
' and whose result cannot name an array element when its base is null. An exact
' zero offset is harmless and remains quiet on every backend.
Function PointerFlowArithmeticSymbol(ByVal ExpressionRow As LongInt, _
    ByRef PointerExpressionId As LongInt, ByRef WorkLeft As LongInt) As LongInt
    PointerExpressionId = 0
    If ExpressionRow = 0 OrElse Schema27Value(ExpressionRow, 11) <> "builtin" Then Return 0
    Dim As String OperationText = Schema27Value(ExpressionRow, 10)
    If OperationText <> "add" AndAlso OperationText <> "subtract" Then Return 0
    Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
    If OperandRow = 0 OrElse Schema27Value(OperandRow, 2) <> "binary" OrElse _
       Schema27Value(OperandRow, 3) <> OperationText Then Return 0
    Dim As LongInt LeftRow = Schema27Find("E", Schema27Value(OperandRow, 4))
    Dim As LongInt RightRow = Schema27Find("E", Schema27Value(OperandRow, 5))
    If LeftRow = 0 OrElse RightRow = 0 Then Return 0
    Dim As Integer LeftPointer = ((Schema27Number(LeftRow, 12) And &H1E0) <> 0)
    Dim As Integer RightPointer = ((Schema27Number(RightRow, 12) And &H1E0) <> 0)
    Dim As LongInt SymbolId, OffsetRow
    If OperationText = "add" Then
        If LeftPointer = RightPointer Then Return 0
        If LeftPointer Then
            SymbolId = PointerFlowSourceVariable(LeftRow, WorkLeft): OffsetRow = RightRow
            PointerExpressionId = Schema27Number(LeftRow, 1)
        Else
            SymbolId = PointerFlowSourceVariable(RightRow, WorkLeft): OffsetRow = LeftRow
            PointerExpressionId = Schema27Number(RightRow, 1)
        End If
    Else
        If LeftPointer = 0 OrElse RightPointer <> 0 Then Return 0
        SymbolId = PointerFlowSourceVariable(LeftRow, WorkLeft): OffsetRow = RightRow
        PointerExpressionId = Schema27Number(LeftRow, 1)
    End If
    If SymbolId = 0 OrElse WorkLeft < 0 Then Return 0
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If NumericSemanticInteger(OffsetRow, Magnitude, NegativeValue) AndAlso Magnitude = 0 Then Return 0
    Return SymbolId
End Function

Function PointerFlowArithmeticNode(ByVal NodeId As LongInt, _
    ByRef OperationText As String, ByRef WorkLeft As LongInt) As LongInt
    Dim As Integer Depth
    Do While Depth <= MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
        With ContractNodes(NodeId)
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_BOP AndAlso _
               .OperatorText = OperationText AndAlso (.DataTypeId And &H1E0) <> 0 Then Return NodeId
            NodeId = .ParentId
        End With
        Depth += 1
    Loop
    WorkLeft = -1
    Return 0
End Function

Sub PointerFlowIndexArithmetic(ByRef Arithmetic As PointerFlowArithmeticContext, _
    ByRef WorkLeft As LongInt)
    Arithmetic.Enabled = -1
    ReDim Arithmetic.Heads(0 To UBound(ContractNodes))
    ReDim Arithmetic.NextSites(0 To Schema27RowCount)
    ReDim Arithmetic.ExpressionRows(0 To Schema27RowCount)
    ReDim Arithmetic.Symbols(0 To Schema27RowCount)
    ReDim Arithmetic.Pending(0 To Schema27RowCount)
    Dim As LongInt CandidateRows(0 To Schema27RowCount)
    Dim As LongInt CandidateSymbols(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("E")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Dim As LongInt PointerExpressionId
        Dim As LongInt SymbolId = PointerFlowArithmeticSymbol(RowIndex, PointerExpressionId, WorkLeft)
        If SymbolId > 0 AndAlso PointerExpressionId > 0 AndAlso _
           PointerExpressionId <= Schema27RowCount Then
            If CandidateRows(PointerExpressionId) <> 0 Then WorkLeft = -1: Exit Sub
            CandidateRows(PointerExpressionId) = RowIndex
            CandidateSymbols(PointerExpressionId) = SymbolId
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        If Schema27Value(RowIndex, 1) = "node" AndAlso _
           Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt PointerExpressionId = Schema27Number(RowIndex, 4)
            If PointerExpressionId > 0 AndAlso PointerExpressionId <= Schema27RowCount AndAlso _
               CandidateRows(PointerExpressionId) > 0 Then
                Dim As LongInt NodeId = PointerFlowArithmeticNode(Schema27Number(RowIndex, 2), _
                    Schema27Value(CandidateRows(PointerExpressionId), 10), WorkLeft)
                If NodeId > 0 Then
                    Arithmetic.NextSites(RowIndex) = Arithmetic.Heads(NodeId)
                    Arithmetic.Heads(NodeId) = RowIndex
                    Arithmetic.ExpressionRows(RowIndex) = CandidateRows(PointerExpressionId)
                    Arithmetic.Symbols(RowIndex) = CandidateSymbols(PointerExpressionId)
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
End Sub

' An IIF condition jumps to its exported false-target. Its EV true/false arms
' name the source choice, while the lowered comparison names the actual jump.
' Accept only branches whose exact target is owned by an enclosing IIF. Other
' embedded jumps and assembly keep their phase opaque in the common CFG pass.
Sub PointerFlowConditionalBlocks(Blocks() As CompilerControlBlock, ByVal BlockCount As LongInt, _
    ByRef WorkLeft As LongInt)
    Dim As LongInt KnownBranches()
    Dim As UByte OpaqueNodes()
    ReDim KnownBranches(0 To BlockCount)
    ReDim OpaqueNodes(0 To BlockCount)
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        With ContractNodes(NodeId)
            Dim As LongInt Slot = Schema27Rows(Schema27Find("N", LTrim(Str(NodeId)))).WorkOrdinal
            If Slot > 0 AndAlso (.ClassId = 27 OrElse .ClassId = 28) Then OpaqueNodes(Slot) = 1
            If .BranchTargetId = 0 OrElse .ParentId = 0 Then Continue For
            If Slot = 0 OrElse Blocks(Slot).NodeRow = Schema27Find("N", LTrim(Str(NodeId))) Then Continue For
            Dim As LongInt AncestorId = .ParentId
            Dim As Integer Depth
            Do While AncestorId > 0
                WorkLeft -= 1: Depth += 1
                If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Exit Sub
                If ContractNodes(AncestorId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_IIF Then
                    If .BranchTargetId = ContractNodes(AncestorId).ConditionalFalseTargetId Then KnownBranches(Slot) += 1
                    Exit Do
                End If
                AncestorId = ContractNodes(AncestorId).ParentId
            Loop
        End With
    Next NodeId
    For Slot As LongInt = 1 To BlockCount
        If KnownBranches(Slot) > 0 AndAlso KnownBranches(Slot) = Blocks(Slot).EmbeddedFlows AndAlso _
           Blocks(Slot).EmbeddedTable = 0 AndAlso OpaqueNodes(Slot) = 0 Then Blocks(Slot).HasOpaqueFlow = 0
    Next Slot
End Sub

' -------------------------------------------------------------------------
' Evaluation order and conditional value alternatives
' -------------------------------------------------------------------------

Sub PointerFlowObserveArithmetic(ByVal NodeId As LongInt, ByVal SymbolId As LongInt, _
    ByVal State As Integer, ByVal Publish As Integer, _
    ByRef Arithmetic As PointerFlowArithmeticContext, ByRef WorkLeft As LongInt)
    If Arithmetic.Enabled = 0 Then Exit Sub
    Dim As LongInt ArithmeticSite = Arithmetic.Heads(NodeId)
    Do While ArithmeticSite > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        If Publish AndAlso Arithmetic.Symbols(ArithmeticSite) = SymbolId AndAlso _
           (State And POINTER_FLOW_NULL) <> 0 Then _
            Arithmetic.Pending(Arithmetic.ExpressionRows(ArithmeticSite)) = 1
        ArithmeticSite = Arithmetic.NextSites(ArithmeticSite)
    Loop
End Sub

Function PointerFlowEvaluate(ByVal NodeId As LongInt, ByVal SymbolId As LongInt, _
    ByVal Incoming As Integer, Heads() As LongInt, NextEdges() As LongInt, Findings() As UByte, _
    ByRef Arithmetic As PointerFlowArithmeticContext, _
    ByRef TrueStates As Integer, ByRef FalseStates As Integer, ByRef WorkLeft As LongInt, _
    ByVal Publish As Integer, ByVal Depth As Integer = 0) As Integer
    TrueStates = Incoming: FalseStates = Incoming
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse Incoming = 0 Then Return Incoming
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    Dim As Integer State = Incoming
    Dim As Integer ChildTrue, ChildFalse, LeftTrue, LeftFalse, RightTrue, RightFalse
    Dim As LongInt EdgeRow = Heads(NodeId)
    Dim As LongInt ChildId, ConditionId, TrueId, FalseId
    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_IIF Then
        Do While EdgeRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Return 0
            ChildId = Schema27Number(EdgeRow, 2)
            Select Case Schema27Value(EdgeRow, 4)
            Case "condition": ConditionId = ChildId
            Case "true": TrueId = ChildId
            Case "false": FalseId = ChildId
            End Select
            EdgeRow = NextEdges(EdgeRow)
        Loop
        State = PointerFlowEvaluate(ConditionId, SymbolId, State, Heads(), NextEdges(), Findings(), Arithmetic, _
            ChildTrue, ChildFalse, WorkLeft, Publish, Depth + 1)
        ' The accepted condition branches to the false arm. Do not treat its
        ' inverted machine comparison as the source condition's truth value.
        Dim As Integer TrueInput = State
        Dim As Integer FalseInput = State
        If ConditionId > 0 AndAlso ContractNodes(ConditionId).BranchTargetId > 0 AndAlso _
           ContractNodes(ConditionId).BranchTargetId = ContractNodes(NodeId).ConditionalFalseTargetId Then
            TrueInput = ChildFalse: FalseInput = ChildTrue
        End If
        Dim As Integer TrueOutput = PointerFlowEvaluate(TrueId, SymbolId, TrueInput, Heads(), NextEdges(), _
            Findings(), Arithmetic, LeftTrue, LeftFalse, WorkLeft, Publish, Depth + 1)
        Dim As Integer FalseOutput = PointerFlowEvaluate(FalseId, SymbolId, FalseInput, Heads(), NextEdges(), _
            Findings(), Arithmetic, RightTrue, RightFalse, WorkLeft, Publish, Depth + 1)
        TrueStates = LeftTrue Or RightTrue: FalseStates = LeftFalse Or RightFalse
        Return TrueOutput Or FalseOutput
    End If
    ' EV edges are emitted in load order, including RHS before destination
    ' addresses and selected call argument order. Syntactic child order is
    ' insufficient, especially for ARG chains and conditional expressions.
    Do While EdgeRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        ChildId = Schema27Number(EdgeRow, 2)
        State = PointerFlowEvaluate(ChildId, SymbolId, State, Heads(), NextEdges(), Findings(), Arithmetic, _
            ChildTrue, ChildFalse, WorkLeft, Publish, Depth + 1)
        If ChildId = ContractNodes(NodeId).LeftId Then LeftTrue = ChildTrue: LeftFalse = ChildFalse
        If ChildId = ContractNodes(NodeId).RightId Then RightTrue = ChildTrue: RightFalse = ChildFalse
        EdgeRow = NextEdges(EdgeRow)
    Loop
    PointerFlowObserveArithmetic NodeId, SymbolId, State, Publish, Arithmetic, WorkLeft
    If WorkLeft < 0 Then Return 0
    With ContractNodes(NodeId)
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_DEREF AndAlso PointerFlowPointeeBase(.LeftId, WorkLeft) = SymbolId Then
            If Publish AndAlso (State And &H11) <> 0 Then Findings(NodeId) Or= 1
            If Publish AndAlso (State And POINTER_FLOW_ALLOCATED_NULL) <> 0 Then Findings(NodeId) Or= 2
            State = (State And POINTER_FLOW_NONNULL) Or ((State And &H05) Shl 4) Or (State And &H50)
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN AndAlso PointerFlowVariable(.LeftId, WorkLeft) = SymbolId Then
            Dim As LongInt ValueId = MemorySemanticUnwrap(.RightId, WorkLeft)
            Dim As ULongInt Magnitude
            Dim As Integer NegativeValue
            If PointerFlowVariable(ValueId, WorkLeft) = SymbolId Then
                ' A direct self-assignment preserves the established state.
            ElseIf MemorySemanticCall(ValueId) = 1 OrElse MemorySizeReallocation(ValueId) Then
                State = POINTER_FLOW_ALLOCATED
            ElseIf MemorySizeInteger(ValueId, Magnitude, NegativeValue) Then
                State = IIf(Magnitude = 0, 1, 2)
            ElseIf ValueId > 0 AndAlso ContractNodes(ValueId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then
                State = 2
            Else
                State = POINTER_FLOW_UNKNOWN
            End If
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_MEM Then
            Dim As LongInt DestinationId = MemorySemanticUnwrap(.LeftId, WorkLeft)
            If DestinationId > 0 AndAlso ContractNodes(DestinationId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then
                If PointerFlowVariable(ContractNodes(DestinationId).LeftId, WorkLeft) = SymbolId Then
                    ' The pre-load MEMORY fill can become memset during load.
                    ' Its right operand carries the byte count when K bytes=0.
                    State = POINTER_FLOW_UNKNOWN
                    Dim As ULongInt Bytes
                    Dim As Integer NegativeValue
                    If .IsZeroFill AndAlso .FillByte = 0 Then
                        If .MemoryBytes = ContractSymbols(SymbolId).ElementBytes Then
                            State = 1
                        ElseIf MemorySizeInteger(.RightId, Bytes, NegativeValue) Then
                            If NegativeValue = 0 AndAlso Bytes = ContractSymbols(SymbolId).ElementBytes Then State = 1
                        End If
                    End If
                End If
            End If
        ElseIf MemoryRawOperation(NodeId) > 0 Then
            Dim As LongInt DestinationId = MemorySemanticUnwrap(MemorySizeArgument(NodeId, 0, WorkLeft), WorkLeft)
            If DestinationId > 0 AndAlso ContractNodes(DestinationId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then
                If PointerFlowVariable(ContractNodes(DestinationId).LeftId, WorkLeft) = SymbolId Then
                    ' Backends can initialize local pointer storage with a
                    ' runtime memset instead of ASSIGN. This address is an
                    ' observed write, not ownership escaping to an unknown API.
                    State = POINTER_FLOW_UNKNOWN
                    Dim As ULongInt Bytes
                    Dim As Integer NegativeValue
                    If MemoryRawOperation(NodeId) <= 2 AndAlso _
                       PointerFlowZero(MemorySizeArgument(NodeId, 1, WorkLeft), WorkLeft) AndAlso _
                       MemorySizeInteger(MemorySizeArgument(NodeId, 2, WorkLeft), Bytes, NegativeValue) Then
                        If NegativeValue = 0 AndAlso Bytes = ContractSymbols(SymbolId).ElementBytes Then State = 1
                    End If
                End If
            End If
        End If
        TrueStates = State: FalseStates = State
        Dim As Integer Guard = PointerFlowGuard(NodeId, SymbolId, WorkLeft)
        If Guard <> 0 Then
            If Publish AndAlso (State And POINTER_FLOW_PRIOR_READ) <> 0 Then Findings(NodeId) Or= 4
            TrueStates = State And IIf(Guard = 1, POINTER_FLOW_NULL, POINTER_FLOW_NONNULL)
            FalseStates = State And IIf(Guard = 1, POINTER_FLOW_NONNULL, POINTER_FLOW_NULL)
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_BOP AndAlso PointerFlowZero(.RightId, WorkLeft) AndAlso _
               (.OperatorText = "equal" OrElse .OperatorText = "not-equal") Then
            TrueStates = IIf(.OperatorText = "equal", LeftFalse, LeftTrue)
            FalseStates = IIf(.OperatorText = "equal", LeftTrue, LeftFalse)
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
            If PointerFlowVariable(.LeftId, WorkLeft) <> SymbolId Then TrueStates = RightTrue: FalseStates = RightFalse
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV Then
            TrueStates = LeftTrue: FalseStates = LeftFalse
        Else
            Dim As ULongInt Magnitude
            Dim As Integer NegativeValue
            If MemorySizeInteger(NodeId, Magnitude, NegativeValue) Then
                If Magnitude = 0 Then TrueStates = 0 Else FalseStates = 0
            End If
        End If
    End With
    Return State
End Function

' -------------------------------------------------------------------------
' Monotone graph propagation and atomic reporting
' -------------------------------------------------------------------------

Function PointerFlowPrepareArithmetic(ByRef RootPath As String, ByVal Requested As Integer, _
    ByRef Arithmetic As PointerFlowArithmeticContext, ByRef WorkLeft As LongInt) As Integer
    If Requested = 0 Then Return -1
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String ModuleKey = LTrim(Str(ModuleOrdinal))
        Dim As String OperandCapability = Schema27Value(Schema27Find("CAP", _
            ModuleKey, "source-operand-graph"), 3)
        If Schema27Value(Schema27Find("CAP", ModuleKey, "typed-source-expressions"), 3) <> "available" OrElse _
           (OperandCapability <> "available" AndAlso OperandCapability <> "partial") Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then
                RecordAnalysisFailure "fb-linter: pointer arithmetic observations are unavailable for " + RootPath
                Return 0
            End If
            Return -1
        End If
    Next ModuleOrdinal
    PointerFlowIndexArithmetic Arithmetic, WorkLeft
    If WorkLeft < 0 Then
        RecordAnalysisFailure "fb-linter: pointer arithmetic indexing work budget exceeded for " + RootPath
        Return 0
    End If
    Return -1
End Function

Sub PointerFlowIndexExecution(Blocks() As CompilerControlBlock, ByVal BlockCount As LongInt, _
    Heads() As LongInt, Tails() As LongInt, NextEdges() As LongInt, _
    FirstBlocks() As LongInt, NextBlocks() As LongInt, ByRef WorkLeft As LongInt)
    For Slot As LongInt = 1 To BlockCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Dim As LongInt PhaseRow = Blocks(Slot).PhaseRow
        NextBlocks(Slot) = FirstBlocks(PhaseRow): FirstBlocks(PhaseRow) = Slot
    Next Slot
    Dim As LongInt RowIndex = Schema27First("EV")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Dim As LongInt ParentId = Schema27Number(RowIndex, 1)
        If Heads(ParentId) = 0 Then Heads(ParentId) = RowIndex Else NextEdges(Tails(ParentId)) = RowIndex
        Tails(ParentId) = RowIndex
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
End Sub

Sub PointerFlowIndexCandidates(Candidate() As UByte, Unstable() As UByte, _
    SymbolPhases() As LongInt, ByRef WorkLeft As LongInt)
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
            Dim As LongInt SymbolId = PointerFlowVariable(NodeId, WorkLeft)
            If SymbolId > 0 Then
                Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
                If PhaseRow > 0 AndAlso Schema27Number(PhaseRow, 4) = 1 Then
                    Candidate(SymbolId) = 1: SymbolPhases(SymbolId) = PhaseRow
                End If
            End If
        ElseIf ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
            Dim As LongInt SymbolId = PointerFlowVariable(ContractNodes(NodeId).LeftId, WorkLeft)
            Dim As LongInt ValueId = MemorySemanticUnwrap(ContractNodes(NodeId).RightId, WorkLeft)
            If SymbolId > 0 AndAlso ValueId > 0 Then
                Dim As LongInt SourceId = PointerFlowVariable(ValueId, WorkLeft)
                If SourceId > 0 AndAlso SourceId <> SymbolId Then
                    ' Relational pointer state needs multi-symbol propagation.
                    Unstable(SymbolId) = 1
                ElseIf ContractNodes(ValueId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL AndAlso _
                       MemorySemanticCall(ValueId) = 0 AndAlso MemorySizeReallocation(ValueId) = 0 Then
                    Unstable(SymbolId) = 1
                ElseIf SourceId = 0 AndAlso (ContractNodes(ValueId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse _
                       ContractNodes(ValueId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_OFFSET OrElse _
                       ContractNodes(ValueId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_DEREF) Then
                    Unstable(SymbolId) = 1
                End If
            End If
        ElseIf ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then
            Dim As LongInt SymbolId = PointerFlowVariable(ContractNodes(NodeId).LeftId, WorkLeft)
            If SymbolId > 0 AndAlso PointerFlowAddressWrite(NodeId, WorkLeft) = 0 Then Unstable(SymbolId) = 1
        ElseIf ContractNodes(NodeId).ClassId = POINTER_FLOW_NODE_CLASS_ARGUMENT Then
            Dim As LongInt SymbolId = PointerFlowVariable(ContractNodes(NodeId).LeftId, WorkLeft)
            Dim As LongInt CallId = ContractNodes(NodeId).ParentId
            Do While CallId > 0 AndAlso ContractNodes(CallId).ClassId = POINTER_FLOW_NODE_CLASS_ARGUMENT
                WorkLeft -= 1
                If WorkLeft < 0 Then Exit Sub
                CallId = ContractNodes(CallId).ParentId
            Loop
            If SymbolId > 0 AndAlso MemorySemanticByValue(NodeId, CallId, WorkLeft) = 0 Then Unstable(SymbolId) = 1
        End If
    Next NodeId
End Sub

Sub PointerFlowIndexObserved(Observed() As UByte, _
    ByRef Arithmetic As PointerFlowArithmeticContext, ByRef WorkLeft As LongInt)
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Dim As LongInt SymbolId
        With ContractNodes(NodeId)
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_DEREF Then
                SymbolId = PointerFlowPointeeBase(.LeftId, WorkLeft)
                If SymbolId > 0 AndAlso SymbolId <= UBound(Observed) Then Observed(SymbolId) = 1
            ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_BOP AndAlso _
                   (.OperatorText = "equal" OrElse .OperatorText = "not-equal") Then
                If PointerFlowZero(.RightId, WorkLeft) Then _
                    SymbolId = PointerFlowVariable(.LeftId, WorkLeft)
                If SymbolId = 0 AndAlso PointerFlowZero(.LeftId, WorkLeft) Then _
                    SymbolId = PointerFlowVariable(.RightId, WorkLeft)
                If SymbolId > 0 AndAlso SymbolId <= UBound(Observed) Then Observed(SymbolId) = 1
            End If
        End With
    Next NodeId
    If Arithmetic.Enabled = 0 Then Exit Sub
    For Site As LongInt = 1 To UBound(Arithmetic.Symbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Dim As LongInt SymbolId = Arithmetic.Symbols(Site)
        If SymbolId > 0 AndAlso SymbolId <= UBound(Observed) Then Observed(SymbolId) = 1
    Next Site
End Sub

Sub PointerFlowAnalyzeSymbol(ByVal SymbolId As LongInt, ByVal PhaseRow As LongInt, _
    Blocks() As CompilerControlBlock, ByVal BlockCount As LongInt, _
    Heads() As LongInt, NextEdges() As LongInt, Findings() As UByte, _
    FirstBlocks() As LongInt, NextBlocks() As LongInt, Incoming() As UByte, _
    Queued() As UByte, Queue() As LongInt, ByRef Arithmetic As PointerFlowArithmeticContext, _
    ByRef WorkLeft As LongInt)
    Dim As LongInt EntryRow = Schema27Alias(Schema27Key("block-ordinal", _
        Schema27Value(PhaseRow, 1), "0"))
    If EntryRow = 0 Then Exit Sub
    Dim As LongInt EntrySlot = Schema27Rows(EntryRow).WorkOrdinal
    If EntrySlot = 0 Then Exit Sub
    Dim As LongInt Slot = FirstBlocks(PhaseRow)
    Do While Slot > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Incoming(Slot) = 0: Queued(Slot) = 0
        Slot = NextBlocks(Slot)
    Loop
    Incoming(EntrySlot) = POINTER_FLOW_UNKNOWN
    Dim As LongInt ReadIndex, WriteIndex = 1, QueueCount = 1
    Dim As LongInt TargetSlot, NodeId, EdgeRow
    Queue(0) = EntrySlot: Queued(EntrySlot) = 1
    Dim As Integer State, TrueStates, FalseStates, EdgeState, Joined
    Do While QueueCount > 0 AndAlso WorkLeft >= 0
        Slot = Queue(ReadIndex): ReadIndex = (ReadIndex + 1) Mod (BlockCount + 1)
        QueueCount -= 1: Queued(Slot) = 0
        NodeId = Schema27Number(Blocks(Slot).NodeRow, 1)
        State = PointerFlowEvaluate(NodeId, SymbolId, Incoming(Slot), Heads(), NextEdges(), Findings(), _
            Arithmetic, TrueStates, FalseStates, WorkLeft, 0)
        If Blocks(Slot).Terminates Then Continue Do
        EdgeRow = Blocks(Slot).FirstEdge
        Do While EdgeRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit Do
            TargetSlot = Schema27Rows(EdgeRow).WorkValue
            EdgeState = State
            If ContractNodes(NodeId).BranchTargetId > 0 Then
                If Schema27Value(EdgeRow, 4) = "conditional-label" Then EdgeState = TrueStates
                If Schema27Value(EdgeRow, 4) = "fallthrough" Then EdgeState = FalseStates
            End If
            If TargetSlot > 0 Then
                Joined = Incoming(TargetSlot) Or EdgeState
                If Joined <> Incoming(TargetSlot) Then
                    Incoming(TargetSlot) = Joined
                    If Queued(TargetSlot) = 0 Then
                        If QueueCount > BlockCount Then WorkLeft = -1: Exit Do
                        Queue(WriteIndex) = TargetSlot
                        WriteIndex = (WriteIndex + 1) Mod (BlockCount + 1)
                        QueueCount += 1: Queued(TargetSlot) = 1
                    End If
                End If
            End If
            EdgeRow = Schema27Rows(EdgeRow).WorkCount
        Loop
    Loop
    If WorkLeft < 0 Then Exit Sub
    Slot = FirstBlocks(PhaseRow)
    Do While Slot > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        If Incoming(Slot) <> 0 Then
            NodeId = Schema27Number(Blocks(Slot).NodeRow, 1)
            State = PointerFlowEvaluate(NodeId, SymbolId, Incoming(Slot), Heads(), NextEdges(), Findings(), _
                Arithmetic, TrueStates, FalseStates, WorkLeft, -1)
        End If
        Slot = NextBlocks(Slot)
    Loop
End Sub

Sub PointerFlowAnalyzeCandidates(Candidate() As UByte, Observed() As UByte, Unstable() As UByte, _
    SymbolPhases() As LongInt, UnknownPhases() As UByte, Blocks() As CompilerControlBlock, _
    ByVal BlockCount As LongInt, Heads() As LongInt, NextEdges() As LongInt, _
    Findings() As UByte, FirstBlocks() As LongInt, NextBlocks() As LongInt, _
    Incoming() As UByte, Queued() As UByte, Queue() As LongInt, _
    ByRef Arithmetic As PointerFlowArithmeticContext, ByRef WorkLeft As LongInt)
    For SymbolId As LongInt = 1 To UBound(Candidate)
        If WorkLeft < 0 Then Exit Sub
        If Candidate(SymbolId) = 0 OrElse Observed(SymbolId) = 0 OrElse _
           Unstable(SymbolId) <> 0 Then Continue For
        Dim As LongInt PhaseRow = SymbolPhases(SymbolId)
        If PhaseRow = 0 OrElse UnknownPhases(PhaseRow) Then Continue For
        PointerFlowAnalyzeSymbol SymbolId, PhaseRow, Blocks(), BlockCount, Heads(), NextEdges(), _
            Findings(), FirstBlocks(), NextBlocks(), Incoming(), Queued(), Queue(), Arithmetic, WorkLeft
    Next SymbolId
End Sub

Sub PointerFlowPublish(ByRef RootPath As String, Findings() As UByte, _
    ByRef Arithmetic As PointerFlowArithmeticContext)
    For NodeId As LongInt = 1 To UBound(Findings)
        If Findings(NodeId) And 1 Then MemorySemanticReport RootPath, NodeId, "FBL-PTR-001", _
            "compiler control flow permits a null local pointer value at this dereference.", "ptr"
        If Findings(NodeId) And 2 Then
            MemorySemanticReport RootPath, NodeId, "FBL-PTR-002", _
                "compiler control flow permits a null raw allocation result at this dereference.", "ptr"
            If Options.EnableStrict Then MemorySemanticReport RootPath, NodeId, "FBL800", _
                "compiler-selected raw allocation result is used before control flow establishes a non-null value."
        End If
        If Findings(NodeId) And 4 Then MemorySemanticReport RootPath, NodeId, "FBL-PTR-003", _
            "compiler control flow reaches this null check after an unsafe dereference of the same value.", "ptr"
    Next NodeId
    If Arithmetic.Enabled = 0 Then Exit Sub
    Dim As LongInt RowIndex = Schema27First("E")
    Do While RowIndex > 0
        If Arithmetic.Pending(RowIndex) Then NumericSemanticReport RootPath, RowIndex, -1, _
            "FBL-PTR-035", "compiler control flow permits pointer arithmetic with a null local base and a nonzero or unknown offset; no valid array element can be addressed.", "ptr"
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
End Sub

Function PreparePointerFlowChecks(ByRef RootPath As String, Findings() As UByte, _
    ByRef Arithmetic As PointerFlowArithmeticContext, ByRef Ready As Integer) As Integer
    Ready = 0
    If Options.SemanticAnalysis = 0 OrElse Schema27CurrentProducerAvailable() = 0 OrElse _
       ContractFactsComplete = 0 Then Return -1
    Dim As Integer CheckArithmetic = RuleIsEnabled("FBL-PTR-035", "ptr")
    If RuleIsEnabled("FBL-PTR-001", "ptr") = 0 AndAlso RuleIsEnabled("FBL-PTR-002", "ptr") = 0 AndAlso _
       RuleIsEnabled("FBL-PTR-003", "ptr") = 0 AndAlso RuleIsEnabled("FBL800", "memory") = 0 AndAlso _
       CheckArithmetic = 0 Then Return -1
    Dim As CompilerControlBlock Blocks()
    Dim As LongInt BlockCount, WorkLeft
    Dim As String FailureText
    If IndexCompilerControlFlow(Blocks(), BlockCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Return 0
    End If
    PointerFlowConditionalBlocks Blocks(), BlockCount, WorkLeft
    Dim As LongInt Reachable()
    Dim As UByte UnknownPhases(), NoReturnProcedures()
    If ApplyCompilerNoReturnCalls(Blocks(), BlockCount, Reachable(), UnknownPhases(), _
       NoReturnProcedures(), WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: pointer control-flow work budget exceeded for " + RootPath
        Return 0
    End If
    Dim As LongInt Heads(), Tails(), NextEdges(), Queue()
    Dim As LongInt SymbolPhases(), FirstBlocks(), NextBlocks()
    Dim As UByte Unstable(), Candidate(), Observed(), Incoming(), Queued()
    ReDim Heads(0 To UBound(ContractNodes)): ReDim Tails(0 To UBound(ContractNodes))
    ReDim NextEdges(0 To Schema27RowCount): ReDim Findings(0 To UBound(ContractNodes))
    ReDim Unstable(0 To UBound(ContractSymbols)): ReDim Candidate(0 To UBound(ContractSymbols))
    ReDim Observed(0 To UBound(ContractSymbols))
    ReDim SymbolPhases(0 To UBound(ContractSymbols))
    ReDim FirstBlocks(0 To Schema27RowCount): ReDim NextBlocks(0 To BlockCount)
    ReDim Incoming(0 To BlockCount): ReDim Queued(0 To BlockCount): ReDim Queue(0 To BlockCount)
    WorkLeft = MEMORY_SEMANTIC_WORK_LIMIT
    If PointerFlowPrepareArithmetic(RootPath, CheckArithmetic, Arithmetic, WorkLeft) = 0 Then Return 0
    PointerFlowIndexExecution Blocks(), BlockCount, Heads(), Tails(), NextEdges(), _
        FirstBlocks(), NextBlocks(), WorkLeft
    PointerFlowIndexCandidates Candidate(), Unstable(), SymbolPhases(), WorkLeft
    PointerFlowIndexObserved Observed(), Arithmetic, WorkLeft
    PointerFlowAnalyzeCandidates Candidate(), Observed(), Unstable(), SymbolPhases(), UnknownPhases(), _
        Blocks(), BlockCount, Heads(), NextEdges(), Findings(), FirstBlocks(), NextBlocks(), _
        Incoming(), Queued(), Queue(), Arithmetic, WorkLeft
    If WorkLeft < 0 Then
        RecordAnalysisFailure "fb-linter: pointer value-flow work budget exceeded for " + RootPath
        Return 0
    End If
    Ready = -1
    Return -1
End Function

#EndIf
' end of fb_linter_pointer_flow_rules.bi
