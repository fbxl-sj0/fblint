' Project: fb-linter POSIX confinement checks
' File: fb_linter_chroot.bi
' Purpose: Detect an ordinary call after successful chroot without chdir("/").
' Responsibilities: Resolve exact C APIs, preserve return paths and report calls.
' This file intentionally does NOT infer API identity from source spellings or
' assume that a folded path value was written as a string literal.
'
' LLVM's unix.Chroot checker models chroot as two possible outcomes. A
' successful call leaves the process in ROOT_CHANGED until an exact literal
' chdir("/") is evaluated. Other chdir calls do not warn and do not complete
' the jail. The next other function call on that path is the report site.
#Ifndef FB_LINTER_CHROOT_BI
#Define FB_LINTER_CHROOT_BI
#Include Once "fb_linter_semantic_native_calls.bi"
#Include Once "fb_linter_semantic_flow_graph.bi"
#Include Once "fb_linter_semantic_if_conditions.bi"
#Include Once "fb_linter_semantic_literal_inputs.bi"

Const CHROOT_RULE_ID As String = "FBL-SEC-034"
Const CHROOT_WORK_LIMIT As LongInt = 64 * 1000000
Const CHROOT_STATE_LIMIT As LongInt = 524288
Const CHROOT_EVALUATION_DEPTH_LIMIT As Integer = 256
Const CHROOT_MACRO_DEPTH_LIMIT As Integer = 64

Const CHROOT_CALL_OTHER As UByte = 1
Const CHROOT_CALL_START As UByte = 2
Const CHROOT_CALL_DIRECTORY As UByte = 3
Const CHROOT_CALL_ROOT_DIRECTORY As UByte = 4

Type ChrootFinding
    Path As String
    LineNumber As LongInt
    ColumnNumber As LongInt
End Type

Type ChrootContext
    EvaluationHeads(Any) As LongInt
    NextEvaluationEdges(Any) As LongInt
    ActiveEvaluation(Any) As UByte
    NodeCallSlots(Any) As LongInt
    RootFirstEvents(Any) As LongInt
    RootLastEvents(Any) As LongInt
    EventNext(Any) As LongInt
    CallKinds(Any) As UByte
    CallLocations(Any) As LongInt
    ResultSymbols(Any) As LongInt
    CallExpressions(Any) As LongInt
    RootOrigins(Any) As LongInt
    OriginSymbols(Any) As LongInt
    OriginExpressions(Any) As LongInt
    OriginCount As LongInt
End Type

' -------------------------------------------------------------------------
' Exact calls, source sites and literal arguments
' -------------------------------------------------------------------------

Private Function ChrootSignature(ByVal ProcedureId As LongInt) As Integer
    Dim As String ProcedureText = LTrim(Str(ProcedureId))
    Dim As LongInt ProcedureRow = Schema27Find("F", ProcedureText)
    Dim As LongInt ResultType = Schema27Find( _
        "NT", "symbol", ProcedureText, "value")
    If ProcedureRow = 0 OrElse ResultType = 0 OrElse _
       Schema27Value(ProcedureRow, 2) <> "function" OrElse _
       Schema27Number(ProcedureRow, 4) <> 1 OrElse _
       Schema27Find("G", ProcedureText, "-1") <> 0 OrElse _
       Schema27Number(ResultType, 5) <> 0 OrElse _
       Schema27Number(ResultType, 6) <> 0 OrElse _
       Schema27Number(ResultType, 9) <> 4 OrElse _
       Schema20Choice(Schema27Value(ResultType, 4), _
           "|long|integer|") = 0 Then Return 0
    Return SemanticCallFormal(ProcedureId, 0, "char")
End Function

