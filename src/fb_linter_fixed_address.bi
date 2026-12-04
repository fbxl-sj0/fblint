' Project: fb-linter fixed-address access checks
' File: fb_linter_fixed_address.bi
' Purpose: Detect real memory accesses whose pointer can hold a fixed address.
' Responsibilities: Track exact constants, local pointer flow, calls and returns.
' This file intentionally does NOT report casts without an access, infer address
' maps from target names, or classify named constants from their source spelling.
'
' Clang treats a non-null constant location as a fixed address at the point of
' dereference. FreeBASIC also exposes Peek and Poke as native dereference nodes.
' This consumer follows the compiler nodes so all three source forms share one
' rule and the warning remains attached to the actual memory access.
#Ifndef FB_LINTER_FIXED_ADDRESS_BI
#Define FB_LINTER_FIXED_ADDRESS_BI

Const FIXED_ADDRESS_RULE_ID As String = "FBL-PTR-050"

Const FIXED_ADDRESS_FIXED As Integer = 1
Const FIXED_ADDRESS_OTHER As Integer = 2
Const FIXED_ADDRESS_UNKNOWN As Integer = 4
Const FIXED_ADDRESS_ARGUMENT_NODE As LongInt = 22
Const FIXED_ADDRESS_FIELD_NODE As LongInt = 19

Type FixedAddressContext
    Blocks(Any) As CompilerControlBlock
    BlockCount As LongInt
    EvaluationHeads(Any) As LongInt
    NextEvaluationEdges(Any) As LongInt
    FirstBlocks(Any) As LongInt
    NextBlocks(Any) As LongInt
    Incoming(Any) As UByte
    Queued(Any) As UByte
    Queue(Any) As LongInt
    UnknownPhases(Any) As UByte
    UnsafePhases(Any) As UByte
    ActivePhases(Any) As UByte
    SymbolPhases(Any) As LongInt
    FixedInputs(Any) As UByte
    FixedParameters(Any) As UByte
    FixedResults(Any) As UByte
    SourceAccesses(Any) As UByte
    Findings(Any) As UByte
    PokeToken As LongInt
    Changed As Integer
End Type

' -------------------------------------------------------------------------
' Exact values, source accesses and call boundaries
' -------------------------------------------------------------------------

Private Function FixedAddressValue(ByVal NodeId As LongInt, _
    ByRef Context As FixedAddressContext, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then
        WorkLeft = -1
        Return 0
    End If
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        If (.DataTypeId And &H1E0) = 0 Then Return 0
        Dim As ULongInt Magnitude
        Dim As Integer NegativeValue
        If MemorySizeInteger(NodeId, Magnitude, NegativeValue) Then _
            Return (Magnitude <> 0)
        Select Case .ClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_CONV
            Return FixedAddressValue(.LeftId, Context, WorkLeft, Depth + 1)
        Case FBLINT_SEMANTIC_NODE_CLASS_BOP
            If .OperatorText = "add" OrElse .OperatorText = "subtract" Then _
                Return FixedAddressValue(.LeftId, Context, WorkLeft, Depth + 1)
        Case FBLINT_SEMANTIC_NODE_CLASS_CALL
            If .SymbolId > 0 AndAlso .SymbolId <= UBound(Context.FixedResults) Then _
                Return Context.FixedResults(.SymbolId)
        End Select
    End With
    Return 0
End Function

Private Function FixedAddressVariable(ByVal NodeId As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    Dim As LongInt SymbolId = MemorySemanticVariable(NodeId, WorkLeft)
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        Dim As Integer ByRefParameter = _
            ((.Attributes And _
              FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF) <> 0)
        Dim As LongInt RejectedAttributes = _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC Or _
            POINTER_LIFETIME_ARRAY_PARAMETER
        If ByRefParameter = 0 Then _
            RejectedAttributes Or= FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
           (.DataTypeId And &H1E0) = 0 OrElse .ArrayRank <> 0 OrElse _
           (.Attributes And RejectedAttributes) <> 0 OrElse _
           (.Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF)) = 0 Then Return 0
    End With
    Return SymbolId
End Function

Private Function FixedAddressBaseVariable(ByVal NodeId As LongInt, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As LongInt
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then
        WorkLeft = -1
        Return 0
    End If
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV Then _
            Return FixedAddressBaseVariable(.LeftId, WorkLeft, Depth + 1)
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_BOP AndAlso _
           (.OperatorText = "add" OrElse .OperatorText = "subtract") Then _
            Return FixedAddressBaseVariable(.LeftId, WorkLeft, Depth + 1)
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_DEREF Then
            Dim As LongInt SymbolId = FixedAddressVariable(.LeftId, WorkLeft)
            If SymbolId > 0 AndAlso _
               (ContractSymbols(SymbolId).Attributes And _
                FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF) <> 0 Then _
                Return SymbolId
        End If
    End With
    Return FixedAddressVariable(NodeId, WorkLeft)
End Function

Private Function FixedAddressSourceAccess(ByVal NodeId As LongInt, _
    ByRef Context As FixedAddressContext) As Integer
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse _
       ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_DEREF Then _
        Return 0
    Dim As LongInt OwnerRow = Schema27Find("OWN", "node", LTrim(Str(NodeId)))
    Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(OwnerRow, 3))
    If OwnerRow = 0 OrElse StatementRow = 0 Then Return 0
    Dim As LongInt ElementRow = Schema27Find("STE", Schema27Value(StatementRow, 1))
    If ElementRow = 0 OrElse Schema27Value(ElementRow, 3) <> "parsed" Then Return 0
    Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
    If PhaseRow < 1 OrElse Schema27Number(PhaseRow, 4) <> 1 Then Return 0
    If Context.SourceAccesses(NodeId) Then Return -1
    Dim As LongInt ParentId = ContractNodes(NodeId).ParentId
    If ParentId > 0 AndAlso ParentId <= UBound(Context.SourceAccesses) AndAlso _
       ContractNodes(ParentId).ClassId = FIXED_ADDRESS_FIELD_NODE AndAlso _
       Context.SourceAccesses(ParentId) Then Return -1
    Return (Context.PokeToken > 0 AndAlso _
        Schema27Number(StatementRow, 9) = Context.PokeToken)
End Function

Private Function FixedAddressKeywordToken(ByRef KeywordText As Const String, _
    ByRef WorkLeft As LongInt) As LongInt
    Dim As LongInt RowIndex = Schema27First("T")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 3) = "keyword" AndAlso _
           UCase(Schema27Value(RowIndex, 2)) = KeywordText Then
            Return Schema27Number(Schema27Find("K", "symbol", _
                Schema27Value(RowIndex, 1), "keyword-token"), 4)
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return 0
End Function

