''
'' Project: fb-linter mixed read/write analysis
'' File: fb_linter_mixed_read_write_rules.bi
'' Purpose: Find expressions whose result depends on sibling evaluation order.
'' Responsibilities: Exact local reads, selected ByRef writes and atomic reports.
'' This file intentionally does NOT infer effects from names, unknown callees,
'' complex lvalues, aliases, or automatic source rewrites.
''

#Ifndef FB_LINTER_MIXED_READ_WRITE_RULES_BI
#Define FB_LINTER_MIXED_READ_WRITE_RULES_BI

Const MIXED_READ_WRITE_RULE_ID As String = "FBL-DATA-012"
Const MIXED_READ_WRITE_CATEGORY As String = "data-flow"

Const MIXED_ACCESS_READ As UByte = 1
Const MIXED_ACCESS_BYREF As UByte = 2
Const MIXED_ACCESS_OTHER As UByte = 3
Const MIXED_ACCESS_INVALID As UByte = 255
Const MIXED_RECURSION_LIMIT As Integer = 256
Const MIXED_FINDING_LIMIT As LongInt = 4096

Type MixedReadWriteBinding
    RowIndex As LongInt
    SymbolId As LongInt
    NodeId As LongInt
    ExpressionId As LongInt
    RoleCode As UByte
End Type

Type MixedReadWriteExpression
    RowIndex As LongInt
    LeftId As LongInt
    RightId As LongInt
    BindingId As LongInt
    CallSlot As LongInt
    FamilyText As String
    OperatorText As String
End Type

Type MixedReadWriteArgument
    ExpressionId As LongInt
    ParameterId As LongInt
    VariableId As LongInt
    NextArgument As LongInt
    ModeText As String
End Type

Type MixedReadWriteContext
    Bindings(Any) As MixedReadWriteBinding
    Expressions(Any) As MixedReadWriteExpression
    FirstArgument(Any) As LongInt
    Arguments(Any) As MixedReadWriteArgument
    PendingBindings(Any) As UByte
    CandidateSymbols(Any) As UByte
    UnsafeSymbols(Any) As UByte
    ArgumentCount As LongInt
End Type

Private Sub MixedReadWriteFailure(ByRef MessageText As String)
    RecordAnalysisFailure MessageText
End Sub

'' -------------------------------------------------------------------------
'' Exact source identities
'' -------------------------------------------------------------------------

Private Function MixedReadWriteCanonical(ByVal SymbolId As LongInt) As LongInt
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    Return ContractSymbols(SymbolId).CanonicalId
End Function