Private Function ChrootResultSymbol(ByRef Calls As SemanticCallIndex, _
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
           (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) = 0 Then _
            Return 0
    End With
    Return SymbolId
End Function

Private Function ChrootMacroReference(ByVal NodeId As LongInt, _
    ByVal SymbolId As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As LongInt
    Dim As String NodeText = LTrim(Str(NodeId))
    Dim As String StatementText = Schema27Value( _
        Schema27Find("OWN", "node", NodeText), 3)
    If Len(StatementText) = 0 Then Return 0
    Dim As LongInt StartRow = Schema27Find( _
        "MR", "statement", StatementText, "start")
    If StartRow = 0 Then Return 0
    Dim As LongInt EndRow = Schema27Find( _
        "MR", "statement", StatementText, "end")
    Dim As LongInt MacroId = Schema27Number(StartRow, 3)
    If EndRow = 0 OrElse MacroId < 1 OrElse _
       Schema27Number(EndRow, 3) <> MacroId OrElse _
       Schema27Find("MI", LTrim(Str(MacroId))) = 0 Then
        FailureText = "chroot macro statement relation is incomplete"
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
        FailureText = "chroot macro call relation is unavailable"
        Return -1
    End If
    Return MacroId
End Function

Private Function ChrootCallLocation(ByRef Calls As SemanticCallIndex, _
    ByVal Slot As LongInt, ByVal BindingId As LongInt, _
    ByVal MacroId As LongInt, ByRef LocationRow As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    LocationRow = 0
    If Calls.Nodes(Slot).ExpressionId = 0 Then
        Dim As String NodeText = Schema27Value(Calls.Nodes(Slot).RowIndex, 1)
        Dim As String StatementText = Schema27Value( _
            Schema27Find("OWN", "node", NodeText), 3)
        If BindingId < 1 AndAlso MacroId > 0 Then
            Dim As String MacroText = LTrim(Str(MacroId))
            For Depth As Integer = 0 To CHROOT_MACRO_DEPTH_LIMIT - 1
                WorkLeft -= 1
                If WorkLeft < 0 Then Return 0
                Dim As LongInt MacroRow = Schema27Find("MI", MacroText)
                If MacroRow = 0 OrElse _
                   Schema27Value(MacroRow, 7) <> "normal" Then Exit For
                LocationRow = Schema27Find( _
                    "LOC", "macro-attempt", MacroText, "invocation")
                If LocationRow > 0 AndAlso _
                   Schema27Value(LocationRow, 11) = "mapped" Then Return -1
                MacroText = Schema27Value(MacroRow, 2)
                If MacroText = "0" Then Exit For
            Next Depth
            FailureText = "chroot macro call has no physical invocation"
            Return 0
        End If
        Dim As String BindingText = LTrim(Str(BindingId))
        If BindingId < 1 OrElse Len(StatementText) = 0 OrElse _
           Schema27Value(Schema27Find( _
               "OWN", "binding", BindingText), 3) <> StatementText Then
            FailureText = "chroot statement call binding is unavailable"
            Return 0
        End If
        Dim As LongInt StatementLocation = Schema27Find( _
            "LOC", "statement", StatementText, "range")
        Dim As LongInt BindingLocation = Schema27Find( _
            "LOC", "binding", BindingText, "range")
        If Schema27Value(StatementLocation, 11) <> "mapped" OrElse _
           Schema27Value(BindingLocation, 11) <> "mapped" OrElse _
           Schema27Value(BindingLocation, 4) <> _
               Schema27Value(StatementLocation, 4) OrElse _
           Schema27Number(BindingLocation, 9) < _
               Schema27Number(StatementLocation, 9) OrElse _
           Schema27Number(BindingLocation, 10) > _
               Schema27Number(StatementLocation, 10) Then
            FailureText = "chroot statement call location is unavailable"
            Return 0
        End If
        LocationRow = BindingLocation
        Return -1
    End If
    If SemanticCallMappedTargetLocation(Calls, Slot, LocationRow, _
       WorkLeft, FailureText) = 0 Then Return 0
    If LocationRow = 0 Then
        Dim As SemanticExpressionFact Fact
        Dim As SemanticExpressionOrigin Origin
        If SemanticExpressionRead(Calls.Nodes(Slot).ExpressionId, Fact) = 0 OrElse _
           SemanticExpressionGetOrigin(Fact, Origin, WorkLeft) = 0 Then
            FailureText = "chroot call origin is unavailable": Return 0
        End If
        LocationRow = Origin.LocationRow
    End If
    If LocationRow = 0 OrElse _
       Schema27Value(LocationRow, 11) <> "mapped" Then
        FailureText = "chroot call has no mapped source location": Return 0
    End If
    Return -1
End Function

Private Function ChrootRootLiteral(ByRef Calls As SemanticCallIndex, _
    ByVal Slot As LongInt, LiteralExpressions() As UByte, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt ArgumentSlot
    Dim As SemanticExpressionFact Current, Previous
    If SemanticCallArgument(Calls, Slot, 0, ArgumentSlot, Current, _
       WorkLeft, FailureText) = 0 Then Return 0
    For Depth As Integer = 0 To CHROOT_EVALUATION_DEPTH_LIMIT - 1
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Current.Identity > 0 AndAlso _
           Current.Identity <= UBound(LiteralExpressions) AndAlso _
           LiteralExpressions(Current.Identity) Then
            Dim As LongInt ValueRow = NumericSemanticValue(Current.RowIndex)
            Return (Schema27Value(ValueRow, 3) = "bytes" AndAlso _
                Schema27Value(ValueRow, 4) = "2F")
        End If
        If SemanticExpressionPredecessor(Current, Previous) = 0 OrElse _
           Previous.Identity < 1 OrElse _
           Previous.Identity >= Current.Identity Then Return 0
        Current = Previous
    Next Depth
    FailureText = "chroot literal provenance depth exceeded"
    Return 0
End Function

' -------------------------------------------------------------------------
' Native evaluation and call-event indexes
' -------------------------------------------------------------------------

Private Function ChrootIndexEvaluation(ByRef Context As ChrootContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim Context.EvaluationHeads(0 To UBound(ContractNodes))
    ReDim Context.NextEvaluationEdges(0 To Schema27RowCount)
    ReDim Context.ActiveEvaluation(0 To UBound(ContractNodes))
    Dim As LongInt Tails(), LastOrdinals()
    ReDim Tails(0 To UBound(ContractNodes))
    ReDim LastOrdinals(0 To UBound(ContractNodes))
    For Slot As LongInt = 0 To UBound(LastOrdinals)
        LastOrdinals(Slot) = -1
    Next Slot
    Dim As LongInt RowIndex = Schema27First("EV")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt ParentId = Schema27Number(RowIndex, 1)
        Dim As LongInt ChildId = Schema27Number(RowIndex, 2)
        Dim As LongInt Ordinal = Schema27Number(RowIndex, 3)
        If ParentId < 1 OrElse ParentId > UBound(ContractNodes) OrElse _
           ChildId < 1 OrElse ChildId > UBound(ContractNodes) Then
            FailureText = "chroot evaluation order is incomplete": Return 0
        End If
        Dim As String RoleText = Schema27Value(RowIndex, 4)
        If ContractNodes(ParentId).ClassId = _
           FBLINT_SEMANTIC_NODE_CLASS_IIF Then
            Dim As Integer ExpectedOrdinal = -1
            Select Case RoleText
            Case "condition": ExpectedOrdinal = 0
            Case "true", "false": ExpectedOrdinal = 1
            Case "result": ExpectedOrdinal = 2
            End Select
            If Ordinal <> ExpectedOrdinal OrElse _
               Ordinal < LastOrdinals(ParentId) Then
                FailureText = "chroot IIf evaluation order is incomplete"
                Return 0
            End If
        ElseIf Ordinal <> LastOrdinals(ParentId) + 1 AndAlso Not( _
               ContractNodes(ParentId).ClassId = _
                   FBLINT_SEMANTIC_NODE_CLASS_CALL AndAlso _
               ContractNodes(ParentId).CallKind = "indirect" AndAlso _
               RoleText = "call-target" AndAlso _
               Ordinal > LastOrdinals(ParentId)) Then
            FailureText = "chroot evaluation order is incomplete": Return 0
        End If
        LastOrdinals(ParentId) = Ordinal
        If Context.EvaluationHeads(ParentId) = 0 Then
            Context.EvaluationHeads(ParentId) = RowIndex
        Else
            Context.NextEvaluationEdges(Tails(ParentId)) = RowIndex
        End If
        Tails(ParentId) = RowIndex
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Private Function ChrootEvaluationChangesState(ByVal NodeId As LongInt, _
    ByVal RootId As LongInt, ByRef Context As ChrootContext, _
    ByRef ChangesState As Integer, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String, ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > CHROOT_EVALUATION_DEPTH_LIMIT Then
        FailureText = "chroot conditional evaluation budget exceeded"
        Return 0
    End If
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse _
       ContractNodes(NodeId).RootId <> RootId Then
        FailureText = "chroot conditional evaluation identity is incomplete"
        Return 0
    End If
    Dim As LongInt CallSlot = Context.NodeCallSlots(NodeId)
    If CallSlot > 0 AndAlso _
       Context.CallKinds(CallSlot) <> CHROOT_CALL_OTHER Then
        ChangesState = -1
        Return -1
    End If
    Dim As LongInt EdgeRow = Context.EvaluationHeads(NodeId)
    Do While EdgeRow > 0
        If ChrootEvaluationChangesState(Schema27Number(EdgeRow, 2), RootId, _
           Context, ChangesState, WorkLeft, FailureText, Depth + 1) = 0 Then _
            Return 0
        If ChangesState Then Return -1
        EdgeRow = Context.NextEvaluationEdges(EdgeRow)
    Loop
    Return -1
End Function

Private Function ChrootAppendEvaluation(ByVal NodeId As LongInt, _
    ByVal RootId As LongInt, ByRef Context As ChrootContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String, _
    ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > CHROOT_EVALUATION_DEPTH_LIMIT Then
        FailureText = "chroot evaluation budget exceeded": Return 0
    End If
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse _
       ContractNodes(NodeId).RootId <> RootId Then
        FailureText = "chroot evaluation identity is incomplete": Return 0
    End If
    If Context.ActiveEvaluation(NodeId) Then
        FailureText = "chroot evaluation graph is cyclic": Return 0
    End If
    Context.ActiveEvaluation(NodeId) = 1
    Dim As LongInt EdgeRow = Context.EvaluationHeads(NodeId)
    Do While EdgeRow > 0
        Dim As String RoleText = Schema27Value(EdgeRow, 4)
        If RoleText = "true" OrElse RoleText = "false" Then
            ' Both IIf arms are possible unless the compiler proves its
            ' condition. Ordinary calls can be staged from both arms because
            ' they do not change checker state. A chroot or chdir in an arm
            ' needs an expression-path split, so refuse rather than flatten it.
            Dim As Integer ChangesState
            If ChrootEvaluationChangesState(Schema27Number(EdgeRow, 2), _
               RootId, Context, ChangesState, WorkLeft, FailureText) = 0 Then
                Context.ActiveEvaluation(NodeId) = 0: Return 0
            End If
            If ChangesState Then
                FailureText = _
                    "state-changing chroot call in a conditional expression is unsupported"
                Context.ActiveEvaluation(NodeId) = 0: Return 0
            End If
        End If
        If ChrootAppendEvaluation(Schema27Number(EdgeRow, 2), RootId, _
           Context, WorkLeft, FailureText, Depth + 1) = 0 Then
            Context.ActiveEvaluation(NodeId) = 0: Return 0
        End If
        EdgeRow = Context.NextEvaluationEdges(EdgeRow)
    Loop
    Dim As LongInt CallSlot = Context.NodeCallSlots(NodeId)
    If CallSlot > 0 Then
        If Context.RootFirstEvents(RootId) = 0 Then
            Context.RootFirstEvents(RootId) = CallSlot
        Else
            Context.EventNext(Context.RootLastEvents(RootId)) = CallSlot
        End If
        Context.RootLastEvents(RootId) = CallSlot
    End If
    Context.ActiveEvaluation(NodeId) = 0
    Return -1
End Function

Private Function ChrootIndexCalls(ByRef Calls As SemanticCallIndex, _
    LiteralExpressions() As UByte, ByRef Context As ChrootContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim Context.NodeCallSlots(0 To UBound(ContractNodes))
    ReDim Context.RootFirstEvents(0 To UBound(ContractNodes))
    ReDim Context.RootLastEvents(0 To UBound(ContractNodes))
    ReDim Context.EventNext(0 To Calls.NodeCount)
    ReDim Context.CallKinds(0 To Calls.NodeCount)
    ReDim Context.CallLocations(0 To Calls.NodeCount)
    ReDim Context.ResultSymbols(0 To Calls.NodeCount)
    ReDim Context.CallExpressions(0 To Calls.NodeCount)
    ReDim Context.RootOrigins(0 To UBound(ContractNodes))
    ReDim Context.OriginSymbols(0 To Calls.NodeCount)
    ReDim Context.OriginExpressions(0 To Calls.NodeCount)
    Dim As LongInt NodeBindings()
    ReDim NodeBindings(0 To UBound(ContractNodes))
    Dim As LongInt LinkRow = Schema27First("H")
    Do While LinkRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema27Value(LinkRow, 1) = "node" AndAlso _
           Schema27Value(LinkRow, 3) = "binding" AndAlso _
           Schema27Value(LinkRow, 5) = "source-binding" Then
            Dim As LongInt NodeId = Schema27Number(LinkRow, 2)
            Dim As LongInt BindingId = Schema27Number(LinkRow, 4)
            If NodeId < 1 OrElse NodeId > UBound(NodeBindings) OrElse _
               BindingId < 1 OrElse BindingId > Schema27Count("B") Then
                FailureText = "chroot source binding is out of range": Return 0
            End If
            If NodeBindings(NodeId) <> 0 AndAlso _
               NodeBindings(NodeId) <> BindingId Then
                FailureText = "chroot source binding is ambiguous": Return 0
            End If
            NodeBindings(NodeId) = BindingId
        End If
        LinkRow = Schema27Rows(LinkRow).NextTag
    Loop
    For Slot As LongInt = 1 To Calls.NodeCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Calls.Nodes(Slot).SourceAmbiguous Then Continue For
        Dim As LongInt NodeId = Schema27Number(Calls.Nodes(Slot).RowIndex, 1)
        If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then
            FailureText = "chroot call identity is out of range": Return 0
        End If
        If ContractNodes(NodeId).ClassId <> _
           FBLINT_SEMANTIC_NODE_CLASS_CALL Then Continue For
        If Calls.Nodes(Slot).ExpressionId > 0 Then
            Dim As SemanticExpressionFact Fact
            If SemanticExpressionRead(Calls.Nodes(Slot).ExpressionId, Fact) = 0 OrElse _
               Fact.ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL OrElse _
               Fact.SymbolId <> ContractNodes(NodeId).SymbolId Then Continue For
        ElseIf NodeBindings(NodeId) = 0 Then
            Dim As LongInt CalleeSlot = Calls.Nodes(Slot).LeftSlot
            If CalleeSlot >= 1 AndAlso CalleeSlot <= Calls.NodeCount Then
                Dim As LongInt CalleeNode = Schema27Number( _
                    Calls.Nodes(CalleeSlot).RowIndex, 1)
                If CalleeNode >= 1 AndAlso _
                   CalleeNode <= UBound(NodeBindings) AndAlso _
                   NodeBindings(CalleeNode) > 0 AndAlso _
                   Schema27Value(Schema27Find( _
                       "OWN", "node", LTrim(Str(CalleeNode))), 3) = _
                   Schema27Value(Schema27Find( _
                       "OWN", "node", LTrim(Str(NodeId))), 3) Then _
                    NodeBindings(NodeId) = NodeBindings(CalleeNode)
            End If
        End If
        Dim As LongInt MacroId
        If Calls.Nodes(Slot).ExpressionId = 0 AndAlso _
           NodeBindings(NodeId) = 0 Then
            MacroId = ChrootMacroReference(NodeId, _
                ContractNodes(NodeId).SymbolId, WorkLeft, FailureText)
            If MacroId < 0 OrElse WorkLeft < 0 Then Return 0
            If MacroId = 0 Then Continue For
        End If
        Dim As String AliasText = SemanticCallExternalAlias( _
            Calls, Slot, WorkLeft, FailureText, -1)
        If WorkLeft < 0 OrElse Len(FailureText) Then Return 0
        Dim As UByte KindValue = CHROOT_CALL_OTHER
        If (AliasText = "chroot" OrElse AliasText = "chdir") AndAlso _
           ChrootSignature(ContractNodes(NodeId).SymbolId) Then
            If AliasText = "chroot" Then
                KindValue = CHROOT_CALL_START
            ElseIf ChrootRootLiteral(Calls, Slot, LiteralExpressions(), _
               WorkLeft, FailureText) Then
                KindValue = CHROOT_CALL_ROOT_DIRECTORY
            Else
                KindValue = CHROOT_CALL_DIRECTORY
            End If
        End If
        If Len(FailureText) OrElse WorkLeft < 0 Then Return 0
        If ChrootCallLocation(Calls, Slot, NodeBindings(NodeId), MacroId, _
           Context.CallLocations(Slot), WorkLeft, FailureText) = 0 Then Return 0
        Context.NodeCallSlots(NodeId) = Slot
        Context.CallKinds(Slot) = KindValue
        Context.CallExpressions(Slot) = Calls.Nodes(Slot).ExpressionId
        If KindValue = CHROOT_CALL_START Then
            Context.OriginCount += 1
            Dim As LongInt RootId = ContractNodes(NodeId).RootId
            If RootId < 1 OrElse RootId > UBound(Context.RootOrigins) Then
                FailureText = "chroot call root is unavailable": Return 0
            End If
            If Context.RootOrigins(RootId) <> 0 Then
                FailureText = "multiple chroot calls share one evaluation root"
                Return 0
            End If
            Context.RootOrigins(RootId) = Context.OriginCount
            Context.OriginSymbols(Context.OriginCount) = _
                ChrootResultSymbol(Calls, Slot)
            Context.OriginExpressions(Context.OriginCount) = _
                Calls.Nodes(Slot).ExpressionId
        End If
    Next Slot
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If ContractNodes(NodeId).RootId = NodeId Then
            If ChrootAppendEvaluation(NodeId, NodeId, Context, WorkLeft, _
               FailureText) = 0 Then Return 0
        End If
    Next NodeId
    Return -1
End Function

' -------------------------------------------------------------------------
' Return-result routing and invalidation
' -------------------------------------------------------------------------

Private Function ChrootBoundSymbol(ByRef Fact As SemanticExpressionFact, _
    ByRef WorkLeft As LongInt) As LongInt
    Dim As SemanticExpressionFact Atom
    If SemanticExpressionUngroup(Fact, Atom, WorkLeft) = 0 OrElse _
       Atom.OperatorRow <> 0 OrElse _
       SemanticExpressionIsInteger(Atom) = 0 Then Return 0
    Dim As LongInt PropertyRow = Schema27Find( _
        "K", "expression", LTrim(Str(Atom.Identity)), "bound-value-symbol")
    Dim As LongInt SymbolId = Schema27Number(PropertyRow, 4)
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) OrElse _
       SemanticSourceNameSymbol(SymbolId) <> SymbolId Then Return 0
    Return SymbolId
End Function

Private Function ChrootZeroRelation(ByRef OperatorText As String, _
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

Private Function ChrootConditionAtom(ByRef Fact As SemanticExpressionFact, _
    ByRef SymbolId As LongInt, ByRef CallExpression As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As SemanticExpressionFact Atom
    If SemanticExpressionUngroup(Fact, Atom, WorkLeft) = 0 Then Return 0
    SymbolId = ChrootBoundSymbol(Atom, WorkLeft)
    If SymbolId > 0 Then Return -1
    If Atom.ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL AndAlso _
       Atom.Identity > 0 Then
        CallExpression = Atom.Identity: Return -1
    End If
    Return 0
End Function

Private Function ChrootCondition(ByVal ExpressionRow As LongInt, _
    ByRef SymbolId As LongInt, ByRef CallExpression As LongInt, _
    ByRef ZeroIsTrue As Integer, ByRef WorkLeft As LongInt) As Integer
    SymbolId = 0: CallExpression = 0: ZeroIsTrue = 0
    Dim As SemanticExpressionFact Fact, SourceFact
    If SemanticExpressionRead(Schema27Number(ExpressionRow, 1), Fact) = 0 OrElse _
       SemanticExpressionUngroup(Fact, SourceFact, WorkLeft) = 0 Then Return 0
    If ChrootConditionAtom(SourceFact, SymbolId, CallExpression, _
       WorkLeft) Then Return -1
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
    ChrootConditionAtom LeftAtom, LeftSymbol, LeftCall, WorkLeft
    ChrootConditionAtom RightAtom, RightSymbol, RightCall, WorkLeft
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
    ZeroIsTrue = ChrootZeroRelation(OperatorText, VariableOnLeft, _
        Magnitude, NegativeValue)
    Return -1
End Function

Private Function ChrootIndexConditions(ConditionSymbols() As LongInt, _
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
        FailureText = "chroot result conditions are incomplete": Return 0
    End If
    For Slot As LongInt = 1 To InputCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt StatementRow = Inputs(Slot).StatementRow
        Dim As LongInt SymbolId, CallExpression
        Dim As Integer ZeroIsTrue
        If StatementRow < 1 OrElse StatementRow > Schema27RowCount Then
            FailureText = "chroot condition statement is out of range": Return 0
        End If
        If ChrootCondition(Inputs(Slot).ExpressionRow, SymbolId, _
           CallExpression, ZeroIsTrue, WorkLeft) Then
            ConditionKnown(StatementRow) = 1
            ConditionSymbols(StatementRow) = SymbolId
            ConditionCalls(StatementRow) = CallExpression
            ZeroTruth(StatementRow) = IIf(ZeroIsTrue, 1, 0)
        End If
    Next Slot
    Return -1
End Function

Private Function ChrootWrittenSymbol(ByVal NodeId As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    NodeId = MemorySemanticUnwrap(NodeId, WorkLeft)
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse _
           .ByteOffset <> 0 Then Return 0
        Dim As LongInt SymbolId = .SymbolId
        If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
        With ContractSymbols(SymbolId)
            Dim As LongInt Rejected = _
                FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or _
                FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or _
                FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or _
                FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or _
                FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
                FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC Or _
                FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or _
                FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT
            If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
               .OriginText <> "source" OrElse .StorageText <> "local" OrElse _
               .ArrayRank <> 0 OrElse .SubTypeId <> 0 OrElse _
               (.DataTypeId And &H1E0) <> 0 OrElse _
               (.Attributes And Rejected) <> 0 Then Return 0
        End With
        Return SymbolId
    End With
End Function

Private Function ChrootIndexWrites(RootWrites() As LongInt, _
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
            SymbolId = ChrootWrittenSymbol( _
                ContractNodes(NodeId).LeftId, WorkLeft)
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

Private Sub ChrootQueue(ByVal Slot As LongInt, ByVal State As LongInt, _
    ByVal StateCount As LongInt, Seen() As UByte, _
    QueueSlots() As LongInt, QueueStates() As LongInt, _
    ByRef QueueCount As LongInt, ByRef WriteIndex As LongInt, _
    ByRef WorkLeft As LongInt)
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

Private Function ChrootBranchShape(ByRef Graph As SemanticFlowGraph, _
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

Private Function ChrootAppendFinding(ByVal LocationRow As LongInt, _
    Pending() As ChrootFinding, ByRef PendingCount As LongInt, _
    ByRef FailureText As String) As Integer
    If LocationRow < 1 OrElse PendingCount > UBound(Pending) Then Return 0
    Dim As LongInt SourceRow = Schema27Find( _
        "SRC", Schema27Value(LocationRow, 4))
    Dim As LongInt FileRow = Schema27Find( _
        "FILE", Schema27Value(SourceRow, 3))
    If FileRow = 0 OrElse Schema27Number(LocationRow, 5) < 1 OrElse _
       Schema27Number(LocationRow, 6) < 0 Then
        FailureText = "chroot finding location is incomplete": Return 0
    End If
    With Pending(PendingCount)
        .Path = Schema27Value(FileRow, 2)
        .LineNumber = Schema27Number(LocationRow, 5)
        .ColumnNumber = Schema27Number(LocationRow, 6) + 1
    End With
    PendingCount += 1
    Return -1
End Function

Private Function ChrootAnalyzePhase(ByRef Graph As SemanticFlowGraph, _
    ByRef Context As ChrootContext, RootWrites() As LongInt, _
    RootWriteCounts() As LongInt, ConditionSymbols() As LongInt, _
    ConditionCalls() As LongInt, ZeroTruth() As UByte, _
    ConditionKnown() As UByte, Reported() As UByte, _
    Pending() As ChrootFinding, ByRef PendingCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If Graph.NodeCount = 0 Then Return -1
    If Graph.HasUnknown Then
        For Slot As LongInt = 1 To Graph.NodeCount
            Dim As LongInt RootId = Graph.Nodes(Slot).RootIdentity
            If RootId > 0 AndAlso RootId <= UBound(Context.RootOrigins) AndAlso _
               Context.RootOrigins(RootId) <> 0 Then
                FailureText = "chroot control flow is opaque": Return 0
            End If
        Next Slot
        Return -1
    End If
    Dim As LongInt StateCount = 1 + 2 * Context.OriginCount
    If StateCount < 1 OrElse _
       Graph.NodeCount > CHROOT_STATE_LIMIT \ StateCount Then
        FailureText = "chroot path state exceeds its bounded capacity": Return 0
    End If
    Dim As LongInt Capacity = Graph.NodeCount * StateCount
    Dim As UByte Seen(), LocalStates(), NextStates()
    Dim As LongInt QueueSlots(), QueueStates()
    ReDim Seen(0 To Capacity - 1)
    ReDim QueueSlots(0 To Capacity - 1)
    ReDim QueueStates(0 To Capacity - 1)
    ReDim LocalStates(0 To StateCount - 1)
    ReDim NextStates(0 To StateCount - 1)
    Dim As LongInt QueueCount, ReadIndex, WriteIndex
    ChrootQueue 1, 0, StateCount, Seen(), QueueSlots(), QueueStates(), _
        QueueCount, WriteIndex, WorkLeft
    Do While QueueCount > 0 AndAlso WorkLeft >= 0
        Dim As LongInt Slot = QueueSlots(ReadIndex)
        Dim As LongInt InputState = QueueStates(ReadIndex)
        ReadIndex = (ReadIndex + 1) Mod Capacity: QueueCount -= 1
        Dim As LongInt RootId = Graph.Nodes(Slot).RootIdentity
        If RootId < 1 OrElse RootId > UBound(Context.RootFirstEvents) Then
            FailureText = "chroot flow root is out of range": Return 0
        End If
        For State As LongInt = 0 To StateCount - 1
            LocalStates(State) = 0
        Next State
        LocalStates(InputState) = 1
        Dim As LongInt CallSlot = Context.RootFirstEvents(RootId)
        Do While CallSlot > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit Do
            For State As LongInt = 0 To StateCount - 1
                NextStates(State) = 0
            Next State
            For State As LongInt = 0 To StateCount - 1
                If LocalStates(State) = 0 Then Continue For
                Select Case Context.CallKinds(CallSlot)
                Case CHROOT_CALL_START
                    Dim As LongInt Origin = Context.RootOrigins(RootId)
                    If Origin < 1 OrElse Origin > Context.OriginCount Then
                        FailureText = "chroot origin is unavailable": Return 0
                    End If
                    NextStates(0) = 1
                    NextStates(Origin) = 1
                Case CHROOT_CALL_ROOT_DIRECTORY
                    NextStates(0) = 1
                Case CHROOT_CALL_DIRECTORY
                    NextStates(State) = 1
                Case CHROOT_CALL_OTHER
                    If State > 0 AndAlso Reported(CallSlot) = 0 Then
                        If ChrootAppendFinding(Context.CallLocations(CallSlot), _
                           Pending(), PendingCount, FailureText) = 0 Then Return 0
                        Reported(CallSlot) = 1
                    End If
                    NextStates(State) = 1
                Case Else
                    FailureText = "chroot call event is invalid": Return 0
                End Select
            Next State
            For State As LongInt = 0 To StateCount - 1
                LocalStates(State) = NextStates(State)
            Next State
            CallSlot = Context.EventNext(CallSlot)
        Loop
        If WorkLeft < 0 Then Exit Do
        For State As LongInt = 1 To StateCount - 1
            If LocalStates(State) = 0 Then Continue For
            Dim As LongInt Origin = State
            If Origin > Context.OriginCount Then Origin -= Context.OriginCount
            If Origin < 1 OrElse Origin > Context.OriginCount Then
                FailureText = "chroot state origin is invalid": Return 0
            End If
            If State <= Context.OriginCount AndAlso _
               Context.RootOrigins(RootId) = 0 AndAlso _
               (RootWrites(RootId) = -1 OrElse _
                RootWrites(RootId) = Context.OriginSymbols(Origin)) Then
                LocalStates(State) = 0
                LocalStates(Context.OriginCount + Origin) = 1
            End If
        Next State
        Dim As LongInt StatementRow = Schema27Find( _
            "ST", LTrim(Str(Graph.Nodes(Slot).StatementIdentity)))
        Dim As Integer Refines = (StatementRow > 0 AndAlso _
            ConditionKnown(StatementRow) AndAlso _
            ChrootBranchShape(Graph, Slot))
        Dim As LongInt EdgeRow = Graph.Nodes(Slot).FirstSuccessor
        Do While EdgeRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit Do
            Dim As LongInt TargetSlot = Graph.Edges(EdgeRow).TargetSlot
            If TargetSlot > 0 Then
                For State As LongInt = 0 To StateCount - 1
                    If LocalStates(State) = 0 Then Continue For
                    Dim As Integer ExcludesState
                    If Refines AndAlso State >= 1 AndAlso _
                       State <= Context.OriginCount Then
                        Dim As LongInt Origin = State
                        If (ConditionSymbols(StatementRow) > 0 AndAlso _
                            ConditionSymbols(StatementRow) = _
                                Context.OriginSymbols(Origin)) OrElse _
                           (ConditionCalls(StatementRow) > 0 AndAlso _
                            ConditionCalls(StatementRow) = _
                                Context.OriginExpressions(Origin)) Then
                            If Graph.Edges(EdgeRow).TransferKind = _
                               SEMANTIC_FLOW_FALLTHROUGH Then
                                ExcludesState = (ZeroTruth(StatementRow) = 0)
                            ElseIf Graph.Edges(EdgeRow).TransferKind = _
                               SEMANTIC_FLOW_CONDITIONAL Then
                                ExcludesState = (ZeroTruth(StatementRow) <> 0)
                            End If
                        End If
                    End If
                    If ExcludesState = 0 Then
                        ChrootQueue TargetSlot, State, StateCount, Seen(), _
                            QueueSlots(), QueueStates(), QueueCount, _
                            WriteIndex, WorkLeft
                    End If
                Next State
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

Sub RunChrootChecks(ByRef RootPath As String)
    Dim As String RuleId = CHROOT_RULE_ID
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled(RuleId, "sec") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse _
       ContractFactsComplete = 0 Then Exit Sub
    Dim As LongInt WorkLeft = CHROOT_WORK_LIMIT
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
           "statement-control-operations") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, _
           "string-literal-inputs") = 0 Then
            FailureText = "chroot checker inputs are unavailable": Exit Do
        End If
        ModuleRow = Schema27Rows(ModuleRow).NextTag
    Loop
    If WorkLeft < 0 Then FailureText = "chroot input budget exceeded"
    If Len(FailureText) Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As ParsedLiteralInput Inputs()
    Dim As LongInt InputCount
    If IndexParsedLiteralInputs(Inputs(), InputCount) = 0 Then
        RecordAnalysisFailure _
            "fb-linter: chroot literal inputs are incomplete for " + RootPath
        Exit Sub
    End If
    Dim As LongInt MaxExpressionId, RowIndex = Schema27First("E")
    Do While RowIndex > 0
        If Schema27Number(RowIndex, 1) > MaxExpressionId Then _
            MaxExpressionId = Schema27Number(RowIndex, 1)
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As UByte LiteralExpressions()
    ReDim LiteralExpressions(0 To MaxExpressionId)
    For Slot As LongInt = 1 To InputCount
        If Inputs(Slot).KindText = "string-literal" AndAlso _
           Inputs(Slot).ExpressionId > 0 AndAlso _
           Inputs(Slot).ExpressionId <= MaxExpressionId Then _
            LiteralExpressions(Inputs(Slot).ExpressionId) = 1
    Next Slot
    Dim As SemanticCallIndex Calls
    Dim As SemanticFlowIndex Flow
    If SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 OrElse _
       SemanticFlowIndexBuild(Flow, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As ChrootContext Context
    If ChrootIndexEvaluation(Context, WorkLeft, FailureText) = 0 OrElse _
       ChrootIndexCalls(Calls, LiteralExpressions(), Context, _
       WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then _
            FailureText = "chroot call index is incomplete"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As LongInt RootWrites(), RootWriteCounts()
    Dim As LongInt ConditionSymbols(), ConditionCalls()
    Dim As UByte ZeroTruth(), ConditionKnown()
    If ChrootIndexWrites(RootWrites(), RootWriteCounts(), WorkLeft) = 0 OrElse _
       ChrootIndexConditions(ConditionSymbols(), ConditionCalls(), _
       ZeroTruth(), ConditionKnown(), WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then _
            FailureText = "chroot path inputs are incomplete"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As ChrootFinding Pending()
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
               Schema27Number(PhaseRow, 1), Graph, WorkLeft, _
               FailureText) = 0 Then Exit Do
            If ChrootAnalyzePhase(Graph, Context, RootWrites(), _
               RootWriteCounts(), ConditionSymbols(), ConditionCalls(), _
               ZeroTruth(), ConditionKnown(), Reported(), Pending(), _
               PendingCount, WorkLeft, FailureText) = 0 Then Exit Do
        End If
        PhaseRow = Schema27Rows(PhaseRow).NextTag
    Loop
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then _
        FailureText = "chroot path traversal budget exceeded"
    If Len(FailureText) Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As String MessageText = _
        "No call of chdir(""/"") after a successful chroot before this call; change the working directory to the new root before continuing."
    If PendingCount > 0 Then
        BeginFindingPublicationPlan WorkLeft
        For Slot As LongInt = 0 To PendingCount - 1
            If PlanFindingPublication(Pending(Slot).Path, _
               Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
               RuleId, MessageText) = 0 Then Exit For
        Next Slot
        If FinishFindingPublicationPlan() = 0 Then
            RecordAnalysisFailure _
                "fb-linter: chroot finding publication failed for " + RootPath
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
' end of fb_linter_chroot.bi