Private Function FixedAddressCall(ByVal ArgumentId As LongInt) As LongInt
    If ArgumentId < 1 OrElse ArgumentId > UBound(ContractNodes) Then Return 0
    Dim As LongInt CallId = ContractNodes(ArgumentId).ParentId
    Dim As Integer Depth
    Do While CallId > 0 AndAlso CallId <= UBound(ContractNodes) AndAlso _
             ContractNodes(CallId).ClassId = FIXED_ADDRESS_ARGUMENT_NODE
        CallId = ContractNodes(CallId).ParentId
        Depth += 1
        If Depth > FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS Then Return 0
    Loop
    If CallId < 1 OrElse CallId > UBound(ContractNodes) Then Return 0
    If ContractNodes(CallId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL OrElse _
       (ContractNodes(CallId).CallKind <> "direct" AndAlso _
        ContractNodes(CallId).CallKind <> "virtual") Then Return 0
    Return CallId
End Function

Private Function FixedAddressFormalVariable(ByVal ArgumentId As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    Dim As LongInt CallId = FixedAddressCall(ArgumentId)
    If CallId = 0 Then Return 0
    Dim As SemanticExpressionFact ArgumentFact
    If SemanticCallArgumentInput(ArgumentId, ArgumentFact) = 0 Then Return 0
    Dim As LongInt ProcedureId = ContractNodes(CallId).SymbolId
    Dim As LongInt ParameterId = ContractNodes(ArgumentId).SymbolId
    If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) OrElse _
       ParameterId < 1 OrElse ParameterId > UBound(ContractSymbols) Then Return 0
    Dim As LongInt ParameterIndex = ContractSymbols(ProcedureId).FirstParameter - 1
    Dim As LongInt Visited
    Dim As LongInt FormalOrdinal = -1, FormalVariable
    Do While ParameterIndex >= 0 AndAlso ParameterIndex < ContractParameterCount
        WorkLeft -= 1
        Visited += 1
        If WorkLeft < 0 OrElse _
           Visited > FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS Then
            WorkLeft = -1
            Return 0
        End If
        With ContractParameters(ParameterIndex)
            If .SymbolId = ParameterId Then
                If .Ordinal < 0 OrElse .DescriptorRank <> 0 OrElse _
                   (.ModeText <> "byval" AndAlso .ModeText <> "byref") Then _
                    Return 0
                FormalOrdinal = .Ordinal: FormalVariable = .VariableId
                Exit Do
            End If
            ParameterIndex = .NextParameter - 1
        End With
    Loop
    If FormalOrdinal < 0 Then Return 0
    ' A virtual CALL targets a compiler dispatch signature whose ordinal zero
    ' is the implicit receiver. StaticTargetId names the selected source method,
    ' where the receiver has ordinal -1 and written arguments begin at zero.
    If ContractNodes(CallId).CallKind = "virtual" AndAlso _
       ContractNodes(CallId).StaticTargetId > 0 AndAlso _
       ContractNodes(CallId).StaticTargetId <> ProcedureId Then
        ProcedureId = ContractNodes(CallId).StaticTargetId
        FormalOrdinal -= 1
        If FormalOrdinal < 0 OrElse _
           ProcedureId > UBound(ContractSymbols) Then Return 0
        ParameterIndex = ContractSymbols(ProcedureId).FirstParameter - 1
        Visited = 0: FormalVariable = 0
        Do While ParameterIndex >= 0 AndAlso _
                 ParameterIndex < ContractParameterCount
            WorkLeft -= 1: Visited += 1
            If WorkLeft < 0 OrElse _
               Visited > FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS Then
                WorkLeft = -1
                Return 0
            End If
            With ContractParameters(ParameterIndex)
                If .Ordinal = FormalOrdinal Then
                    If .DescriptorRank <> 0 OrElse _
                       (.ModeText <> "byval" AndAlso _
                        .ModeText <> "byref") Then Return 0
                    FormalVariable = .VariableId
                    Exit Do
                End If
                ParameterIndex = .NextParameter - 1
            End With
        Loop
    End If
    If FormalVariable < 1 OrElse _
       FormalVariable > UBound(ContractSymbols) Then Return 0
    If (ContractSymbols(FormalVariable).DataTypeId And &H1E0) = 0 Then Return 0
    Return FormalVariable
End Function

Private Function FixedAddressArgumentVariable(ByVal ArgumentId As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    Dim As SemanticExpressionFact ArgumentFact
    If SemanticCallArgumentInput(ArgumentId, ArgumentFact) = 0 Then Return 0
    Return PointerFlowSourceVariable(ArgumentFact.RowIndex, WorkLeft)
End Function

Private Function FixedAddressArgumentByRef(ByVal ArgumentId As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt CallId = FixedAddressCall(ArgumentId)
    If CallId = 0 Then Return 0
    Dim As LongInt ProcedureId = ContractNodes(CallId).SymbolId
    Dim As LongInt ParameterId = ContractNodes(ArgumentId).SymbolId
    If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) OrElse _
       ParameterId < 1 Then Return 0
    Dim As LongInt ParameterIndex = ContractSymbols(ProcedureId).FirstParameter - 1
    Dim As LongInt Visited
    Do While ParameterIndex >= 0 AndAlso ParameterIndex < ContractParameterCount
        WorkLeft -= 1: Visited += 1
        If WorkLeft < 0 OrElse _
           Visited > FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS Then
            WorkLeft = -1
            Return 0
        End If
        With ContractParameters(ParameterIndex)
            If .SymbolId = ParameterId Then _
                Return (.ModeText = "byref" AndAlso .DescriptorRank = 0)
            ParameterIndex = .NextParameter - 1
        End With
    Loop
    Return 0
End Function

Private Function FixedAddressArgumentOwner(ByVal NodeId As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    Dim As Integer Depth
    Do While NodeId > 0 AndAlso NodeId <= UBound(ContractNodes)
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then
            WorkLeft = -1
            Return 0
        End If
        NodeId = ContractNodes(NodeId).ParentId
        If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
        If ContractNodes(NodeId).ClassId = FIXED_ADDRESS_ARGUMENT_NODE Then _
            Return NodeId
        If ContractNodes(NodeId).ClassId <> _
           FBLINT_SEMANTIC_NODE_CLASS_CONV Then Return 0
    Loop
    Return 0
End Function

Private Function FixedAddressCallWritesSymbol(ByVal CallId As LongInt, _
    ByVal SymbolId As LongInt, ByRef WorkLeft As LongInt) As Integer
    If CallId < 1 OrElse CallId > UBound(ContractNodes) OrElse _
       ContractNodes(CallId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then _
        Return 0
    Dim As LongInt ArgumentId = ContractNodes(CallId).RightId
    Dim As LongInt Visited
    Do While ArgumentId > 0 AndAlso ArgumentId <= UBound(ContractNodes) AndAlso _
             ContractNodes(ArgumentId).ClassId = FIXED_ADDRESS_ARGUMENT_NODE
        WorkLeft -= 1: Visited += 1
        If WorkLeft < 0 OrElse _
           Visited > FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS Then
            WorkLeft = -1
            Return 0
        End If
        If FixedAddressArgumentByRef(ArgumentId, WorkLeft) AndAlso _
           FixedAddressArgumentVariable(ArgumentId, WorkLeft) = SymbolId Then _
            Return -1
        ArgumentId = ContractNodes(ArgumentId).RightId
    Loop
    Return 0
End Function

Private Function FixedAddressResultProcedure(ByVal AssignmentId As LongInt) As LongInt
    If AssignmentId < 1 OrElse AssignmentId > UBound(ContractNodes) OrElse _
       ContractNodes(AssignmentId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then _
        Return 0
    ' This query uses a local depth bound rather than borrowing the caller's
    ' work counter because the assignment identifier must remain immutable.
    Dim As LongInt LeftId = ContractNodes(AssignmentId).LeftId
    Dim As Integer Depth
    Do While LeftId > 0 AndAlso LeftId <= UBound(ContractNodes) AndAlso _
             ContractNodes(LeftId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV
        LeftId = ContractNodes(LeftId).LeftId
        Depth += 1
        If Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then Return 0
    Loop
    If LeftId < 1 OrElse LeftId > UBound(ContractNodes) OrElse _
       ContractNodes(LeftId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR Then _
        Return 0
    Dim As LongInt SymbolId = ContractNodes(LeftId).SymbolId
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        If (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT) = 0 OrElse _
           .OwnerId < 1 OrElse .OwnerId > UBound(ContractSymbols) Then Return 0
        If (ContractSymbols(.OwnerId).DataTypeId And &H1E0) = 0 Then Return 0
        Return .OwnerId
    End With
End Function

Private Sub FixedAddressSet(ByRef Slot As UByte, ByRef Changed As Integer)
    If Slot = 0 Then Slot = 1: Changed = -1
End Sub

' -------------------------------------------------------------------------
' Ordered local and interprocedural propagation
' -------------------------------------------------------------------------

Private Function FixedAddressGuard(ByVal NodeId As LongInt, _
    ByVal SymbolId As LongInt, ByRef Context As FixedAddressContext, _
    ByRef WorkLeft As LongInt) As Integer
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_BOP OrElse _
           (.OperatorText <> "equal" AndAlso _
            .OperatorText <> "not-equal") Then Return 0
        Dim As Integer MatchLeft = _
            (FixedAddressBaseVariable(.LeftId, WorkLeft) = SymbolId AndAlso _
             FixedAddressValue(.RightId, Context, WorkLeft))
        Dim As Integer MatchRight = _
            (FixedAddressBaseVariable(.RightId, WorkLeft) = SymbolId AndAlso _
             FixedAddressValue(.LeftId, Context, WorkLeft))
        If MatchLeft = 0 AndAlso MatchRight = 0 Then Return 0
        If .OperatorText = "equal" Then Return 1
        Return -1
    End With
End Function

Private Function FixedAddressEvaluate(ByVal NodeId As LongInt, _
    ByVal SymbolId As LongInt, ByVal Incoming As Integer, _
    ByRef Context As FixedAddressContext, ByRef TrueStates As Integer, _
    ByRef FalseStates As Integer, ByRef WorkLeft As LongInt, _
    ByVal UpdateFacts As Integer, ByVal Publish As Integer, _
    ByVal Depth As Integer = 0) As Integer
    TrueStates = Incoming: FalseStates = Incoming
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse _
       Incoming = 0 Then Return Incoming
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then
        WorkLeft = -1
        Return 0
    End If
    Dim As Integer State = Incoming
    Dim As Integer ChildTrue, ChildFalse, LeftTrue, LeftFalse
    Dim As Integer RightTrue, RightFalse
    Dim As LongInt EdgeRow = Context.EvaluationHeads(NodeId)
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
            EdgeRow = Context.NextEvaluationEdges(EdgeRow)
        Loop
        State = FixedAddressEvaluate(ConditionId, SymbolId, State, Context, _
            ChildTrue, ChildFalse, WorkLeft, UpdateFacts, Publish, Depth + 1)
        Dim As Integer TrueInput = State, FalseInput = State
        If ConditionId > 0 AndAlso _
           ContractNodes(ConditionId).BranchTargetId > 0 AndAlso _
           ContractNodes(ConditionId).BranchTargetId = _
               ContractNodes(NodeId).ConditionalFalseTargetId Then
            TrueInput = ChildFalse: FalseInput = ChildTrue
        End If
        Dim As Integer TrueOutput = FixedAddressEvaluate(TrueId, SymbolId, _
            TrueInput, Context, LeftTrue, LeftFalse, WorkLeft, _
            UpdateFacts, Publish, Depth + 1)
        Dim As Integer FalseOutput = FixedAddressEvaluate(FalseId, SymbolId, _
            FalseInput, Context, RightTrue, RightFalse, WorkLeft, _
            UpdateFacts, Publish, Depth + 1)
        TrueStates = LeftTrue Or RightTrue
        FalseStates = LeftFalse Or RightFalse
        Return TrueOutput Or FalseOutput
    End If
    Do While EdgeRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        ChildId = Schema27Number(EdgeRow, 2)
        State = FixedAddressEvaluate(ChildId, SymbolId, State, Context, _
            ChildTrue, ChildFalse, WorkLeft, UpdateFacts, Publish, Depth + 1)
        If ChildId = ContractNodes(NodeId).LeftId Then
            LeftTrue = ChildTrue: LeftFalse = ChildFalse
        End If
        If ChildId = ContractNodes(NodeId).RightId Then
            RightTrue = ChildTrue: RightFalse = ChildFalse
        End If
        EdgeRow = Context.NextEvaluationEdges(EdgeRow)
    Loop

    With ContractNodes(NodeId)
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_DEREF AndAlso _
           FixedAddressSourceAccess(NodeId, Context) AndAlso _
           ((SymbolId > 0 AndAlso _
             FixedAddressBaseVariable(.LeftId, WorkLeft) = SymbolId AndAlso _
             (State And FIXED_ADDRESS_FIXED)) OrElse _
            FixedAddressValue(.LeftId, Context, WorkLeft) OrElse _
            (.LeftId = 0 AndAlso .ByteOffset <> 0)) Then
            If Publish Then Context.Findings(NodeId) = 1
        End If

        Dim As Integer InputFixed
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
            If FixedAddressValue(.RightId, Context, WorkLeft) Then InputFixed = -1
            If SymbolId > 0 AndAlso _
               FixedAddressBaseVariable(.RightId, WorkLeft) = SymbolId AndAlso _
               (State And FIXED_ADDRESS_FIXED) Then InputFixed = -1
            If InputFixed AndAlso UpdateFacts Then _
                FixedAddressSet Context.FixedInputs(NodeId), Context.Changed
            Dim As LongInt ResultProcedure = FixedAddressResultProcedure(NodeId)
            If ResultProcedure > 0 AndAlso _
               (InputFixed OrElse Context.FixedInputs(NodeId)) AndAlso _
               UpdateFacts Then _
                FixedAddressSet Context.FixedResults(ResultProcedure), _
                    Context.Changed
        ElseIf .ClassId = FIXED_ADDRESS_ARGUMENT_NODE Then
            If FixedAddressValue(.LeftId, Context, WorkLeft) Then InputFixed = -1
            If SymbolId > 0 AndAlso _
               (FixedAddressBaseVariable(.LeftId, WorkLeft) = SymbolId OrElse _
                FixedAddressArgumentVariable(NodeId, WorkLeft) = SymbolId) AndAlso _
               (State And FIXED_ADDRESS_FIXED) Then InputFixed = -1
            If InputFixed AndAlso UpdateFacts Then
                Dim As LongInt FormalVariable = _
                    FixedAddressFormalVariable(NodeId, WorkLeft)
                If FormalVariable > 0 Then _
                    FixedAddressSet Context.FixedParameters(FormalVariable), _
                        Context.Changed
            End If
        End If

        If SymbolId > 0 Then
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN AndAlso _
               FixedAddressVariable(.LeftId, WorkLeft) = SymbolId Then
                Dim As LongInt ValueId = MemorySemanticUnwrap(.RightId, WorkLeft)
                If FixedAddressBaseVariable(ValueId, WorkLeft) = SymbolId Then
                    ' A self-derived pointer preserves fixed-address history.
                ElseIf Context.FixedInputs(NodeId) OrElse _
                       FixedAddressValue(ValueId, Context, WorkLeft) Then
                    State = FIXED_ADDRESS_FIXED
                ElseIf PointerFlowZero(ValueId, WorkLeft) OrElse _
                       (ValueId > 0 AndAlso _
                        ContractNodes(ValueId).ClassId = _
                            FBLINT_SEMANTIC_NODE_CLASS_ADDROF) Then
                    State = FIXED_ADDRESS_OTHER
                Else
                    State = FIXED_ADDRESS_UNKNOWN
                End If
            ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_MEM Then
                Dim As LongInt DestinationId = MemorySemanticUnwrap(.LeftId, _
                    WorkLeft)
                If DestinationId > 0 AndAlso _
                   ContractNodes(DestinationId).ClassId = _
                       FBLINT_SEMANTIC_NODE_CLASS_ADDROF AndAlso _
                   FixedAddressVariable(ContractNodes(DestinationId).LeftId, _
                       WorkLeft) = SymbolId Then _
                    State = FIXED_ADDRESS_UNKNOWN
            ElseIf MemoryRawOperation(NodeId) > 0 Then
                Dim As LongInt DestinationId = MemorySemanticUnwrap( _
                    MemorySizeArgument(NodeId, 0, WorkLeft), WorkLeft)
                If DestinationId > 0 AndAlso _
                   ContractNodes(DestinationId).ClassId = _
                       FBLINT_SEMANTIC_NODE_CLASS_ADDROF AndAlso _
                   FixedAddressVariable(ContractNodes(DestinationId).LeftId, _
                       WorkLeft) = SymbolId Then _
                    State = FIXED_ADDRESS_UNKNOWN
            ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF AndAlso _
                   FixedAddressVariable(.LeftId, WorkLeft) = SymbolId AndAlso _
                   PointerFlowAddressWrite(NodeId, WorkLeft) = 0 Then
                ' A ByRef argument observes the current pointer value inside
                ' the callee. Invalidate the caller only when the CALL executes.
                If FixedAddressArgumentOwner(NodeId, WorkLeft) = 0 Then _
                    State = FIXED_ADDRESS_UNKNOWN
            End If
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL AndAlso _
               FixedAddressCallWritesSymbol(NodeId, SymbolId, WorkLeft) Then _
                State = FIXED_ADDRESS_UNKNOWN
            TrueStates = State: FalseStates = State
            Dim As Integer Guard = FixedAddressGuard(NodeId, SymbolId, _
                Context, WorkLeft)
            If Guard = 1 Then
                TrueStates Or= FIXED_ADDRESS_FIXED
            ElseIf Guard = -1 Then
                FalseStates Or= FIXED_ADDRESS_FIXED
            ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
                If FixedAddressVariable(.LeftId, WorkLeft) <> SymbolId Then
                    TrueStates = RightTrue: FalseStates = RightFalse
                End If
            ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV Then
                TrueStates = LeftTrue: FalseStates = LeftFalse
            End If
        End If
    End With
    Return State
End Function

Private Sub FixedAddressAnalyzePhase(ByVal PhaseRow As LongInt, _
    ByVal SymbolId As LongInt, ByVal EntryState As Integer, _
    ByRef Context As FixedAddressContext, ByRef WorkLeft As LongInt, _
    ByVal UpdateFacts As Integer, ByVal Publish As Integer)
    Dim As LongInt EntryRow = Schema27Alias(Schema27Key("block-ordinal", _
        Schema27Value(PhaseRow, 1), "0"))
    Dim As LongInt EntrySlot = Schema27Rows(EntryRow).WorkOrdinal
    If EntrySlot < 1 OrElse EntrySlot > Context.BlockCount Then Exit Sub
    Dim As LongInt Slot = Context.FirstBlocks(PhaseRow)
    Do While Slot > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Context.Incoming(Slot) = 0: Context.Queued(Slot) = 0
        Slot = Context.NextBlocks(Slot)
    Loop
    Context.Incoming(EntrySlot) = EntryState
    Dim As LongInt ReadIndex, WriteIndex = 1, QueueCount = 1
    Context.Queue(0) = EntrySlot: Context.Queued(EntrySlot) = 1
    Dim As Integer State, TrueStates, FalseStates, EdgeState, Joined
    Dim As LongInt TargetSlot, NodeId, EdgeRow
    Do While QueueCount > 0 AndAlso WorkLeft >= 0
        Slot = Context.Queue(ReadIndex)
        ReadIndex = (ReadIndex + 1) Mod (Context.BlockCount + 1)
        QueueCount -= 1: Context.Queued(Slot) = 0
        NodeId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
        State = FixedAddressEvaluate(NodeId, SymbolId, _
            Context.Incoming(Slot), Context, TrueStates, FalseStates, _
            WorkLeft, UpdateFacts, 0)
        If Context.Blocks(Slot).Terminates Then Continue Do
        EdgeRow = Context.Blocks(Slot).FirstEdge
        Do While EdgeRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit Do
            TargetSlot = Schema27Rows(EdgeRow).WorkValue
            EdgeState = State
            If ContractNodes(NodeId).BranchTargetId > 0 Then
                If Schema27Value(EdgeRow, 4) = "conditional-label" Then _
                    EdgeState = TrueStates
                If Schema27Value(EdgeRow, 4) = "fallthrough" Then _
                    EdgeState = FalseStates
            End If
            If TargetSlot > 0 Then
                Joined = Context.Incoming(TargetSlot) Or EdgeState
                If Joined <> Context.Incoming(TargetSlot) Then
                    Context.Incoming(TargetSlot) = Joined
                    If Context.Queued(TargetSlot) = 0 Then
                        If QueueCount > Context.BlockCount Then
                            WorkLeft = -1
                            Exit Do
                        End If
                        Context.Queue(WriteIndex) = TargetSlot
                        WriteIndex = (WriteIndex + 1) Mod _
                            (Context.BlockCount + 1)
                        QueueCount += 1: Context.Queued(TargetSlot) = 1
                    End If
                End If
            End If
            EdgeRow = Schema27Rows(EdgeRow).WorkCount
        Loop
    Loop
    If WorkLeft < 0 OrElse Publish = 0 Then Exit Sub
    Slot = Context.FirstBlocks(PhaseRow)
    Do While Slot > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        If Context.Incoming(Slot) <> 0 Then
            NodeId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
            State = FixedAddressEvaluate(NodeId, SymbolId, _
                Context.Incoming(Slot), Context, TrueStates, FalseStates, _
                WorkLeft, 0, -1)
        End If
        Slot = Context.NextBlocks(Slot)
    Loop
End Sub

' -------------------------------------------------------------------------
' Bounded indexing, closure and atomic publication
' -------------------------------------------------------------------------

Private Function FixedAddressIndex(ByRef Context As FixedAddressContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt FlowWork
    If IndexCompilerControlFlow(Context.Blocks(), Context.BlockCount, _
       FlowWork, FailureText) = 0 Then Return 0
    WorkLeft = MEMORY_SEMANTIC_WORK_LIMIT - _
        (CONTROL_FLOW_WORK_LIMIT - FlowWork)
    PointerFlowConditionalBlocks Context.Blocks(), Context.BlockCount, WorkLeft
    Dim As LongInt Reachable()
    Dim As UByte NoReturnProcedures()
    If ApplyCompilerNoReturnCalls(Context.Blocks(), Context.BlockCount, _
       Reachable(), Context.UnknownPhases(), NoReturnProcedures(), _
       WorkLeft) = 0 Then
        FailureText = "fixed-address reachability is incomplete"
        Return 0
    End If
    ReDim Context.EvaluationHeads(0 To UBound(ContractNodes))
    ReDim Context.NextEvaluationEdges(0 To Schema27RowCount)
    ReDim Context.FirstBlocks(0 To Schema27RowCount)
    ReDim Context.NextBlocks(0 To Context.BlockCount)
    ReDim Context.Incoming(0 To Context.BlockCount)
    ReDim Context.Queued(0 To Context.BlockCount)
    ReDim Context.Queue(0 To Context.BlockCount)
    ReDim Context.UnsafePhases(0 To Schema27RowCount)
    ReDim Context.ActivePhases(0 To Schema27RowCount)
    ReDim Context.SymbolPhases(0 To UBound(ContractSymbols))
    ReDim Context.FixedInputs(0 To UBound(ContractNodes))
    ReDim Context.FixedParameters(0 To UBound(ContractSymbols))
    ReDim Context.FixedResults(0 To UBound(ContractSymbols))
    ReDim Context.SourceAccesses(0 To UBound(ContractNodes))
    ReDim Context.Findings(0 To UBound(ContractNodes))
    Context.PokeToken = FixedAddressKeywordToken("POKE", WorkLeft)
    If Context.PokeToken < 1 Then
        FailureText = "fixed-address POKE token is unavailable"
        Return 0
    End If
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Do
        If Schema27Value(RowIndex, 1) = "node" AndAlso _
           Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            Dim As String ExpressionText = Schema27Value(RowIndex, 4)
            Dim As LongInt ExpressionRow = Schema27Find("E", ExpressionText)
            If NodeId > 0 AndAlso NodeId <= UBound(ContractNodes) AndAlso _
               ExpressionRow > 0 Then
                If ContractNodes(NodeId).ClassId = _
                   FBLINT_SEMANTIC_NODE_CLASS_DEREF AndAlso _
                   (Schema27Find("K", "expression", ExpressionText, _
                        "pointer-dereference-operand") > 0 OrElse _
                    (Schema27Value(ExpressionRow, 10) = "dereference" AndAlso _
                     Schema27Find("K", "expression", ExpressionText, _
                        "bound-value-symbol") = 0)) Then _
                    Context.SourceAccesses(NodeId) = 1
                If ContractNodes(NodeId).ClassId = _
                   FIXED_ADDRESS_FIELD_NODE AndAlso _
                   Schema27Value(ExpressionRow, 10) = "member-access" Then _
                    Context.SourceAccesses(NodeId) = 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 Then
        FailureText = "fixed-address source-access index budget exceeded"
        Return 0
    End If
    Dim As LongInt Tails()
    ReDim Tails(0 To UBound(ContractNodes))
    PointerFlowIndexExecution Context.Blocks(), Context.BlockCount, _
        Context.EvaluationHeads(), Tails(), Context.NextEvaluationEdges(), _
        Context.FirstBlocks(), Context.NextBlocks(), WorkLeft
    For Slot As LongInt = 1 To Context.BlockCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        Dim As LongInt PhaseRow = Context.Blocks(Slot).PhaseRow
        If Context.Blocks(Slot).HasOpaqueFlow OrElse _
           Context.Blocks(Slot).HasEmbeddedAssembly Then _
            Context.UnsafePhases(PhaseRow) = 1
        Dim As LongInt EdgeRow = Context.Blocks(Slot).FirstEdge
        Do While EdgeRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit Do
            If Schema20Choice(Schema27Value(EdgeRow, 4), _
               "|unknown-indirect|unknown-assembly|subroutine-call|" + _
               "subroutine-return|") <> 0 Then _
                Context.UnsafePhases(PhaseRow) = 1
            EdgeRow = Schema27Rows(EdgeRow).WorkCount
        Loop
    Next Slot
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
        If PhaseRow < 1 OrElse PhaseRow > Schema27RowCount OrElse _
           Schema27Number(PhaseRow, 4) <> 1 Then Continue For
        Dim As LongInt SymbolId = FixedAddressVariable(NodeId, WorkLeft)
        If SymbolId > 0 Then
            If Context.SymbolPhases(SymbolId) <> 0 AndAlso _
               Context.SymbolPhases(SymbolId) <> PhaseRow Then
                FailureText = "fixed-address pointer crosses procedure phases"
                Return 0
            End If
            Context.SymbolPhases(SymbolId) = PhaseRow
            Context.ActivePhases(PhaseRow) = 1
        End If
        If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_DEREF OrElse _
           ((ContractNodes(NodeId).DataTypeId And &H1E0) <> 0 AndAlso _
            (ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN OrElse _
             ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL)) OrElse _
           (ContractNodes(NodeId).ClassId = FIXED_ADDRESS_ARGUMENT_NODE AndAlso _
            ContractNodes(NodeId).LeftId > 0 AndAlso _
            (ContractNodes(ContractNodes(NodeId).LeftId).DataTypeId And _
             &H1E0) <> 0) Then _
            Context.ActivePhases(PhaseRow) = 1
    Next NodeId
    If WorkLeft < 0 Then
        FailureText = "fixed-address index budget exceeded"
        Return 0
    End If
    For PhaseRow As LongInt = 1 To UBound(Context.ActivePhases)
        If Context.ActivePhases(PhaseRow) AndAlso _
           (Context.UnknownPhases(PhaseRow) OrElse _
            Context.UnsafePhases(PhaseRow)) Then
            FailureText = "fixed-address path is opaque"
            Return 0
        End If
    Next PhaseRow
    Return -1
End Function

Private Function FixedAddressClosure(ByRef Context As FixedAddressContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt Iteration
    Do
        Context.Changed = 0
        For PhaseRow As LongInt = 1 To UBound(Context.ActivePhases)
            If Context.ActivePhases(PhaseRow) Then _
                FixedAddressAnalyzePhase PhaseRow, 0, FIXED_ADDRESS_UNKNOWN, _
                    Context, WorkLeft, -1, 0
        Next PhaseRow
        For SymbolId As LongInt = 1 To UBound(Context.SymbolPhases)
            Dim As LongInt PhaseRow = Context.SymbolPhases(SymbolId)
            If PhaseRow > 0 Then
                Dim As Integer EntryState = FIXED_ADDRESS_UNKNOWN
                If Context.FixedParameters(SymbolId) Then _
                    EntryState Or= FIXED_ADDRESS_FIXED
                FixedAddressAnalyzePhase PhaseRow, SymbolId, EntryState, _
                    Context, WorkLeft, -1, 0
            End If
        Next SymbolId
        If WorkLeft < 0 Then
            FailureText = "fixed-address propagation budget exceeded"
            Return 0
        End If
        Iteration += 1
        If Iteration > UBound(ContractNodes) + UBound(ContractSymbols) + 1 Then
            FailureText = "fixed-address propagation did not converge"
            Return 0
        End If
    Loop While Context.Changed
    Return -1
End Function

Private Sub FixedAddressPublish(ByRef RootPath As String, _
    ByRef Context As FixedAddressContext)
    Dim As String MessageText = _
        "compiler control flow reaches this memory access through a non-null fixed address."
    Dim As String CategoryText = "ptr"
    For NodeId As LongInt = 1 To UBound(Context.Findings)
        If Context.Findings(NodeId) Then _
            MemorySemanticReport RootPath, NodeId, FIXED_ADDRESS_RULE_ID, _
                MessageText, CategoryText
    Next NodeId
End Sub

Sub RunFixedAddressChecks(ByRef RootPath As String)
    If SelectedRuleCount = 0 OrElse Options.SemanticAnalysis = 0 OrElse _
       Schema27CurrentProducerAvailable() = 0 OrElse _
       ContractFactsComplete = 0 OrElse _
       RuleIsEnabled(FIXED_ADDRESS_RULE_ID, "ptr") = 0 Then Exit Sub
    Dim As String Capabilities(0 To 6) = {"lowered-ast", _
        "parsed-expression-origins", "selected-call-argument-inputs", _
        "function-result-inputs", "parsed-pointer-dereferences", _
        "parsed-pointer-indexes", "statement-control-operations"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Slot As Integer = 0 To UBound(Capabilities)
            If ExpressionReceiptCapability(ModuleOrdinal, Capabilities(Slot)) = 0 Then
                RecordAnalysisFailure _
                    "fb-linter: fixed-address inputs are unavailable for " + _
                    RootPath
                Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    Dim As FunctionResultInput ResultInputs()
    If IndexFunctionResultInputs(ResultInputs()) = 0 Then
        RecordAnalysisFailure _
            "fb-linter: fixed-address result inputs are inconsistent for " + _
            RootPath
        Exit Sub
    End If
    Dim As FixedAddressContext Context
    Dim As LongInt WorkLeft
    Dim As String FailureText
    If FixedAddressIndex(Context, WorkLeft, FailureText) = 0 OrElse _
       FixedAddressClosure(Context, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    For PhaseRow As LongInt = 1 To UBound(Context.ActivePhases)
        If Context.ActivePhases(PhaseRow) Then _
            FixedAddressAnalyzePhase PhaseRow, 0, FIXED_ADDRESS_UNKNOWN, _
                Context, WorkLeft, 0, -1
    Next PhaseRow
    For SymbolId As LongInt = 1 To UBound(Context.SymbolPhases)
        Dim As LongInt PhaseRow = Context.SymbolPhases(SymbolId)
        If PhaseRow > 0 Then
            Dim As Integer EntryState = FIXED_ADDRESS_UNKNOWN
            If Context.FixedParameters(SymbolId) Then _
                EntryState Or= FIXED_ADDRESS_FIXED
            FixedAddressAnalyzePhase PhaseRow, SymbolId, EntryState, Context, _
                WorkLeft, 0, -1
        End If
    Next SymbolId
    If WorkLeft < 0 Then
        RecordAnalysisFailure _
            "fb-linter: fixed-address publication budget exceeded for " + _
            RootPath
        Exit Sub
    End If
    FixedAddressPublish RootPath, Context
End Sub

#EndIf
' end of fb_linter_fixed_address.bi
