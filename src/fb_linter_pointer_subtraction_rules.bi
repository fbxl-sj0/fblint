''
'' Project: fb-linter
'' File: fb_linter_pointer_subtraction_rules.bi
'' Purpose: Detect pointer distances between provably disjoint storage objects.
'' Responsibilities: Original pointer operands, concrete backing-object paths,
'' local alias propagation, control-flow joins and exact source sites.
'' This file intentionally does NOT apply C undefined-behavior rules to
'' FreeBASIC, infer heap aliases or guess through integer-erased addresses.
''
'' Targets: Native FreeBASIC host build; lint subjects use shared target options.
'' Module API: Internal include surface for the linter build; not a standalone library interface.
'' This file intentionally does NOT contain:
''     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_POINTER_SUBTRACTION_RULES_BI
#Define FB_LINTER_POINTER_SUBTRACTION_RULES_BI

Const POINTER_SUBTRACTION_UNKNOWN As LongInt = -1
Const POINTER_SUBTRACTION_MULTIPLE As LongInt = -2
Const POINTER_SUBTRACTION_NODE_CLASS_ARGUMENT As LongInt = 22
Const POINTER_SUBTRACTION_NODE_CLASS_INDEX As LongInt = 18
Const POINTER_SUBTRACTION_NODE_CLASS_FIELD As LongInt = 19

#Ifdef FBLINT_POINTER_SUBTRACTION_TEST_ORIGIN_LIMIT
#If FBLINT_POINTER_SUBTRACTION_TEST_ORIGIN_LIMIT < 1
#Error FBLINT_POINTER_SUBTRACTION_TEST_ORIGIN_LIMIT must be positive
#EndIf
Const POINTER_SUBTRACTION_ORIGIN_LIMIT As LongInt = _
    FBLINT_POINTER_SUBTRACTION_TEST_ORIGIN_LIMIT
#Else
Const POINTER_SUBTRACTION_ORIGIN_LIMIT As LongInt = 4096
#EndIf

#Ifdef FBLINT_POINTER_SUBTRACTION_TEST_SITE_LIMIT
#If FBLINT_POINTER_SUBTRACTION_TEST_SITE_LIMIT < 1
#Error FBLINT_POINTER_SUBTRACTION_TEST_SITE_LIMIT must be positive
#EndIf
Const POINTER_SUBTRACTION_SITE_LIMIT As LongInt = _
    FBLINT_POINTER_SUBTRACTION_TEST_SITE_LIMIT
#Else
Const POINTER_SUBTRACTION_SITE_LIMIT As LongInt = 4096
#EndIf

#Ifdef FBLINT_POINTER_SUBTRACTION_TEST_STATE_CELL_LIMIT
#If FBLINT_POINTER_SUBTRACTION_TEST_STATE_CELL_LIMIT < 1
#Error FBLINT_POINTER_SUBTRACTION_TEST_STATE_CELL_LIMIT must be positive
#EndIf
Const POINTER_SUBTRACTION_STATE_CELL_LIMIT As LongInt = _
    FBLINT_POINTER_SUBTRACTION_TEST_STATE_CELL_LIMIT
#Else
Const POINTER_SUBTRACTION_STATE_CELL_LIMIT As LongInt = 262144
#EndIf

#Ifdef FBLINT_POINTER_SUBTRACTION_TEST_WORK_LIMIT
#If FBLINT_POINTER_SUBTRACTION_TEST_WORK_LIMIT < 1
#Error FBLINT_POINTER_SUBTRACTION_TEST_WORK_LIMIT must be positive
#EndIf
Const POINTER_SUBTRACTION_WORK_LIMIT As LongInt = _
    FBLINT_POINTER_SUBTRACTION_TEST_WORK_LIMIT
#Else
Const POINTER_SUBTRACTION_WORK_LIMIT As LongInt = _
    64 * FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES
#EndIf

Const POINTER_SUBTRACTION_KEY_LIMIT As Integer = 4096

Type PointerSubtractionContext
    Blocks(Any) As CompilerControlBlock
    Heads(Any) As LongInt
    NextEdges(Any) As LongInt
    FirstBlocks(Any) As LongInt
    NextBlocks(Any) As LongInt
    Reachable(Any) As LongInt
    UnknownPhases(Any) As UByte
    ExpressionNodes(Any) As LongInt
    ExpressionAmbiguous(Any) As UByte
    DirectOrigins(Any) As LongInt
    NodeOrigins(Any) As LongInt
    CandidatePhases(Any) As LongInt
    CandidateUnstable(Any) As UByte
    OriginKeys(Any) As String
    OriginCount As LongInt
    SiteHeads(Any) As LongInt
    SiteNext(Any) As LongInt
    SiteExpressionIds(Any) As LongInt
    SiteNodes(Any) As LongInt
    SiteLeftIds(Any) As LongInt
    SiteRightIds(Any) As LongInt
    SitePhases(Any) As LongInt
    SitePaths(Any) As String
    SiteLines(Any) As LongInt
    SiteColumns(Any) As LongInt
    SiteFindings(Any) As UByte
    SiteCount As LongInt
End Type

Declare Function PointerSubtractionExpressionOrigin(ByVal ExpressionId As LongInt, _
    CandidateSlots() As LongInt, State() As LongInt, _
    ByRef Context As PointerSubtractionContext, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0) As LongInt

Declare Function PointerSubtractionNativeOrigin(ByVal NodeId As LongInt, _
    CandidateSlots() As LongInt, State() As LongInt, _
    ByRef Context As PointerSubtractionContext, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0) As LongInt

Declare Sub PointerSubtractionEvaluate(ByVal NodeId As LongInt, _
    CandidateSlots() As LongInt, ByVal CandidateCount As LongInt, _
    State() As LongInt, ByRef Context As PointerSubtractionContext, _
    ByRef WorkLeft As LongInt, ByVal Publish As Integer, _
    ByVal Depth As Integer = 0)

'' -------------------------------------------------------------------------
'' Exact source-expression and native-node relationships
'' -------------------------------------------------------------------------

Private Function PointerSubtractionCanonicalSymbol(ByVal SymbolId As LongInt) _
    As LongInt
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    Dim As LongInt CanonicalId = ContractSymbols(SymbolId).CanonicalId
    If CanonicalId < 1 OrElse CanonicalId > UBound(ContractSymbols) Then _
        Return 0
    Return CanonicalId
End Function

Private Function PointerSubtractionExpressionNodeMatches( _
    ByVal NodeId As LongInt, ByVal ExpressionRow As LongInt) As Integer
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse _
       ExpressionRow < 1 OrElse ExpressionRow > Schema27RowCount Then Return 0
    With ContractNodes(NodeId)
        If .ClassId <> Schema27Number(ExpressionRow, 8) OrElse _
           .DataTypeId <> Schema27Number(ExpressionRow, 12) Then Return 0
        Dim As LongInt ExpressionSubtype = _
            PointerSubtractionCanonicalSymbol(Schema27Number(ExpressionRow, 14))
        If Schema27Number(ExpressionRow, 14) = 0 Then
            If .SubTypeId <> 0 Then Return 0
        ElseIf ExpressionSubtype = 0 OrElse .SubTypeId <> ExpressionSubtype Then
            Return 0
        End If
        Dim As LongInt ExpressionSymbol = Schema27Number(ExpressionRow, 13)
        If ExpressionSymbol > 0 Then
            ExpressionSymbol = _
                PointerSubtractionCanonicalSymbol(ExpressionSymbol)
            If ExpressionSymbol = 0 OrElse .SymbolId <> ExpressionSymbol Then _
                Return 0
        End If
    End With
    Return -1
End Function