Private Function MixedReadWriteCandidate(ByVal SymbolId As LongInt) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        If .CanonicalId <> SymbolId OrElse _
           .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
           .OriginText <> "source" OrElse .ArrayRank <> 0 OrElse _
           (.DataTypeId And &H1E0ll) <> 0 Then Return 0
        If (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) = 0 OrElse _
           (.Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM)) <> 0 Then Return 0
        If .OwnerId < 1 OrElse .OwnerId > UBound(ContractSymbols) OrElse _
           ContractSymbols(.OwnerId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
           ContractSymbols(.OwnerId).OriginText <> "source" OrElse _
           ContractSymbols(.OwnerId).BodyHasOpaqueCode Then Return 0
        Dim As LongInt SymbolRow = Schema27Find("S", LTrim(Str(SymbolId)))
        Dim As ConversionNumericType NumericType
        If SymbolRow = 0 Then Return 0
        Return NumericSemanticType(.DataTypeId, .SubTypeId, NumericType, _
            Schema27Rows(SymbolRow).ModuleOrdinal)
    End With
End Function

Private Function MixedReadWriteAccessCode(ByRef RoleText As String) As UByte
    Select Case RoleText
    Case "read": Return MIXED_ACCESS_READ
    Case "byref": Return MIXED_ACCESS_BYREF
    Case "write", "read-write", "address", "callee": Return MIXED_ACCESS_OTHER
    End Select
    Return MIXED_ACCESS_INVALID
End Function

Private Function MixedReadWriteSameLocation(ByVal LeftRow As LongInt, _
    ByVal RightRow As LongInt) As Integer
    If LeftRow = 0 OrElse RightRow = 0 OrElse _
       Schema27Value(LeftRow, 11) <> "mapped" OrElse _
       Schema27Value(RightRow, 11) <> "mapped" Then Return 0
    For FieldNumber As Integer = 4 To 10
        If Schema27Value(LeftRow, FieldNumber) <> _
           Schema27Value(RightRow, FieldNumber) Then Return 0
    Next FieldNumber
    Return -1
End Function

Private Function MixedReadWriteExpressionLimit(ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As LongInt
    Dim As LongInt RowIndex = Schema27First("E"), Result
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "mixed read/write expression budget exceeded": Return 0
        Dim As LongInt ExpressionId = Schema27Number(RowIndex, 1)
        If ExpressionId < 1 OrElse ExpressionId > FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES Then
            FailureText = "mixed read/write expression identity is invalid": Return 0
        End If
        If ExpressionId > Result Then Result = ExpressionId
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return Result
End Function

Private Function MixedReadWriteIndexExpressions( _
    ByRef Context As MixedReadWriteContext, ByVal ExpressionLimit As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim Context.Expressions(0 To ExpressionLimit)
    Dim As LongInt RowIndex = Schema27First("E")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt ExpressionId = Schema27Number(RowIndex, 1)
        If ExpressionId < 1 OrElse ExpressionId > ExpressionLimit OrElse _
           Context.Expressions(ExpressionId).RowIndex <> 0 Then
            FailureText = "mixed read/write expression index is inconsistent": Return 0
        End If
        Context.Expressions(ExpressionId).RowIndex = RowIndex
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    RowIndex = Schema27First("EX")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt ExpressionId = Schema27Number(RowIndex, 1)
        If ExpressionId < 1 OrElse ExpressionId > ExpressionLimit OrElse _
           Context.Expressions(ExpressionId).RowIndex = 0 Then
            FailureText = "mixed read/write operation lacks its typed result": Return 0
        End If
        With Context.Expressions(ExpressionId)
            .FamilyText = Schema27Value(RowIndex, 2)
            .OperatorText = Schema27Value(RowIndex, 3)
            .LeftId = Schema27Number(RowIndex, 4)
            .RightId = Schema27Number(RowIndex, 5)
            If (.LeftId > 0 AndAlso (.LeftId >= ExpressionId OrElse _
                .LeftId > ExpressionLimit OrElse _
                Context.Expressions(.LeftId).RowIndex = 0)) OrElse _
               (.RightId > 0 AndAlso (.RightId >= ExpressionId OrElse _
                .RightId > ExpressionLimit OrElse _
                Context.Expressions(.RightId).RowIndex = 0)) Then
                FailureText = "mixed read/write operand graph is inconsistent": Return 0
            End If
        End With
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Private Function MixedReadWriteIndexBindings( _
    ByRef Context As MixedReadWriteContext, ByVal BindingCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim Context.Bindings(0 To BindingCount)
    ReDim Context.PendingBindings(0 To BindingCount)
    ReDim Context.CandidateSymbols(0 To UBound(ContractSymbols))
    ReDim Context.UnsafeSymbols(0 To UBound(ContractSymbols))
    Dim As UByte WriteReceiptSeen(), WriteReceiptValue()
    ReDim WriteReceiptSeen(0 To UBound(ContractSymbols))
    ReDim WriteReceiptValue(0 To UBound(ContractSymbols))
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso _
           Schema27Value(RowIndex, 3) = "direct-source-write" Then
            Dim As LongInt ReceiptSymbol = Schema27Number(RowIndex, 2)
            Dim As String WriteText = Schema27Value(RowIndex, 4)
            If ReceiptSymbol < 1 OrElse _
               ReceiptSymbol > UBound(ContractSymbols) OrElse _
               (WriteText <> "0" AndAlso WriteText <> "1") Then
                FailureText = "mixed read/write direct-write receipt is invalid"
                Return 0
            End If
            Dim As UByte WriteValue = IIf(WriteText = "1", 1, 0)
            If WriteReceiptSeen(ReceiptSymbol) AndAlso _
               WriteReceiptValue(ReceiptSymbol) <> WriteValue Then
                FailureText = "mixed read/write direct-write receipts conflict"
                Return 0
            End If
            WriteReceiptSeen(ReceiptSymbol) = 1
            WriteReceiptValue(ReceiptSymbol) = WriteValue
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        With ContractSymbols(SymbolId)
            If .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso _
               .OriginText = "source" Then
                If WriteReceiptSeen(SymbolId) = 0 Then
                    FailureText = "mixed read/write direct-write receipt is invalid"
                    Return 0
                End If
            End If
        End With
        If MixedReadWriteCandidate(SymbolId) Then _
            Context.CandidateSymbols(SymbolId) = 1
    Next SymbolId

    RowIndex = Schema27First("B")
    Dim As LongInt BindingId
    Do While RowIndex > 0
        WorkLeft -= 1: BindingId += 1
        If WorkLeft < 0 Then Return 0
        If BindingId > BindingCount Then
            FailureText = "mixed read/write binding count is inconsistent": Return 0
        End If
        Context.Bindings(BindingId).RowIndex = RowIndex
        Context.Bindings(BindingId).SymbolId = _
            MixedReadWriteCanonical(Schema27Number(RowIndex, 1))
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If BindingId <> BindingCount Then
        FailureText = "mixed read/write binding count is incomplete": Return 0
    End If

    RowIndex = Schema27First("ACC")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        BindingId = Schema27Number(RowIndex, 1)
        If BindingId < 1 OrElse BindingId > BindingCount Then
            FailureText = "mixed read/write access role is out of range": Return 0
        End If
        Dim As UByte RoleCode = MixedReadWriteAccessCode(Schema27Value(RowIndex, 2))
        If RoleCode = MIXED_ACCESS_INVALID OrElse _
           (Context.Bindings(BindingId).RoleCode <> 0 AndAlso _
            Context.Bindings(BindingId).RoleCode <> RoleCode) Then
            FailureText = "mixed read/write access role is inconsistent": Return 0
        End If
        Context.Bindings(BindingId).RoleCode = RoleCode
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    Dim As LongInt ObservationHeads(), ObservationNext()
    ReDim ObservationHeads(0 To UBound(ContractNodes))
    ReDim ObservationNext(0 To Schema27RowCount)
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 1) = "node" AndAlso _
           Schema27Value(RowIndex, 5) = "source-binding" AndAlso _
           Schema27Value(RowIndex, 3) = "binding" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            BindingId = Schema27Number(RowIndex, 4)
            If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse _
               BindingId < 1 OrElse BindingId > BindingCount Then
                FailureText = "mixed read/write source binding link is invalid": Return 0
            End If
            If Context.Bindings(BindingId).NodeId <> 0 AndAlso _
               Context.Bindings(BindingId).NodeId <> NodeId Then
                Context.UnsafeSymbols(Context.Bindings(BindingId).SymbolId) = 1
            Else
                Context.Bindings(BindingId).NodeId = NodeId
            End If
        ElseIf Schema27Value(RowIndex, 1) = "node" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" AndAlso _
           Schema27Value(RowIndex, 3) = "expression" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            If NodeId < 1 OrElse NodeId > UBound(ObservationHeads) Then
                FailureText = "mixed read/write expression link is invalid": Return 0
            End If
            ObservationNext(RowIndex) = ObservationHeads(NodeId)
            ObservationHeads(NodeId) = RowIndex
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    For BindingId = 1 To BindingCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        With Context.Bindings(BindingId)
            If .SymbolId < 1 OrElse .SymbolId > UBound(Context.CandidateSymbols) OrElse _
               Context.CandidateSymbols(.SymbolId) = 0 OrElse _
               (.RoleCode <> MIXED_ACCESS_READ AndAlso _
                .RoleCode <> MIXED_ACCESS_BYREF) Then Continue For
            Dim As LongInt BindingLocation = Schema27Find( _
                "LOC", "binding", LTrim(Str(BindingId)), "range")
            Dim As String OwnerText = Schema27Value(Schema27Find( _
                "OWN", "binding", LTrim(Str(BindingId))), 3)
            Dim As LongInt ObservationRow
            If .NodeId > 0 Then ObservationRow = ObservationHeads(.NodeId)
            Do While ObservationRow > 0
                WorkLeft -= 1
                If WorkLeft < 0 Then Return 0
                Dim As LongInt ExpressionId = Schema27Number(ObservationRow, 4)
                Dim As SemanticExpressionFact Fact
                If ExpressionId > 0 AndAlso ExpressionId <= UBound(Context.Expressions) AndAlso _
                   SemanticExpressionRead(ExpressionId, Fact) AndAlso _
                   Fact.ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR AndAlso _
                   MixedReadWriteCanonical(Fact.SymbolId) = .SymbolId AndAlso _
                   Schema27Value(Schema27Find("OWN", "expression", _
                       LTrim(Str(ExpressionId))), 3) = OwnerText AndAlso _
                   MixedReadWriteSameLocation(BindingLocation, Schema27Find( _
                       "LOC", "expression", LTrim(Str(ExpressionId)), "range")) Then
                    If .ExpressionId <> 0 AndAlso .ExpressionId <> ExpressionId Then
                        Context.UnsafeSymbols(.SymbolId) = 1
                    ElseIf Context.Expressions(ExpressionId).BindingId <> 0 AndAlso _
                       Context.Expressions(ExpressionId).BindingId <> BindingId Then
                        Context.UnsafeSymbols(.SymbolId) = 1
                    Else
                        .ExpressionId = ExpressionId
                        Context.Expressions(ExpressionId).BindingId = BindingId
                    End If
                End If
                ObservationRow = ObservationNext(ObservationRow)
            Loop
        End With
    Next BindingId
    Return -1
End Function

'' -------------------------------------------------------------------------
'' Selected direct calls and writable formals
'' -------------------------------------------------------------------------

Private Function MixedReadWriteEligibleCall(ByVal CalleeId As LongInt) As Integer
    If CalleeId < 1 OrElse CalleeId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(CalleeId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
           .OriginText <> "source" OrElse .BodyHasOpaqueCode OrElse _
           (.ProcedureAttributes And (FBLINT_SEMANTIC_PROC_ATTRIB_OVERLOADED Or _
            FBLINT_SEMANTIC_PROC_ATTRIB_METHOD Or _
            FBLINT_SEMANTIC_PROC_ATTRIB_VIRTUAL Or _
            FBLINT_SEMANTIC_PROC_ATTRIB_ABSTRACT Or _
            FBLINT_SEMANTIC_PROC_ATTRIB_OPERATOR Or _
            FBLINT_SEMANTIC_PROC_ATTRIB_PROPERTY)) <> 0 Then Return 0
    End With
    Return (Schema27Value(Schema27Find("K", "symbol", _
        LTrim(Str(CalleeId)), "procedure-linkage"), 4) = "basic")
End Function

Private Function MixedReadWriteIndexCalls( _
    ByRef Context As MixedReadWriteContext, ByRef Calls As SemanticCallIndex, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim Context.FirstArgument(0 To UBound(Context.Expressions))
    ReDim Context.Arguments(0 To Calls.NodeCount)

    For Slot As LongInt = 1 To Calls.NodeCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt NodeRow = Calls.Nodes(Slot).RowIndex
        Dim As LongInt ExpressionId = Calls.Nodes(Slot).ExpressionId
        If Schema27Number(NodeRow, 4) <> 9 OrElse _
           Schema27Value(Schema27Find("K", "node", _
               Schema27Value(NodeRow, 1), "call-kind"), 4) <> "direct" OrElse _
           Calls.Nodes(Slot).SourceAmbiguous OrElse ExpressionId < 1 OrElse _
           ExpressionId > UBound(Context.Expressions) Then Continue For
        Dim As LongInt CalleeId = MixedReadWriteCanonical( _
            Schema27Number(NodeRow, 9))
        Dim As SemanticExpressionFact CallFact
        If MixedReadWriteEligibleCall(CalleeId) = 0 OrElse _
           SemanticExpressionRead(ExpressionId, CallFact) = 0 OrElse _
           CallFact.ClassId <> 9 OrElse _
           MixedReadWriteCanonical(CallFact.SymbolId) <> CalleeId Then Continue For
        If Context.Expressions(ExpressionId).CallSlot <> 0 Then
            Context.Expressions(ExpressionId).CallSlot = -1
        Else
            Context.Expressions(ExpressionId).CallSlot = Slot
        End If
    Next Slot

    For ExpressionId As LongInt = 1 To UBound(Context.Expressions)
        Dim As LongInt Slot = Context.Expressions(ExpressionId).CallSlot
        If Slot <= 0 Then Continue For
        Dim As LongInt NodeRow = Calls.Nodes(Slot).RowIndex
        Dim As LongInt CalleeId = MixedReadWriteCanonical(Schema27Number(NodeRow, 9))
        Dim As LongInt ExplicitCount = ContractSymbols(CalleeId).ExplicitCount
        If ExplicitCount < 0 OrElse _
           ExplicitCount > FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS Then
            FailureText = "mixed read/write direct call arity is invalid": Return 0
        End If
        For Ordinal As LongInt = 0 To ExplicitCount - 1
            WorkLeft -= 1
            If WorkLeft < 0 Then Return 0
            Dim As LongInt ArgumentSlot
            Dim As SemanticExpressionFact ArgumentFact
            If SemanticCallArgument(Calls, Slot, CInt(Ordinal), ArgumentSlot, _
               ArgumentFact, WorkLeft, FailureText) = 0 Then Return 0
            Dim As LongInt ParameterIndex = ContractParameterAt(CalleeId, Ordinal)
            If ParameterIndex < 0 OrElse _
               Schema27Number(Calls.Nodes(ArgumentSlot).RowIndex, 9) <> _
               ContractParameters(ParameterIndex).SymbolId Then
                FailureText = "mixed read/write selected formal is inconsistent": Return 0
            End If
            If Schema27Value(Schema27Find("K", "node", _
               LTrim(Str(Schema27Number(Calls.Nodes(ArgumentSlot).RowIndex, 1))), _
               "default-argument"), 4) <> "0" Then
                Context.Expressions(ExpressionId).CallSlot = -1
                Exit For
            End If
            If ArgumentFact.Identity < 1 OrElse _
               ArgumentFact.Identity >= ExpressionId OrElse _
               ArgumentFact.Identity > UBound(Context.Expressions) Then
                FailureText = "mixed read/write call argument graph is inconsistent": Return 0
            End If
            Context.ArgumentCount += 1
            If Context.ArgumentCount > UBound(Context.Arguments) Then
                FailureText = "mixed read/write call argument capacity exceeded": Return 0
            End If
            With Context.Arguments(Context.ArgumentCount)
                .ExpressionId = ArgumentFact.Identity
                .ParameterId = ContractParameters(ParameterIndex).SymbolId
                .VariableId = ContractParameters(ParameterIndex).VariableId
                .ModeText = ContractParameters(ParameterIndex).ModeText
                .NextArgument = Context.FirstArgument(ExpressionId)
            End With
            Context.FirstArgument(ExpressionId) = Context.ArgumentCount
        Next Ordinal
    Next ExpressionId
    Return -1
End Function

Private Function MixedReadWriteCallWrites(ByVal ExpressionId As LongInt, _
    ByVal SymbolId As LongInt, ByRef Context As MixedReadWriteContext, _
    ByRef WorkLeft As LongInt) As Integer
    If ExpressionId < 1 OrElse ExpressionId > UBound(Context.Expressions) OrElse _
       Context.Expressions(ExpressionId).CallSlot <= 0 Then Return 0
    Dim As LongInt ArgumentIndex = Context.FirstArgument(ExpressionId)
    Do While ArgumentIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 OrElse ArgumentIndex > Context.ArgumentCount Then Return 0
        With Context.Arguments(ArgumentIndex)
            If .ModeText = "byref" AndAlso .VariableId > 0 AndAlso _
               Schema27Value(Schema27Find("K", "symbol", _
                   LTrim(Str(.VariableId)), "direct-source-write"), 4) = "1" AndAlso _
               .ExpressionId > 0 AndAlso _
               .ExpressionId <= UBound(Context.Expressions) Then
                Dim As LongInt BindingId = _
                    Context.Expressions(.ExpressionId).BindingId
                If BindingId > 0 AndAlso _
                   Context.Bindings(BindingId).RoleCode = MIXED_ACCESS_BYREF AndAlso _
                   Context.Bindings(BindingId).SymbolId = SymbolId AndAlso _
                   Context.UnsafeSymbols(SymbolId) = 0 Then Return -1
            End If
            ArgumentIndex = .NextArgument
        End With
    Loop
    Return 0
End Function

'' -------------------------------------------------------------------------
'' Sibling traversal
'' -------------------------------------------------------------------------

Private Function MixedReadWriteContainsWrite(ByVal ExpressionId As LongInt, _
    ByVal SymbolId As LongInt, ByRef Context As MixedReadWriteContext, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MIXED_RECURSION_LIMIT OrElse _
       ExpressionId < 1 OrElse ExpressionId > UBound(Context.Expressions) Then Return 0
    If MixedReadWriteCallWrites(ExpressionId, SymbolId, Context, WorkLeft) Then _
        Return -1
    With Context.Expressions(ExpressionId)
        If .LeftId > 0 AndAlso MixedReadWriteContainsWrite( _
           .LeftId, SymbolId, Context, WorkLeft, Depth + 1) Then Return -1
        If .RightId > 0 AndAlso MixedReadWriteContainsWrite( _
           .RightId, SymbolId, Context, WorkLeft, Depth + 1) Then Return -1
    End With
    Dim As LongInt ArgumentIndex = Context.FirstArgument(ExpressionId)
    Do While ArgumentIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 OrElse ArgumentIndex > Context.ArgumentCount Then Return 0
        If MixedReadWriteContainsWrite(Context.Arguments(ArgumentIndex).ExpressionId, _
           SymbolId, Context, WorkLeft, Depth + 1) Then Return -1
        ArgumentIndex = Context.Arguments(ArgumentIndex).NextArgument
    Loop
    Return 0
End Function

Private Sub MixedReadWriteCollectReads(ByVal ReadRoot As LongInt, _
    ByVal WriteRoot As LongInt, ByRef Context As MixedReadWriteContext, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0)
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MIXED_RECURSION_LIMIT OrElse _
       ReadRoot < 1 OrElse ReadRoot > UBound(Context.Expressions) Then Exit Sub
    Dim As LongInt BindingId = Context.Expressions(ReadRoot).BindingId
    If BindingId > 0 AndAlso Context.Bindings(BindingId).RoleCode = MIXED_ACCESS_READ Then
        Dim As LongInt SymbolId = Context.Bindings(BindingId).SymbolId
        If SymbolId > 0 AndAlso SymbolId <= UBound(Context.CandidateSymbols) AndAlso _
           Context.CandidateSymbols(SymbolId) AndAlso _
           Context.UnsafeSymbols(SymbolId) = 0 AndAlso _
           MixedReadWriteContainsWrite(WriteRoot, SymbolId, Context, WorkLeft) Then _
            Context.PendingBindings(BindingId) = 1
    End If
    With Context.Expressions(ReadRoot)
        If .LeftId > 0 Then MixedReadWriteCollectReads _
            .LeftId, WriteRoot, Context, WorkLeft, Depth + 1
        If .RightId > 0 Then MixedReadWriteCollectReads _
            .RightId, WriteRoot, Context, WorkLeft, Depth + 1
    End With
    Dim As LongInt ArgumentIndex = Context.FirstArgument(ReadRoot)
    Do While ArgumentIndex > 0 AndAlso WorkLeft >= 0
        MixedReadWriteCollectReads Context.Arguments(ArgumentIndex).ExpressionId, _
            WriteRoot, Context, WorkLeft, Depth + 1
        ArgumentIndex = Context.Arguments(ArgumentIndex).NextArgument
    Loop
End Sub

Private Sub MixedReadWriteAnalyze(ByRef Context As MixedReadWriteContext, _
    ByRef WorkLeft As LongInt)
    For ExpressionId As LongInt = 1 To UBound(Context.Expressions)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        With Context.Expressions(ExpressionId)
            If .FamilyText = "binary" AndAlso .LeftId > 0 AndAlso _
               .RightId > 0 AndAlso .OperatorText <> "logical-and" AndAlso _
               .OperatorText <> "logical-or" Then
                MixedReadWriteCollectReads .LeftId, .RightId, Context, WorkLeft
                MixedReadWriteCollectReads .RightId, .LeftId, Context, WorkLeft
            End If
        End With
        Dim As LongInt LeftArgument = Context.FirstArgument(ExpressionId)
        Do While LeftArgument > 0 AndAlso WorkLeft >= 0
            Dim As LongInt RightArgument = Context.FirstArgument(ExpressionId)
            Do While RightArgument > 0 AndAlso WorkLeft >= 0
                WorkLeft -= 1
                If LeftArgument <> RightArgument Then _
                    MixedReadWriteCollectReads _
                        Context.Arguments(LeftArgument).ExpressionId, _
                        Context.Arguments(RightArgument).ExpressionId, _
                        Context, WorkLeft
                RightArgument = Context.Arguments(RightArgument).NextArgument
            Loop
            LeftArgument = Context.Arguments(LeftArgument).NextArgument
        Loop
    Next ExpressionId
End Sub

'' -------------------------------------------------------------------------
'' Public rule entry point
'' -------------------------------------------------------------------------

Sub RunSemanticMixedReadWriteChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse _
       RuleIsEnabled(MIXED_READ_WRITE_RULE_ID, _
           MIXED_READ_WRITE_CATEGORY) = 0 Then Exit Sub
    Dim As String FailureText
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        FailureText = "mixed read/write checks require a complete current compiler model"
    Else
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            Dim As String ModuleText = LTrim(Str(ModuleOrdinal))
            Dim As String Required(0 To 7) = {"typed-source-expressions", _
                "parsed-expression-origins", "selected-call-argument-inputs", _
                "formal-passing-modes", "direct-source-writes", _
                "procedure-linkage", "bound-expression-symbols", _
                "source-operand-graph"}
            For FeatureIndex As Integer = 0 To UBound(Required)
                Dim As String Availability = Schema27Value(Schema27Find( _
                    "CAP", ModuleText, Required(FeatureIndex)), 3)
                If Availability = "unavailable" OrElse Len(Availability) = 0 Then
                    FailureText = "mixed read/write semantic observations are unavailable"
                    Exit For
                End If
            Next FeatureIndex
            If Len(FailureText) Then Exit For
            If Schema27Value(Schema27Find("CAP", ModuleText, _
               "source-access-roles"), 3) = "unavailable" OrElse _
               Schema27Value(Schema27Find("CAP", ModuleText, _
               "expression-node-links"), 3) = "unavailable" Then
                FailureText = "mixed read/write source links are unavailable"
                Exit For
            End If
        Next ModuleOrdinal
    End If
    If Len(FailureText) Then
        MixedReadWriteFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    Dim As LongInt WorkLeft = FormalSpanWorkBudget()
    Dim As LongInt ExpressionLimit = MixedReadWriteExpressionLimit( _
        WorkLeft, FailureText)
    Dim As LongInt BindingCount = Schema27Count("B")
    If ExpressionLimit = 0 AndAlso Len(FailureText) = 0 AndAlso _
       Schema27Count("E") = 0 Then Exit Sub
    If ExpressionLimit < 1 OrElse BindingCount < 0 OrElse _
       BindingCount > FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES Then
        If Len(FailureText) = 0 Then FailureText = _
            "mixed read/write model dimensions are invalid"
        MixedReadWriteFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    Dim As MixedReadWriteContext Context
    If MixedReadWriteIndexExpressions(Context, ExpressionLimit, _
       WorkLeft, FailureText) = 0 OrElse _
       MixedReadWriteIndexBindings(Context, BindingCount, _
       WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then FailureText = _
            "mixed read/write source indexing budget exceeded"
        MixedReadWriteFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    Dim As SemanticCallIndex Calls
    If SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 OrElse _
       MixedReadWriteIndexCalls(Context, Calls, WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then FailureText = _
            "mixed read/write call indexing budget exceeded"
        MixedReadWriteFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    MixedReadWriteAnalyze Context, WorkLeft
    If WorkLeft < 0 Then
        MixedReadWriteFailure "fb-linter: mixed read/write analysis budget exceeded for " + RootPath
        Exit Sub
    End If

    Dim As FormalSpanFinding Pending()
    ReDim Pending(0 To 31)
    Dim As LongInt PendingCount
    For BindingId As LongInt = 1 To BindingCount
        If Context.PendingBindings(BindingId) = 0 Then Continue For
        WorkLeft -= 1
        If WorkLeft < 0 OrElse PendingCount >= MIXED_FINDING_LIMIT Then Exit For
        Dim As LongInt ExpressionId = Context.Bindings(BindingId).ExpressionId
        Dim As SemanticExpressionFact Fact
        Dim As SemanticExpressionOrigin Origin
        If SemanticExpressionRead(ExpressionId, Fact) = 0 OrElse _
           SemanticExpressionGetOrigin(Fact, Origin, WorkLeft) = 0 OrElse _
           Origin.HasPhysicalRange = 0 Then
            FailureText = "mixed read/write reporting origin is unavailable"
            Exit For
        End If
        If PendingCount > UBound(Pending) Then _
            ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
        With Pending(PendingCount)
            .Path = Origin.Path
            .LineNumber = CInt(Origin.LineNumber)
            .ColumnNumber = CInt(Origin.ColumnNumber)
            .NameText = ContractSymbols(Context.Bindings(BindingId).SymbolId).NameText
        End With
        PendingCount += 1
    Next BindingId
    If WorkLeft < 0 OrElse PendingCount >= MIXED_FINDING_LIMIT Then _
        FailureText = "mixed read/write finding budget exceeded"
    If Len(FailureText) Then
        MixedReadWriteFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt FileRow = Schema27First("FILE"), ByteCount
    Dim As Integer FileCount
    Do While FileRow > 0 AndAlso PendingCount > 0
        If VerifyFormalSpanFile(FileRow, VerifiedFiles(), FileCount, _
           ByteCount, WorkLeft, FailureText) = 0 Then Exit Do
        FileRow = Schema27Rows(FileRow).NextTag
    Loop
    If Len(FailureText) OrElse WorkLeft < 0 Then
        If Len(FailureText) = 0 Then FailureText = _
            "mixed read/write source verification failed"
        MixedReadWriteFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        Dim As String MessageText = "This ordinary expression reads local '" + _
            Pending(Slot).NameText + "' in one operand and writes it through a ByRef call in another; split the operations so the result does not depend on operand evaluation order."
        If PlanFindingPublication(Pending(Slot).Path, Pending(Slot).LineNumber, _
           Pending(Slot).ColumnNumber, MIXED_READ_WRITE_RULE_ID, _
           MessageText) = 0 Then Exit For
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        MixedReadWriteFailure "fb-linter: mixed read/write publication budget exceeded for " + RootPath
        Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        Dim As String MessageText = "This ordinary expression reads local '" + _
            Pending(Slot).NameText + "' in one operand and writes it through a ByRef call in another; split the operations so the result does not depend on operand evaluation order."
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, _
            Pending(Slot).ColumnNumber, MIXED_READ_WRITE_RULE_ID, _
            MessageText, MIXED_READ_WRITE_CATEGORY, SEVERITY_WARNING
    Next Slot
End Sub

#EndIf
'' end of fb_linter_mixed_read_write_rules.bi