Private Function PointerSubtractionIndexExpressionNodes( _
    ByVal MaxExpressionId As LongInt, _
    ByRef Context As PointerSubtractionContext, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    ReDim Context.ExpressionNodes(0 To MaxExpressionId)
    ReDim Context.ExpressionAmbiguous(0 To MaxExpressionId)
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then
            FailureText = "pointer subtraction expression-node budget exceeded"
            Return 0
        End If
        If Schema27Value(RowIndex, 1) = "node" AndAlso _
           Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            Dim As LongInt ExpressionId = Schema27Number(RowIndex, 4)
            If ExpressionId < 1 OrElse ExpressionId > MaxExpressionId OrElse _
               NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then
                FailureText = _
                    "pointer subtraction source relationship is out of range"
                Return 0
            End If
            Dim As LongInt ExpressionRow = _
                Schema27Find("E", LTrim(Str(ExpressionId)))
            If PointerSubtractionExpressionNodeMatches(NodeId, _
               ExpressionRow) Then
                If Context.ExpressionNodes(ExpressionId) = 0 Then
                    Context.ExpressionNodes(ExpressionId) = NodeId
                ElseIf Context.ExpressionNodes(ExpressionId) <> NodeId Then
                    Context.ExpressionAmbiguous(ExpressionId) = 1
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

'' -------------------------------------------------------------------------
'' Concrete backing-object paths
'' -------------------------------------------------------------------------

Private Function PointerSubtractionBaseSymbolKey(ByVal SymbolId As LongInt) _
    As String
    SymbolId = PointerSubtractionCanonicalSymbol(SymbolId)
    If SymbolId = 0 Then Return ""
    With ContractSymbols(SymbolId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
           .OriginText <> "source" Then Return ""
        Dim As LongInt RejectedAttributes = _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC
        If (.Attributes And RejectedAttributes) <> 0 Then Return ""
    End With
    Return "object:" + LTrim(Str(SymbolId))
End Function

Private Function PointerSubtractionFieldPart(ByVal SymbolId As LongInt) _
    As String
    SymbolId = PointerSubtractionCanonicalSymbol(SymbolId)
    If SymbolId = 0 OrElse _
       ContractSymbols(SymbolId).ClassId <> _
       FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD Then Return ""
    Return "field:" + LTrim(Str(SymbolId))
End Function

Private Function PointerSubtractionNativeStorageKey(ByVal NodeId As LongInt, _
    ByRef Context As PointerSubtractionContext, ByRef WorkLeft As LongInt, _
    ByVal Receiver As Integer = 0, ByVal Depth As Integer = 0) As String
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then
        WorkLeft = -1
        Return ""
    End If
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return ""
    With ContractNodes(NodeId)
        Select Case .ClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_CONV
            Return PointerSubtractionNativeStorageKey(.LeftId, Context, _
                WorkLeft, Receiver, Depth + 1)
        Case FBLINT_SEMANTIC_NODE_CLASS_ADDROF
            ' Array-storage receivers are compiler address snapshots whose
            ' child is the concrete aggregate instance.
            Return PointerSubtractionNativeStorageKey(.LeftId, Context, _
                WorkLeft, -1, Depth + 1)
        Case FBLINT_SEMANTIC_NODE_CLASS_VAR
            If Receiver = 0 AndAlso .ByteOffset <> 0 Then Return ""
            Return PointerSubtractionBaseSymbolKey(.SymbolId)
        Case POINTER_SUBTRACTION_NODE_CLASS_INDEX
            Dim As LongInt SymbolId = _
                PointerSubtractionCanonicalSymbol(.SymbolId)
            If SymbolId = 0 Then Return ""
            If ContractSymbols(SymbolId).ClassId = _
               FBLINT_SEMANTIC_SYMBOL_CLASS_VAR Then
                Return PointerSubtractionBaseSymbolKey(SymbolId)
            End If
            If ContractSymbols(SymbolId).ClassId = _
               FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD Then
                Dim As String ReceiverKey = _
                    PointerSubtractionNativeStorageKey(.LeftId, Context, _
                        WorkLeft, -1, Depth + 1)
                Dim As String FieldPart = _
                    PointerSubtractionFieldPart(SymbolId)
                If Len(ReceiverKey) = 0 OrElse Len(FieldPart) = 0 Then Return ""
                Return ReceiverKey + "/" + FieldPart
            End If
        Case POINTER_SUBTRACTION_NODE_CLASS_FIELD
            Dim As String ReceiverKey = _
                PointerSubtractionNativeStorageKey(.LeftId, Context, _
                    WorkLeft, -1, Depth + 1)
            Dim As String FieldPart = _
                PointerSubtractionFieldPart(.SymbolId)
            If Len(ReceiverKey) = 0 OrElse Len(FieldPart) = 0 Then Return ""
            Return ReceiverKey + "/" + FieldPart
        End Select
    End With
    Return ""
End Function

Private Function PointerSubtractionArrayStorageRow( _
    ByVal ExpressionId As LongInt, ByRef WorkLeft As LongInt) As LongInt
    Dim As Integer Depth
    Do While Depth <= MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt ExpressionRow = _
            Schema27Find("E", LTrim(Str(ExpressionId)))
        If ExpressionRow = 0 Then Return 0
        Dim As String IdentityText = LTrim(Str(ExpressionId))
        If Schema27Find("K", "expression", IdentityText, _
           "array-storage-symbol") > 0 Then Return ExpressionRow
        Dim As LongInt LinkRow = Schema27Alias(Schema27Key( _
            "expression-predecessor", IdentityText))
        If LinkRow = 0 Then Return 0
        Dim As LongInt PreviousId = Schema27Number(LinkRow, 4)
        Dim As LongInt PreviousRow = _
            Schema27Find("E", LTrim(Str(PreviousId)))
        If PreviousId < 1 OrElse PreviousId >= ExpressionId OrElse _
           PreviousRow = 0 OrElse _
           Schema27Rows(PreviousRow).ModuleOrdinal <> _
               Schema27Rows(ExpressionRow).ModuleOrdinal OrElse _
           Schema27Value(PreviousRow, 8) <> _
               Schema27Value(ExpressionRow, 8) OrElse _
           Schema27Value(PreviousRow, 12) <> _
               Schema27Value(ExpressionRow, 12) OrElse _
           Schema27Value(PreviousRow, 13) <> _
               Schema27Value(ExpressionRow, 13) OrElse _
           Schema27Value(PreviousRow, 14) <> _
               Schema27Value(ExpressionRow, 14) Then Return 0
        ExpressionId = PreviousId
        Depth += 1
    Loop
    WorkLeft = -1
    Return 0
End Function

Private Function PointerSubtractionExpressionStorageKey( _
    ByVal ExpressionId As LongInt, ByRef Context As PointerSubtractionContext, _
    ByRef WorkLeft As LongInt) As String
    Dim As LongInt ExpressionRow = _
        Schema27Find("E", LTrim(Str(ExpressionId)))
    If ExpressionRow = 0 Then Return ""
    If Schema27Number(ExpressionRow, 8) = _
       FBLINT_SEMANTIC_NODE_CLASS_VAR Then
        Dim As LongInt BindingRow = Schema27Find("K", "expression", _
            LTrim(Str(ExpressionId)), "bound-value-symbol")
        If BindingRow > 0 Then _
            Return PointerSubtractionBaseSymbolKey( _
                Schema27Number(BindingRow, 4))
    End If
    Dim As LongInt ArrayRow = _
        PointerSubtractionArrayStorageRow(ExpressionId, WorkLeft)
    If WorkLeft < 0 Then Return ""
    If ArrayRow > 0 Then
        Dim As String IdentityText = Schema27Value(ArrayRow, 1)
        Dim As LongInt SymbolId = ExpressionReceiptNumber(IdentityText, _
            "array-storage-symbol")
        Dim As String KindText = ExpressionReceiptProperty(IdentityText, _
            "array-storage-kind")
        If KindText = "variable" Then
            Return PointerSubtractionBaseSymbolKey(SymbolId)
        ElseIf KindText = "field" Then
            Dim As LongInt ReceiverId = ExpressionReceiptNumber(IdentityText, _
                "array-storage-receiver")
            Dim As String ReceiverKey = _
                PointerSubtractionNativeStorageKey(ReceiverId, Context, _
                    WorkLeft, -1)
            Dim As String FieldPart = _
                PointerSubtractionFieldPart(SymbolId)
            If Len(ReceiverKey) > 0 AndAlso Len(FieldPart) > 0 Then _
                Return ReceiverKey + "/" + FieldPart
            Return ""
        End If
        Return ""
    End If
    If ExpressionId > UBound(Context.ExpressionNodes) OrElse _
       Context.ExpressionAmbiguous(ExpressionId) Then Return ""
    Return PointerSubtractionNativeStorageKey( _
        Context.ExpressionNodes(ExpressionId), Context, WorkLeft)
End Function

Private Function PointerSubtractionFindOrigin(ByRef KeyText As String, _
    ByRef Context As PointerSubtractionContext, ByRef WorkLeft As LongInt) _
    As LongInt
    If Len(KeyText) = 0 OrElse Len(KeyText) > POINTER_SUBTRACTION_KEY_LIMIT Then _
        Return 0
    For OriginId As LongInt = 1 To Context.OriginCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Context.OriginKeys(OriginId) = KeyText Then Return OriginId
    Next OriginId
    Return 0
End Function

Private Function PointerSubtractionRegisterOrigin(ByRef KeyText As String, _
    ByRef Context As PointerSubtractionContext, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As LongInt
    Dim As LongInt OriginId = _
        PointerSubtractionFindOrigin(KeyText, Context, WorkLeft)
    If WorkLeft < 0 Then
        FailureText = "pointer subtraction origin lookup budget exceeded"
        Return 0
    End If
    If OriginId > 0 OrElse Len(KeyText) = 0 Then Return OriginId
    If Len(KeyText) > POINTER_SUBTRACTION_KEY_LIMIT Then
        FailureText = "pointer subtraction storage path limit exceeded"
        Return 0
    End If
    If Context.OriginCount >= POINTER_SUBTRACTION_ORIGIN_LIMIT Then
        FailureText = "pointer subtraction origin limit exceeded"
        Return 0
    End If
    Context.OriginCount += 1
    Context.OriginKeys(Context.OriginCount) = KeyText
    Return Context.OriginCount
End Function

Private Function PointerSubtractionIndexOrigins( _
    ByVal MaxExpressionId As LongInt, _
    ByRef Context As PointerSubtractionContext, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    ReDim Context.DirectOrigins(0 To MaxExpressionId)
    ReDim Context.NodeOrigins(0 To UBound(ContractNodes))
    ReDim Context.OriginKeys(0 To POINTER_SUBTRACTION_ORIGIN_LIMIT)
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then
            FailureText = "pointer subtraction origin indexing budget exceeded"
            Return 0
        End If
        If Schema27Value(RowIndex, 1) = "expression" AndAlso _
           Schema27Value(RowIndex, 3) = "pointer-address-kind" Then
            Dim As String KindText = Schema27Value(RowIndex, 4)
            If KindText = "address-of" OrElse KindText = "varptr" Then
                Dim As LongInt ExpressionId = Schema27Number(RowIndex, 2)
                If ExpressionId < 1 OrElse ExpressionId > MaxExpressionId Then
                    FailureText = _
                        "pointer subtraction address expression is out of range"
                    Return 0
                End If
                Dim As String IdentityText = LTrim(Str(ExpressionId))
                Dim As String TemporaryText = ExpressionReceiptProperty( _
                    IdentityText, "pointer-address-temporary")
                If TemporaryText <> "0" AndAlso TemporaryText <> "1" Then
                    FailureText = _
                        "pointer subtraction address receipt is incomplete"
                    Return 0
                End If
                If TemporaryText = "0" Then
                    Dim As LongInt OperandId = ExpressionReceiptNumber( _
                        IdentityText, "pointer-address-operand")
                    If OperandId < 1 OrElse OperandId > MaxExpressionId OrElse _
                       Schema27Find("E", LTrim(Str(OperandId))) = 0 Then
                        FailureText = _
                            "pointer subtraction address operand is incomplete"
                        Return 0
                    End If
                    Dim As String KeyText = _
                        PointerSubtractionExpressionStorageKey(OperandId, _
                            Context, WorkLeft)
                    If WorkLeft < 0 Then
                        FailureText = _
                            "pointer subtraction storage indexing budget exceeded"
                        Return 0
                    End If
                    Dim As LongInt OriginId = PointerSubtractionRegisterOrigin( _
                        KeyText, Context, WorkLeft, FailureText)
                    If Len(FailureText) > 0 Then Return 0
                    Context.DirectOrigins(ExpressionId) = OriginId
                    If OriginId > 0 AndAlso _
                       Context.ExpressionAmbiguous(ExpressionId) = 0 Then
                        Dim As LongInt NodeId = _
                            Context.ExpressionNodes(ExpressionId)
                        If NodeId > 0 Then
                            If Context.NodeOrigins(NodeId) = 0 Then
                                Context.NodeOrigins(NodeId) = OriginId
                            ElseIf Context.NodeOrigins(NodeId) <> OriginId Then
                                FailureText = _
                                    "pointer subtraction address origin is ambiguous"
                                Return 0
                            End If
                        End If
                    End If
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Private Function PointerSubtractionOriginsDisjoint(ByVal LeftOrigin As LongInt, _
    ByVal RightOrigin As LongInt, _
    ByRef Context As PointerSubtractionContext) As Integer
    If LeftOrigin < 1 OrElse RightOrigin < 1 OrElse _
       LeftOrigin > Context.OriginCount OrElse _
       RightOrigin > Context.OriginCount OrElse _
       LeftOrigin = RightOrigin Then Return 0
    Dim As String LeftKey = Context.OriginKeys(LeftOrigin)
    Dim As String RightKey = Context.OriginKeys(RightOrigin)
    ' A containing object and one of its subobjects share the same backing
    ' region for this conservative check. Different sibling paths do not.
    If Left(LeftKey, Len(RightKey) + 1) = RightKey + "/" OrElse _
       Left(RightKey, Len(LeftKey) + 1) = LeftKey + "/" Then Return 0
    Return -1
End Function

'' -------------------------------------------------------------------------
'' Original pointer-subtraction sites
'' -------------------------------------------------------------------------

' Compound assignment can produce a selected address-calculation BOP at the
' assignment token. Its exact source operator and operands live in the
' validated assignment-input record, not a standalone expression EX row.
Private Function PointerSubtractionCompoundAnchorIsNonSubtraction( _
    ByVal ExpressionId As LongInt, ByVal OwnerRow As LongInt, _
    ByVal StatementRow As LongInt, ByRef Context As PointerSubtractionContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If ExpressionId < 1 OrElse ExpressionId > UBound(Context.ExpressionNodes) OrElse _
       Context.ExpressionNodes(ExpressionId) > 0 OrElse _
       Context.ExpressionAmbiguous(ExpressionId) Then Return 0
    If OwnerRow < 1 OrElse OwnerRow > Schema27RowCount OrElse _
       StatementRow < 1 OrElse StatementRow > Schema27RowCount Then Return 0
    Dim As LongInt StatementId = Schema27Number(OwnerRow, 3)
    If StatementId < 1 OrElse Schema27Number(StatementRow, 1) <> StatementId Then Return 0
    Dim As LongInt ExpressionLocation = Schema27Find( _
        "LOC", "expression", LTrim(Str(ExpressionId)), "range")
    If ExpressionLocation = 0 OrElse Schema27Value(ExpressionLocation, 11) <> "mapped" Then Return 0
    Dim As String StatementText = LTrim(Str(StatementId))
    Dim As String OwnerText = Schema27Value(StatementRow, 4)
    Dim As LongInt CountRow = Schema27Find("K", "symbol", OwnerText, _
        "assignment-count:" + StatementText)
    If CountRow = 0 Then Return 0
    Dim As LongInt AssignmentCount
    If FblintParseSemanticInteger(Schema27Value(CountRow, 4), AssignmentCount) = 0 OrElse _
       AssignmentCount < 0 OrElse AssignmentCount > Schema27RowCount Then Return 0
    Dim As Integer MatchedAssignment, NonSubtractAssignment
    For Ordinal As LongInt = 1 To AssignmentCount
        WorkLeft -= 1
        If WorkLeft < 0 Then
            FailureText = "pointer subtraction assignment relationship budget exceeded"
            Return 0
        End If
        Dim As String RoleText = "assignment-operator:" + LTrim(Str(Ordinal))
        Dim As LongInt AssignmentLocation = Schema27Find( _
            "LOC", "statement", StatementText, RoleText)
        If AssignmentLocation = 0 OrElse Schema27Value(AssignmentLocation, 11) <> "mapped" Then Continue For
        If Schema27Value(AssignmentLocation, 4) <> Schema27Value(ExpressionLocation, 4) OrElse _
           Schema27Value(AssignmentLocation, 5) <> Schema27Value(ExpressionLocation, 5) OrElse _
           Schema27Value(AssignmentLocation, 6) <> Schema27Value(ExpressionLocation, 6) OrElse _
           Schema27Value(AssignmentLocation, 7) <> Schema27Value(ExpressionLocation, 7) OrElse _
           Schema27Value(AssignmentLocation, 8) <> Schema27Value(ExpressionLocation, 8) Then Continue For
        If MatchedAssignment Then Return 0
        MatchedAssignment = -1
        Dim As String InputKey = "assignment-input:" + StatementText + ":" + LTrim(Str(Ordinal))
        Dim As LongInt InputRow = Schema27Find("K", "symbol", OwnerText, InputKey)
        If InputRow = 0 OrElse FblintTsvFieldCount(Schema27Value(InputRow, 4)) <> 6 Then Return 0
        Dim As String Payload = Schema27Value(InputRow, 4)
        If FblintTsvField(Payload, 2) <> "compound" Then Return 0
        NonSubtractAssignment = (FblintTsvField(Payload, 3) <> "subtract")
    Next Ordinal
    Return NonSubtractAssignment
End Function

Private Function PointerSubtractionIndexSites( _
    ByVal MaxExpressionId As LongInt, Unevaluated() As UByte, _
    ByRef Context As PointerSubtractionContext, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    ReDim Context.SiteHeads(0 To UBound(ContractNodes))
    ReDim Context.SiteNext(0 To POINTER_SUBTRACTION_SITE_LIMIT)
    ReDim Context.SiteExpressionIds(0 To POINTER_SUBTRACTION_SITE_LIMIT)
    ReDim Context.SiteNodes(0 To POINTER_SUBTRACTION_SITE_LIMIT)
    ReDim Context.SiteLeftIds(0 To POINTER_SUBTRACTION_SITE_LIMIT)
    ReDim Context.SiteRightIds(0 To POINTER_SUBTRACTION_SITE_LIMIT)
    ReDim Context.SitePhases(0 To POINTER_SUBTRACTION_SITE_LIMIT)
    ReDim Context.SitePaths(0 To POINTER_SUBTRACTION_SITE_LIMIT)
    ReDim Context.SiteLines(0 To POINTER_SUBTRACTION_SITE_LIMIT)
    ReDim Context.SiteColumns(0 To POINTER_SUBTRACTION_SITE_LIMIT)
    ReDim Context.SiteFindings(0 To POINTER_SUBTRACTION_SITE_LIMIT)
    Dim As LongInt RowIndex = Schema27First("E")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then
            FailureText = "pointer subtraction site indexing budget exceeded"
            Return 0
        End If
        Dim As LongInt ExpressionId = Schema27Number(RowIndex, 1)
        If ExpressionId < 1 OrElse ExpressionId > MaxExpressionId Then
            FailureText = "pointer subtraction expression is out of range"
            Return 0
        End If
        Dim As SemanticExpressionFact Fact
        If SemanticExpressionRead(ExpressionId, Fact) AndAlso _
           Fact.ClassId = FBLINT_SEMANTIC_NODE_CLASS_BOP AndAlso _
           Schema27Value(RowIndex, 10) = "subtract" AndAlso _
           Schema27Value(RowIndex, 11) = "builtin" AndAlso _
           Unevaluated(ExpressionId) = 0 Then
            '' Numeric-conversion inputs are validated nonphysical snapshots.
            '' Their paired original E owns the written EX operation. The
            '' copied selected BOP shape is not another subtraction site.
            If Schema27Number(RowIndex, 2) = 0 AndAlso _
               Schema27Find("K", "expression", LTrim(Str(ExpressionId)), _
                "numeric-conversion-input") > 0 Then
                RowIndex = Schema27Rows(RowIndex).NextTag
                Continue Do
            End If
            Dim As LongInt OperationRow = Schema27Find( _
                "EX", LTrim(Str(ExpressionId)))
            Dim As LongInt OwnerRow, StatementRow
            ' The selected AST may retain a grouping wrapper or scalar
            ' subtraction after parser normalization. The grouped child is
            ' visited separately; neither case is a pointer-distance site.
            If OperationRow > 0 AndAlso Schema27Value(OperationRow, 2) = "group" Then
                RowIndex = Schema27Rows(RowIndex).NextTag
                Continue Do
            End If
            If OperationRow = 0 OrElse _
               Schema27Value(OperationRow, 2) <> "binary" OrElse _
               Schema27Value(OperationRow, 3) <> "subtract" Then
                '' Normalization can create additional subtract E facts or
                '' give a parsed group another operation's selected shape.
                '' Complete parser coverage proves these are not additional
                '' written subtractions. Legacy or incomplete statements keep
                '' the existing relationship refusal.
                OwnerRow = Schema27Find("OWN", "expression", _
                    LTrim(Str(ExpressionId)))
                StatementRow = Schema27Find("ST", _
                    Schema27Value(OwnerRow, 3))
                If PointerSubtractionCompoundAnchorIsNonSubtraction( _
                   ExpressionId, OwnerRow, StatementRow, Context, WorkLeft, _
                   FailureText) Then
                    RowIndex = Schema27Rows(RowIndex).NextTag
                    Continue Do
                End If
                If Len(FailureText) Then Return 0
                If Schema27ParsedExpressionInputs(StatementRow) Then
                    RowIndex = Schema27Rows(RowIndex).NextTag
                    Continue Do
                End If
                ' In legacy or selectively incomplete parser coverage, the
                ' exact original expression may be absent even though the
                ' selected native node still proves this was scalar math.
                ' Keep refusing when both children are pointers because their
                ' original source relationship is required by this policy.
                If OperationRow = 0 Then
                    Dim As LongInt NativeNodeId = Context.ExpressionNodes(ExpressionId)
                    If NativeNodeId > 0 AndAlso Context.ExpressionAmbiguous(ExpressionId) = 0 Then
                        Dim As LongInt LeftNodeId = ContractNodes(NativeNodeId).LeftId
                        Dim As LongInt RightNodeId = ContractNodes(NativeNodeId).RightId
                        If LeftNodeId > 0 AndAlso LeftNodeId <= UBound(ContractNodes) AndAlso _
                           RightNodeId > 0 AndAlso RightNodeId <= UBound(ContractNodes) Then
                            Dim As LongInt LeftDepth = (ContractNodes(LeftNodeId).DataTypeId And &h1e0) Shr 5
                            Dim As LongInt RightDepth = (ContractNodes(RightNodeId).DataTypeId And &h1e0) Shr 5
                            If LeftDepth = 0 OrElse RightDepth = 0 Then
                                RowIndex = Schema27Rows(RowIndex).NextTag
                                Continue Do
                            End If
                        End If
                    End If
                End If
            End If
            If OperationRow = 0 OrElse _
               Schema27Value(OperationRow, 2) <> "binary" OrElse _
               Schema27Value(OperationRow, 3) <> "subtract" OrElse _
               Schema27Number(OperationRow, 4) < 1 OrElse _
               Schema27Number(OperationRow, 4) > MaxExpressionId OrElse _
               Schema27Number(OperationRow, 5) < 1 OrElse _
               Schema27Number(OperationRow, 5) > MaxExpressionId Then
                FailureText = "pointer subtraction operand relationship is incomplete (E=" + _
                    LTrim(Str(ExpressionId)) + ", EX=" + LTrim(Str(OperationRow)) + ", ST=" + _
                    LTrim(Str(StatementRow)) + ", parsed-inputs=" + _
                    LTrim(Str(Schema27ParsedExpressionInputs(StatementRow))) + ")"
                Return 0
            End If
            Dim As SemanticExpressionOperation Operation
            If SemanticExpressionGetOperation(Fact, Operation) = 0 OrElse _
               Operation.Family <> "binary" OrElse _
               Operation.OperatorText <> "subtract" OrElse _
               Operation.OriginalLeft.Identity <> _
                   Schema27Number(OperationRow, 4) OrElse _
               Operation.OriginalRight.Identity <> _
                   Schema27Number(OperationRow, 5) Then
                FailureText = "pointer subtraction operation relationship is incomplete (E=" + _
                    LTrim(Str(ExpressionId)) + ", EX=" + LTrim(Str(OperationRow)) + ", left=" + _
                    LTrim(Str(Schema27Number(OperationRow, 4))) + ", right=" + _
                    LTrim(Str(Schema27Number(OperationRow, 5))) + ")"
                Return 0
            End If
            If Operation.OriginalLeft.PointerDepth > 0 AndAlso _
               Operation.OriginalRight.PointerDepth > 0 AndAlso _
               SemanticExpressionSameType(Operation.OriginalLeft, _
                   Operation.OriginalRight) Then
                If Context.SiteCount >= POINTER_SUBTRACTION_SITE_LIMIT Then
                    FailureText = "pointer subtraction site limit exceeded"
                    Return 0
                End If
                Dim As LongInt NodeId = Context.ExpressionNodes(ExpressionId)
                If NodeId < 1 OrElse _
                   Context.ExpressionAmbiguous(ExpressionId) Then
                    FailureText = _
                        "pointer subtraction execution relationship is incomplete"
                    Return 0
                End If
                Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
                If PhaseRow < 1 OrElse _
                   Schema27Number(PhaseRow, 4) <> 1 Then
                    FailureText = _
                        "pointer subtraction execution phase is incomplete"
                    Return 0
                End If
                Dim As SemanticExpressionOrigin Origin
                If SemanticExpressionGetOrigin(Fact, Origin, WorkLeft, -1) = 0 _
                   OrElse Len(Origin.Path) = 0 OrElse _
                   Origin.LineNumber < 1 OrElse Origin.ColumnNumber < 1 Then
                    FailureText = _
                        "pointer subtraction operator site is unavailable"
                    Return 0
                End If
                Context.SiteCount += 1
                Dim As LongInt SiteId = Context.SiteCount
                Context.SiteExpressionIds(SiteId) = ExpressionId
                Context.SiteNodes(SiteId) = NodeId
                Context.SiteLeftIds(SiteId) = _
                    Operation.OriginalLeft.Identity
                Context.SiteRightIds(SiteId) = _
                    Operation.OriginalRight.Identity
                Context.SitePhases(SiteId) = PhaseRow
                Context.SitePaths(SiteId) = Origin.Path
                Context.SiteLines(SiteId) = Origin.LineNumber
                Context.SiteColumns(SiteId) = Origin.ColumnNumber
                Context.SiteNext(SiteId) = Context.SiteHeads(NodeId)
                Context.SiteHeads(NodeId) = SiteId
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

'' -------------------------------------------------------------------------
'' Local pointer candidates and origin values
'' -------------------------------------------------------------------------

Private Function PointerSubtractionIndexCandidates( _
    ByRef Context As PointerSubtractionContext, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    ReDim Context.CandidatePhases(0 To UBound(ContractSymbols))
    ReDim Context.CandidateUnstable(0 To UBound(ContractSymbols))
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then
            FailureText = "pointer subtraction candidate budget exceeded"
            Return 0
        End If
        If ContractNodes(NodeId).ClassId <> _
           FBLINT_SEMANTIC_NODE_CLASS_VAR Then Continue For
        Dim As LongInt SymbolId = _
            PointerLifetimeAliasVariable(NodeId, WorkLeft)
        If SymbolId = 0 Then Continue For
        Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
        If PhaseRow = 0 OrElse Schema27Number(PhaseRow, 4) <> 1 Then _
            Continue For
        If Context.CandidatePhases(SymbolId) = 0 Then
            Context.CandidatePhases(SymbolId) = PhaseRow
        ElseIf Context.CandidatePhases(SymbolId) <> PhaseRow Then
            Context.CandidateUnstable(SymbolId) = 1
        End If
    Next NodeId
    If WorkLeft < 0 Then
        FailureText = "pointer subtraction candidate budget exceeded"
        Return 0
    End If
    Return -1
End Function

Private Function PointerSubtractionJoin(ByVal LeftOrigin As LongInt, _
    ByVal RightOrigin As LongInt) As LongInt
    If LeftOrigin = 0 Then Return RightOrigin
    If RightOrigin = 0 Then Return LeftOrigin
    If LeftOrigin = RightOrigin Then Return LeftOrigin
    If LeftOrigin = POINTER_SUBTRACTION_UNKNOWN OrElse _
       RightOrigin = POINTER_SUBTRACTION_UNKNOWN Then _
        Return POINTER_SUBTRACTION_UNKNOWN
    Return POINTER_SUBTRACTION_MULTIPLE
End Function

Private Sub PointerSubtractionConditionalChildren(ByVal NodeId As LongInt, _
    ByRef Context As PointerSubtractionContext, _
    ByRef ConditionId As LongInt, ByRef TrueId As LongInt, _
    ByRef FalseId As LongInt, ByRef ResultId As LongInt, _
    ByRef WorkLeft As LongInt)
    ConditionId = 0: TrueId = 0: FalseId = 0: ResultId = 0
    If NodeId < 1 OrElse NodeId > UBound(Context.Heads) Then
        WorkLeft = -1
        Exit Sub
    End If
    Dim As LongInt EdgeRow = Context.Heads(NodeId)
    Do While EdgeRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 OrElse EdgeRow > UBound(Context.NextEdges) Then
            WorkLeft = -1
            Exit Sub
        End If
        Select Case Schema27Value(EdgeRow, 4)
        Case "condition": ConditionId = Schema27Number(EdgeRow, 2)
        Case "true": TrueId = Schema27Number(EdgeRow, 2)
        Case "false": FalseId = Schema27Number(EdgeRow, 2)
        Case "result": ResultId = Schema27Number(EdgeRow, 2)
        End Select
        EdgeRow = Context.NextEdges(EdgeRow)
    Loop
End Sub

Function PointerSubtractionNativeOrigin(ByVal NodeId As LongInt, _
    CandidateSlots() As LongInt, State() As LongInt, _
    ByRef Context As PointerSubtractionContext, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer) As LongInt
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then
        WorkLeft = -1
        Return POINTER_SUBTRACTION_UNKNOWN
    End If
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then _
        Return POINTER_SUBTRACTION_UNKNOWN
    Dim As LongInt SymbolId = PointerLifetimeAliasVariable(NodeId, WorkLeft)
    If SymbolId > 0 AndAlso SymbolId <= UBound(CandidateSlots) Then
        Dim As LongInt CandidateSlot = CandidateSlots(SymbolId)
        If CandidateSlot > 0 AndAlso CandidateSlot <= UBound(State) Then _
            Return State(CandidateSlot)
    End If
    With ContractNodes(NodeId)
        Select Case .ClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_ADDROF
            If .LeftId > 0 AndAlso .LeftId <= UBound(ContractNodes) AndAlso _
               ContractNodes(.LeftId).ClassId = _
                   FBLINT_SEMANTIC_NODE_CLASS_DEREF Then
                Return PointerSubtractionNativeOrigin( _
                    ContractNodes(.LeftId).LeftId, CandidateSlots(), _
                    State(), Context, WorkLeft, Depth + 1)
            End If
            If NodeId <= UBound(Context.NodeOrigins) AndAlso _
               Context.NodeOrigins(NodeId) > 0 Then _
                Return Context.NodeOrigins(NodeId)
            Return POINTER_SUBTRACTION_UNKNOWN
        Case FBLINT_SEMANTIC_NODE_CLASS_CONV
            If .LeftId > 0 AndAlso _
               (ContractNodes(.LeftId).DataTypeId And &H1E0) <> 0 AndAlso _
               (.DataTypeId And &H1E0) <> 0 Then _
                Return PointerSubtractionNativeOrigin(.LeftId, _
                    CandidateSlots(), State(), Context, WorkLeft, Depth + 1)
        Case FBLINT_SEMANTIC_NODE_CLASS_ASSIGN
            Return PointerSubtractionNativeOrigin(.RightId, _
                CandidateSlots(), State(), Context, WorkLeft, Depth + 1)
        Case FBLINT_SEMANTIC_NODE_CLASS_IIF
            Dim As LongInt ConditionId, TrueId, FalseId, ResultId
            PointerSubtractionConditionalChildren NodeId, Context, _
                ConditionId, TrueId, FalseId, ResultId, WorkLeft
            If ResultId > 0 Then _
                Return PointerSubtractionNativeOrigin(ResultId, _
                    CandidateSlots(), State(), Context, WorkLeft, Depth + 1)
        Case FBLINT_SEMANTIC_NODE_CLASS_BOP
            If (.DataTypeId And &H1E0) <> 0 AndAlso _
               (.OperatorText = "add" OrElse .OperatorText = "subtract") Then
                Dim As Integer LeftPointer = (.LeftId > 0 AndAlso _
                    (ContractNodes(.LeftId).DataTypeId And &H1E0) <> 0)
                Dim As Integer RightPointer = (.RightId > 0 AndAlso _
                    (ContractNodes(.RightId).DataTypeId And &H1E0) <> 0)
                If LeftPointer Xor RightPointer Then
                    Dim As LongInt PointerId = _
                        IIf(LeftPointer, .LeftId, .RightId)
                    Return PointerSubtractionNativeOrigin(PointerId, _
                        CandidateSlots(), State(), Context, WorkLeft, _
                        Depth + 1)
                End If
            End If
        End Select
    End With
    Return POINTER_SUBTRACTION_UNKNOWN
End Function

Function PointerSubtractionExpressionOrigin(ByVal ExpressionId As LongInt, _
    CandidateSlots() As LongInt, State() As LongInt, _
    ByRef Context As PointerSubtractionContext, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer) As LongInt
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then
        WorkLeft = -1
        Return POINTER_SUBTRACTION_UNKNOWN
    End If
    If ExpressionId < 1 OrElse ExpressionId > UBound(Context.DirectOrigins) Then _
        Return POINTER_SUBTRACTION_UNKNOWN
    If Context.DirectOrigins(ExpressionId) > 0 Then _
        Return Context.DirectOrigins(ExpressionId)
    Dim As String IdentityText = LTrim(Str(ExpressionId))
    Dim As LongInt ExpressionRow = Schema27Find("E", IdentityText)
    If ExpressionRow = 0 OrElse _
       (Schema27Number(ExpressionRow, 12) And &H1E0) = 0 Then _
        Return POINTER_SUBTRACTION_UNKNOWN
    Dim As LongInt AddressRow = Schema27Find("K", "expression", _
        IdentityText, "pointer-address-kind")
    If AddressRow > 0 AndAlso _
       Schema27Value(AddressRow, 4) <> "strptr" Then
        Dim As LongInt OperandId = ExpressionReceiptNumber(IdentityText, _
            "pointer-address-operand")
        Dim As String OperandText = LTrim(Str(OperandId))
        Dim As LongInt DereferenceRow = Schema27Find("K", "expression", _
            OperandText, "pointer-dereference-operand")
        If DereferenceRow > 0 Then _
            Return PointerSubtractionExpressionOrigin( _
                Schema27Number(DereferenceRow, 4), CandidateSlots(), _
                State(), Context, WorkLeft, Depth + 1)
        Return POINTER_SUBTRACTION_UNKNOWN
    End If
    Dim As LongInt BindingRow = Schema27Find("K", "expression", _
        IdentityText, "bound-value-symbol")
    If BindingRow > 0 Then
        Dim As LongInt SymbolId = _
            PointerSubtractionCanonicalSymbol(Schema27Number(BindingRow, 4))
        If SymbolId > 0 AndAlso SymbolId <= UBound(CandidateSlots) Then
            Dim As LongInt CandidateSlot = CandidateSlots(SymbolId)
            If CandidateSlot > 0 AndAlso CandidateSlot <= UBound(State) Then _
                Return State(CandidateSlot)
        End If
        Return POINTER_SUBTRACTION_UNKNOWN
    End If
    Dim As LongInt OperationRow = Schema27Find("EX", IdentityText)
    If OperationRow > 0 Then
        Dim As String FamilyText = Schema27Value(OperationRow, 2)
        If FamilyText = "group" Then
            Return PointerSubtractionExpressionOrigin( _
                Schema27Number(OperationRow, 4), CandidateSlots(), State(), _
                Context, WorkLeft, Depth + 1)
        ElseIf FamilyText = "cast" Then
            Dim As LongInt InputId = Schema27Number(OperationRow, 4)
            Dim As LongInt InputRow = _
                Schema27Find("E", LTrim(Str(InputId)))
            If InputRow > 0 AndAlso _
               (Schema27Number(InputRow, 12) And &H1E0) <> 0 Then _
                Return PointerSubtractionExpressionOrigin(InputId, _
                    CandidateSlots(), State(), Context, WorkLeft, Depth + 1)
        ElseIf FamilyText = "binary" AndAlso _
               (Schema27Value(OperationRow, 3) = "add" OrElse _
                Schema27Value(OperationRow, 3) = "subtract") Then
            Dim As LongInt LeftId = Schema27Number(OperationRow, 4)
            Dim As LongInt RightId = Schema27Number(OperationRow, 5)
            Dim As LongInt LeftRow = _
                Schema27Find("E", LTrim(Str(LeftId)))
            Dim As LongInt RightRow = _
                Schema27Find("E", LTrim(Str(RightId)))
            Dim As Integer LeftPointer = (LeftRow > 0 AndAlso _
                (Schema27Number(LeftRow, 12) And &H1E0) <> 0)
            Dim As Integer RightPointer = (RightRow > 0 AndAlso _
                (Schema27Number(RightRow, 12) And &H1E0) <> 0)
            If LeftPointer Xor RightPointer Then _
                Return PointerSubtractionExpressionOrigin( _
                    IIf(LeftPointer, LeftId, RightId), CandidateSlots(), _
                    State(), Context, WorkLeft, Depth + 1)
        End If
        Return POINTER_SUBTRACTION_UNKNOWN
    End If
    Dim As LongInt IifRow = Schema27Find("K", "expression", _
        IdentityText, "original-iif-inputs")
    If IifRow > 0 Then
        Dim As String Payload = Schema27Value(IifRow, 4)
        If FblintTsvFieldCount(Payload) <> 3 Then
            WorkLeft = -1
            Return POINTER_SUBTRACTION_UNKNOWN
        End If
        Dim As LongInt TrueId, FalseId
        If FblintParseSemanticInteger(FblintTsvField(Payload, 1), _
           TrueId) = 0 OrElse _
           FblintParseSemanticInteger(FblintTsvField(Payload, 2), _
               FalseId) = 0 Then
            WorkLeft = -1
            Return POINTER_SUBTRACTION_UNKNOWN
        End If
        Dim As LongInt TrueOrigin = PointerSubtractionExpressionOrigin( _
            TrueId, CandidateSlots(), State(), Context, WorkLeft, Depth + 1)
        Dim As LongInt FalseOrigin = PointerSubtractionExpressionOrigin( _
            FalseId, CandidateSlots(), State(), Context, WorkLeft, Depth + 1)
        Return PointerSubtractionJoin(TrueOrigin, FalseOrigin)
    End If
    Dim As SemanticExpressionFact Fact, Previous
    If SemanticExpressionRead(ExpressionId, Fact) AndAlso _
       SemanticExpressionPredecessor(Fact, Previous) AndAlso _
       Previous.Identity < Fact.Identity AndAlso _
       Previous.ModuleOrdinal = Fact.ModuleOrdinal AndAlso _
       Previous.ClassId = Fact.ClassId AndAlso _
       Previous.SymbolId = Fact.SymbolId AndAlso _
       SemanticExpressionSameType(Fact, Previous) Then _
        Return PointerSubtractionExpressionOrigin(Previous.Identity, _
            CandidateSlots(), State(), Context, WorkLeft, Depth + 1)
    If Context.ExpressionAmbiguous(ExpressionId) = 0 AndAlso _
       Context.ExpressionNodes(ExpressionId) > 0 Then _
        Return PointerSubtractionNativeOrigin( _
            Context.ExpressionNodes(ExpressionId), CandidateSlots(), State(), _
            Context, WorkLeft, Depth + 1)
    Return POINTER_SUBTRACTION_UNKNOWN
End Function

'' -------------------------------------------------------------------------
'' Evaluation order and local alias transfer
'' -------------------------------------------------------------------------

Private Sub PointerSubtractionCopyState(Source() As LongInt, _
    Target() As LongInt, ByVal CandidateCount As LongInt, _
    ByRef WorkLeft As LongInt)
    For CandidateSlot As LongInt = 1 To CandidateCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Target(CandidateSlot) = Source(CandidateSlot)
    Next CandidateSlot
End Sub

Private Function PointerSubtractionArgumentCall(ByVal ArgumentId As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    If ArgumentId < 1 OrElse ArgumentId > UBound(ContractNodes) Then Return 0
    Dim As LongInt CallId = ContractNodes(ArgumentId).ParentId
    Dim As Integer Depth
    Do While Depth <= MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If CallId < 1 OrElse CallId > UBound(ContractNodes) Then Return 0
        If ContractNodes(CallId).ClassId <> _
           POINTER_SUBTRACTION_NODE_CLASS_ARGUMENT Then Exit Do
        CallId = ContractNodes(CallId).ParentId
        Depth += 1
    Loop
    If CallId < 1 OrElse CallId > UBound(ContractNodes) OrElse _
       ContractNodes(CallId).ClassId <> _
           FBLINT_SEMANTIC_NODE_CLASS_CALL Then Return 0
    Return CallId
End Function

Private Function PointerSubtractionArgumentVariable( _
    ByVal ArgumentId As LongInt, ByRef WorkLeft As LongInt) As LongInt
    If ArgumentId < 1 OrElse ArgumentId > UBound(ContractNodes) Then Return 0
    Dim As LongInt ValueId = ContractNodes(ArgumentId).LeftId
    Dim As LongInt SymbolId = _
        PointerLifetimeAliasVariable(ValueId, WorkLeft)
    If SymbolId > 0 Then Return SymbolId
    If ValueId < 1 OrElse ValueId > UBound(ContractNodes) OrElse _
       ContractNodes(ValueId).ClassId <> _
           FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then Return 0
    Return PointerLifetimeAliasVariable( _
        ContractNodes(ValueId).LeftId, WorkLeft)
End Function

Private Sub PointerSubtractionObserveSites(ByVal NodeId As LongInt, _
    CandidateSlots() As LongInt, State() As LongInt, _
    ByRef Context As PointerSubtractionContext, ByRef WorkLeft As LongInt, _
    ByVal Publish As Integer)
    Dim As LongInt SiteId = Context.SiteHeads(NodeId)
    Do While SiteId > 0
        WorkLeft -= 1
        If WorkLeft < 0 OrElse SiteId > Context.SiteCount Then
            WorkLeft = -1
            Exit Sub
        End If
        Dim As LongInt LeftOrigin = PointerSubtractionExpressionOrigin( _
            Context.SiteLeftIds(SiteId), CandidateSlots(), State(), _
            Context, WorkLeft)
        Dim As LongInt RightOrigin = PointerSubtractionExpressionOrigin( _
            Context.SiteRightIds(SiteId), CandidateSlots(), State(), _
            Context, WorkLeft)
        If Publish AndAlso TraceEnabled() Then _
            TraceLog "pointer subtraction site=" + _
                LTrim(Str(Context.SiteExpressionIds(SiteId))) + _
                " left-origin=" + LTrim(Str(LeftOrigin)) + _
                " right-origin=" + LTrim(Str(RightOrigin))
        If Publish AndAlso _
           PointerSubtractionOriginsDisjoint(LeftOrigin, RightOrigin, _
               Context) Then Context.SiteFindings(SiteId) = 1
        SiteId = Context.SiteNext(SiteId)
    Loop
End Sub

Sub PointerSubtractionEvaluate(ByVal NodeId As LongInt, _
    CandidateSlots() As LongInt, ByVal CandidateCount As LongInt, _
    State() As LongInt, ByRef Context As PointerSubtractionContext, _
    ByRef WorkLeft As LongInt, ByVal Publish As Integer, _
    ByVal Depth As Integer)
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then
        WorkLeft = -1
        Exit Sub
    End If
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then
        WorkLeft = -1
        Exit Sub
    End If
    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_IIF Then
        Dim As LongInt ConditionId, TrueId, FalseId, ResultId
        PointerSubtractionConditionalChildren NodeId, Context, ConditionId, _
            TrueId, FalseId, ResultId, WorkLeft
        If ConditionId < 1 OrElse TrueId < 1 OrElse FalseId < 1 Then
            WorkLeft = -1
            Exit Sub
        End If
        PointerSubtractionEvaluate ConditionId, CandidateSlots(), _
            CandidateCount, State(), Context, WorkLeft, Publish, Depth + 1
        Dim As LongInt TrueState(), FalseState()
        ReDim TrueState(0 To CandidateCount)
        ReDim FalseState(0 To CandidateCount)
        PointerSubtractionCopyState State(), TrueState(), CandidateCount, WorkLeft
        PointerSubtractionCopyState State(), FalseState(), CandidateCount, WorkLeft
        Dim As ULongInt Magnitude
        Dim As Integer NegativeValue, ArmMask = 3
        If MemorySizeInteger(ConditionId, Magnitude, NegativeValue) Then _
            ArmMask = IIf(Magnitude = 0, 2, 1)
        If ArmMask And 1 Then _
            PointerSubtractionEvaluate TrueId, CandidateSlots(), _
                CandidateCount, TrueState(), Context, WorkLeft, Publish, _
                Depth + 1
        If ArmMask And 2 Then _
            PointerSubtractionEvaluate FalseId, CandidateSlots(), _
                CandidateCount, FalseState(), Context, WorkLeft, Publish, _
                Depth + 1
        For CandidateSlot As LongInt = 1 To CandidateCount
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit Sub
            If ArmMask = 1 Then
                State(CandidateSlot) = TrueState(CandidateSlot)
            ElseIf ArmMask = 2 Then
                State(CandidateSlot) = FalseState(CandidateSlot)
            Else
                State(CandidateSlot) = PointerSubtractionJoin( _
                    TrueState(CandidateSlot), FalseState(CandidateSlot))
            End If
        Next CandidateSlot
        PointerSubtractionObserveSites NodeId, CandidateSlots(), State(), _
            Context, WorkLeft, Publish
        Exit Sub
    End If
    Dim As LongInt EdgeRow = Context.Heads(NodeId)
    Do While EdgeRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 OrElse EdgeRow > UBound(Context.NextEdges) Then
            WorkLeft = -1
            Exit Sub
        End If
        PointerSubtractionEvaluate Schema27Number(EdgeRow, 2), _
            CandidateSlots(), CandidateCount, State(), Context, WorkLeft, _
            Publish, Depth + 1
        EdgeRow = Context.NextEdges(EdgeRow)
    Loop
    PointerSubtractionObserveSites NodeId, CandidateSlots(), State(), _
        Context, WorkLeft, Publish
    If WorkLeft < 0 Then Exit Sub
    With ContractNodes(NodeId)
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
            Dim As LongInt SymbolId = _
                PointerLifetimeAliasVariable(.LeftId, WorkLeft)
            If SymbolId > 0 AndAlso SymbolId <= UBound(CandidateSlots) Then
                Dim As LongInt CandidateSlot = CandidateSlots(SymbolId)
                If CandidateSlot > 0 Then _
                    State(CandidateSlot) = PointerSubtractionNativeOrigin( _
                        .RightId, CandidateSlots(), State(), Context, WorkLeft)
            End If
        ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then
            Dim As LongInt SymbolId = _
                PointerLifetimeAliasVariable(.LeftId, WorkLeft)
            If SymbolId > 0 AndAlso SymbolId <= UBound(CandidateSlots) Then
                Dim As LongInt CandidateSlot = CandidateSlots(SymbolId)
                If CandidateSlot > 0 Then _
                    State(CandidateSlot) = POINTER_SUBTRACTION_UNKNOWN
            End If
        ElseIf .ClassId = POINTER_SUBTRACTION_NODE_CLASS_ARGUMENT Then
            Dim As LongInt CallId = _
                PointerSubtractionArgumentCall(NodeId, WorkLeft)
            If CallId > 0 AndAlso _
               MemorySemanticByValue(NodeId, CallId, WorkLeft) = 0 Then
                Dim As LongInt SymbolId = _
                    PointerSubtractionArgumentVariable(NodeId, WorkLeft)
                If SymbolId > 0 AndAlso _
                   SymbolId <= UBound(CandidateSlots) Then
                    Dim As LongInt CandidateSlot = CandidateSlots(SymbolId)
                    If CandidateSlot > 0 Then _
                        State(CandidateSlot) = POINTER_SUBTRACTION_UNKNOWN
                End If
            End If
        End If
    End With
End Sub

'' -------------------------------------------------------------------------
'' Bounded control-flow propagation
'' -------------------------------------------------------------------------

Private Function PointerSubtractionPublishPhase(ByVal PhaseRow As LongInt, _
    ByVal Stride As LongInt, CandidateSlots() As LongInt, _
    ByVal CandidateCount As LongInt, BlockLocal() As LongInt, _
    Incoming() As LongInt, State() As LongInt, Seen() As UByte, _
    ByRef Context As PointerSubtractionContext, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As LongInt Slot = Context.FirstBlocks(PhaseRow)
    Do While Slot > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then
            FailureText = "pointer subtraction work budget exceeded"
            Return 0
        End If
        If Seen(Slot) Then
            Dim As LongInt IncomingBase = BlockLocal(Slot) * Stride
            For CandidateSlot As LongInt = 1 To CandidateCount
                WorkLeft -= 1
                If WorkLeft < 0 Then Exit For
                State(CandidateSlot) = Incoming(IncomingBase + CandidateSlot)
            Next CandidateSlot
            If WorkLeft < 0 Then
                FailureText = "pointer subtraction work budget exceeded"
                Return 0
            End If
            PointerSubtractionEvaluate _
                Schema27Number(Context.Blocks(Slot).NodeRow, 1), _
                CandidateSlots(), CandidateCount, State(), Context, _
                WorkLeft, -1
        End If
        Slot = Context.NextBlocks(Slot)
    Loop
    If WorkLeft < 0 Then
        FailureText = "pointer subtraction work budget exceeded"
        Return 0
    End If
    Return -1
End Function

Private Function PointerSubtractionAnalyzePhase(ByVal PhaseRow As LongInt, _
    ByVal BlockCount As LongInt, _
    ByRef Context As PointerSubtractionContext, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    If PhaseRow < 1 OrElse PhaseRow > UBound(Context.UnknownPhases) OrElse _
       Context.UnknownPhases(PhaseRow) Then Return -1
    Dim As LongInt CandidateSlots()
    ReDim CandidateSlots(0 To UBound(Context.CandidatePhases))
    Dim As LongInt CandidateCount
    For SymbolId As LongInt = 1 To UBound(Context.CandidatePhases)
        WorkLeft -= 1
        If WorkLeft < 0 Then
            FailureText = "pointer subtraction work budget exceeded"
            Return 0
        End If
        If Context.CandidatePhases(SymbolId) = PhaseRow AndAlso _
           Context.CandidateUnstable(SymbolId) = 0 Then
            CandidateCount += 1
            CandidateSlots(SymbolId) = CandidateCount
        End If
    Next SymbolId
    Dim As LongInt BlockLocal(), PhaseBlockCount
    ReDim BlockLocal(0 To BlockCount)
    Dim As LongInt Slot = Context.FirstBlocks(PhaseRow)
    Do While Slot > 0
        WorkLeft -= 1
        If WorkLeft < 0 OrElse Slot > BlockCount Then
            FailureText = "pointer subtraction block index is incomplete"
            Return 0
        End If
        PhaseBlockCount += 1
        BlockLocal(Slot) = PhaseBlockCount
        Slot = Context.NextBlocks(Slot)
    Loop
    If PhaseBlockCount = 0 Then Return -1
    Dim As LongInt Stride = CandidateCount + 1
    If Stride > POINTER_SUBTRACTION_STATE_CELL_LIMIT \ _
       (PhaseBlockCount + 1) Then
        FailureText = "pointer subtraction phase exceeds its state memory limit"
        Return 0
    End If
    Dim As LongInt StateCellCount = Stride * (PhaseBlockCount + 1)
    Dim As LongInt Incoming(), State(), Queue()
    Dim As UByte Seen(), Queued()
    ReDim Incoming(0 To StateCellCount - 1)
    ReDim State(0 To CandidateCount)
    ReDim Seen(0 To BlockCount)
    ReDim Queued(0 To BlockCount)
    ReDim Queue(0 To PhaseBlockCount)
    Dim As LongInt EntryRow = Schema27Alias(Schema27Key( _
        "block-ordinal", Schema27Value(PhaseRow, 1), "0"))
    Dim As LongInt EntrySlot = Schema27Rows(EntryRow).WorkOrdinal
    If EntrySlot < 1 OrElse EntrySlot > BlockCount OrElse _
       BlockLocal(EntrySlot) = 0 Then
        FailureText = "pointer subtraction entry block is incomplete"
        Return 0
    End If
    If Context.Reachable(EntrySlot) = 0 Then Return -1
    Dim As LongInt EntryBase = BlockLocal(EntrySlot) * Stride
    For CandidateSlot As LongInt = 1 To CandidateCount
        WorkLeft -= 1
        If WorkLeft < 0 Then
            FailureText = "pointer subtraction work budget exceeded"
            Return 0
        End If
        Incoming(EntryBase + CandidateSlot) = POINTER_SUBTRACTION_UNKNOWN
    Next CandidateSlot
    Dim As LongInt ReadIndex, WriteIndex = 1, QueueCount = 1
    Queue(0) = EntrySlot
    Queued(EntrySlot) = 1
    Seen(EntrySlot) = 1
    Do While QueueCount > 0 AndAlso WorkLeft >= 0
        Slot = Queue(ReadIndex)
        ReadIndex = (ReadIndex + 1) Mod (PhaseBlockCount + 1)
        QueueCount -= 1
        Queued(Slot) = 0
        Dim As LongInt IncomingBase = BlockLocal(Slot) * Stride
        For CandidateSlot As LongInt = 1 To CandidateCount
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit For
            State(CandidateSlot) = Incoming(IncomingBase + CandidateSlot)
        Next CandidateSlot
        If WorkLeft < 0 Then Exit Do
        PointerSubtractionEvaluate _
            Schema27Number(Context.Blocks(Slot).NodeRow, 1), _
            CandidateSlots(), CandidateCount, State(), Context, WorkLeft, 0
        If WorkLeft < 0 OrElse Context.Blocks(Slot).Terminates Then _
            Continue Do
        Dim As LongInt EdgeRow = Context.Blocks(Slot).FirstEdge
        Do While EdgeRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit Do
            Dim As LongInt TargetSlot = Schema27Rows(EdgeRow).WorkValue
            If TargetSlot > 0 AndAlso TargetSlot <= BlockCount AndAlso _
               Context.Blocks(TargetSlot).PhaseRow = PhaseRow AndAlso _
               Context.Reachable(TargetSlot) <> 0 Then
                If BlockLocal(TargetSlot) = 0 Then
                    FailureText = _
                        "pointer subtraction successor block is incomplete"
                    Return 0
                End If
                Dim As LongInt TargetBase = _
                    BlockLocal(TargetSlot) * Stride
                Dim As Integer Changed = (Seen(TargetSlot) = 0)
                For CandidateSlot As LongInt = 1 To CandidateCount
                    WorkLeft -= 1
                    If WorkLeft < 0 Then Exit For
                    Dim As LongInt Joined = PointerSubtractionJoin( _
                        Incoming(TargetBase + CandidateSlot), _
                        State(CandidateSlot))
                    If Joined <> Incoming(TargetBase + CandidateSlot) Then
                        Incoming(TargetBase + CandidateSlot) = Joined
                        Changed = -1
                    End If
                Next CandidateSlot
                If WorkLeft < 0 Then Exit Do
                Seen(TargetSlot) = 1
                If Changed AndAlso Queued(TargetSlot) = 0 Then
                    If QueueCount >= PhaseBlockCount Then
                        FailureText = _
                            "pointer subtraction work queue overflow"
                        Return 0
                    End If
                    Queue(WriteIndex) = TargetSlot
                    WriteIndex = (WriteIndex + 1) Mod (PhaseBlockCount + 1)
                    QueueCount += 1
                    Queued(TargetSlot) = 1
                End If
            End If
            EdgeRow = Schema27Rows(EdgeRow).WorkCount
        Loop
    Loop
    If WorkLeft < 0 Then
        FailureText = "pointer subtraction work budget exceeded"
        Return 0
    End If
    Return PointerSubtractionPublishPhase(PhaseRow, Stride, _
        CandidateSlots(), CandidateCount, BlockLocal(), Incoming(), State(), _
        Seen(), Context, WorkLeft, FailureText)
End Function

'' -------------------------------------------------------------------------
'' Product entry point
'' -------------------------------------------------------------------------

Private Function PointerSubtractionCapabilitiesAvailable( _
    ByRef FailureText As String) As Integer
    Dim As String Required(0 To 7) = { _
        "typed-source-expressions", "lowered-ast", _
        "parsed-pointer-addresses", "parsed-pointer-dereferences", _
        "parsed-expression-origins", "bound-expression-symbols", _
        "array-storage-inputs", "unevaluated-query-inputs"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String ModuleText = LTrim(Str(ModuleOrdinal))
        For CapabilityIndex As Integer = 0 To UBound(Required)
            If Schema27Value(Schema27Find("CAP", ModuleText, _
               Required(CapabilityIndex)), 3) <> "available" Then
                FailureText = "pointer subtraction requires " + _
                    Required(CapabilityIndex)
                Return 0
            End If
        Next CapabilityIndex
        Dim As String LinkState = Schema27Value(Schema27Find( _
            "CAP", ModuleText, "expression-node-links"), 3)
        Dim As String OperandState = Schema27Value(Schema27Find( _
            "CAP", ModuleText, "source-operand-graph"), 3)
        If (LinkState <> "available" AndAlso LinkState <> "partial") OrElse _
           (OperandState <> "available" AndAlso OperandState <> "partial") Then
            FailureText = _
                "pointer subtraction requires native expression relationships"
            Return 0
        End If
    Next ModuleOrdinal
    Return -1
End Function

Sub RunPointerSubtractionChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse _
       RuleIsEnabled("FBL-PTR-042", "ptr") = 0 OrElse _
       Schema27CurrentProducerAvailable() = 0 OrElse _
       ContractFactsComplete = 0 Then Exit Sub
    Dim As String FailureText
    If PointerSubtractionCapabilitiesAvailable(FailureText) = 0 Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
            RecordAnalysisFailure "fb-linter: " + FailureText + _
                " for " + RootPath
        Exit Sub
    End If
    Dim As LongInt WorkLeft = POINTER_SUBTRACTION_WORK_LIMIT
    Dim As LongInt MaxExpressionId
    Dim As UByte Unevaluated()
    Dim As LongInt OriginHeads(), NextOrigins()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), _
        OriginHeads(), NextOrigins(), WorkLeft
    If WorkLeft < 0 Then
        RecordAnalysisFailure _
            "fb-linter: pointer subtraction expression budget exceeded for " + _
            RootPath
        Exit Sub
    End If
    Dim As PointerSubtractionContext Context
    If PointerSubtractionIndexExpressionNodes(MaxExpressionId, Context, _
       WorkLeft, FailureText) = 0 OrElse _
       PointerSubtractionIndexOrigins(MaxExpressionId, Context, WorkLeft, _
           FailureText) = 0 OrElse _
       PointerSubtractionIndexSites(MaxExpressionId, Unevaluated(), Context, _
           WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then _
            FailureText = "pointer subtraction source index is incomplete"
        RecordAnalysisFailure "fb-linter: " + FailureText + _
            " for " + RootPath
        Exit Sub
    End If
    TraceLog "pointer subtraction origins=" + _
        LTrim(Str(Context.OriginCount)) + " sites=" + _
        LTrim(Str(Context.SiteCount))
    If Context.SiteCount = 0 Then Exit Sub
    If PointerSubtractionIndexCandidates(Context, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + _
            " for " + RootPath
        Exit Sub
    End If
    Dim As LongInt BlockCount, FlowWork
    If IndexCompilerControlFlow(Context.Blocks(), BlockCount, _
       FlowWork, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + _
            " for " + RootPath
        Exit Sub
    End If
    WorkLeft -= CONTROL_FLOW_WORK_LIMIT - FlowWork
    PointerFlowConditionalBlocks Context.Blocks(), BlockCount, WorkLeft
    Dim As UByte NoReturnProcedures()
    If WorkLeft < 0 OrElse ApplyCompilerNoReturnCalls(Context.Blocks(), _
       BlockCount, Context.Reachable(), Context.UnknownPhases(), _
       NoReturnProcedures(), WorkLeft) = 0 Then
        RecordAnalysisFailure _
            "fb-linter: pointer subtraction reachability is incomplete for " + _
            RootPath
        Exit Sub
    End If
    ReDim Context.Heads(0 To UBound(ContractNodes))
    ReDim Context.NextEdges(0 To Schema27RowCount)
    ReDim Context.FirstBlocks(0 To Schema27RowCount)
    ReDim Context.NextBlocks(0 To BlockCount)
    Dim As LongInt Tails()
    ReDim Tails(0 To UBound(ContractNodes))
    PointerFlowIndexExecution Context.Blocks(), BlockCount, Context.Heads(), _
        Tails(), Context.NextEdges(), Context.FirstBlocks(), _
        Context.NextBlocks(), WorkLeft
    If WorkLeft < 0 Then
        RecordAnalysisFailure _
            "fb-linter: pointer subtraction execution order is incomplete for " + _
            RootPath
        Exit Sub
    End If
    Dim As UByte AnalyzedPhases()
    ReDim AnalyzedPhases(0 To Schema27RowCount)
    For SiteId As LongInt = 1 To Context.SiteCount
        WorkLeft -= 1
        If WorkLeft < 0 Then
            FailureText = "pointer subtraction work budget exceeded"
            Exit For
        End If
        Dim As LongInt PhaseRow = Context.SitePhases(SiteId)
        If PhaseRow < 1 OrElse PhaseRow > UBound(AnalyzedPhases) Then
            FailureText = "pointer subtraction site phase is out of range"
            Exit For
        End If
        If AnalyzedPhases(PhaseRow) = 0 Then
            AnalyzedPhases(PhaseRow) = 1
            If PointerSubtractionAnalyzePhase(PhaseRow, BlockCount, Context, _
               WorkLeft, FailureText) = 0 Then Exit For
        End If
    Next SiteId
    If WorkLeft < 0 OrElse Len(FailureText) > 0 Then
        If Len(FailureText) = 0 Then _
            FailureText = "pointer subtraction work budget exceeded"
        RecordAnalysisFailure "fb-linter: " + FailureText + _
            " for " + RootPath
        Exit Sub
    End If
    Dim As String ReportedKeys()
    ReDim ReportedKeys(0 To Context.SiteCount)
    Dim As LongInt ReportSiteIds()
    ReDim ReportSiteIds(0 To Context.SiteCount)
    Dim As LongInt ReportedCount
    Dim As String MessageText = _
        "compiler flow proves these pointers originate from different storage objects; their element distance is not meaningful."
    For SiteId As LongInt = 1 To Context.SiteCount
        If Context.SiteFindings(SiteId) = 0 Then Continue For
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        Dim As String SiteKey = UCase(Context.SitePaths(SiteId)) + ":" + _
            LTrim(Str(Context.SiteLines(SiteId))) + ":" + _
            LTrim(Str(Context.SiteColumns(SiteId)))
        Dim As Integer Duplicate
        For ReportedIndex As LongInt = 1 To ReportedCount
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit For
            If ReportedKeys(ReportedIndex) = SiteKey Then
                Duplicate = -1
                Exit For
            End If
        Next ReportedIndex
        If WorkLeft < 0 Then Exit For
        If Duplicate = 0 Then
            ReportedCount += 1
            ReportedKeys(ReportedCount) = SiteKey
            ReportSiteIds(ReportedCount) = SiteId
        End If
    Next SiteId
    If WorkLeft < 0 Then
        RecordAnalysisFailure _
            "fb-linter: pointer subtraction reporting budget exceeded for " + _
            RootPath
        Exit Sub
    End If

    ' Publishing is intentionally separate from proof and deduplication. A
    ' damaged model or deliberately small test budget therefore yields either
    ' the complete finding set or no findings at all.
    For PublishIndex As LongInt = 1 To ReportedCount
        Dim As LongInt PublishSiteId = ReportSiteIds(PublishIndex)
        ConstantReportAt Context.SitePaths(PublishSiteId), _
            Context.SiteLines(PublishSiteId), _
            Context.SiteColumns(PublishSiteId), _
            "FBL-PTR-042", MessageText, "ptr"
    Next PublishIndex
End Sub

#EndIf
'' end of fb_linter_pointer_subtraction_rules.bi
