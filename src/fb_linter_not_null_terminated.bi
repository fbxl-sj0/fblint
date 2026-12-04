''
'' Project: fb-linter C interoperability rules
'' ---------------------------------------------
''
'' File: fb_linter_not_null_terminated.bi
''
'' Purpose:
''
''     Detect selected C memory and string calls whose exact length expression
''     omits a required null terminator or includes one in a bounded compare.
''
'' Responsibilities:
''
''     * resolve exact bodyless C identities and target-selected signatures
''     * relate original call arguments through compiler-owned expressions
''     * prove fixed narrow or wide source and destination storage
''     * stage findings until the complete semantic model is accepted
''
'' This file intentionally does NOT contain:
''
''     * source-text API matching or expression parsing
''     * guesses about pointer capacity or indirect call targets
''     * automatic edits to allocation sizes or function names
''
#Ifndef FB_LINTER_NOT_NULL_TERMINATED_BI
#Define FB_LINTER_NOT_NULL_TERMINATED_BI
#Include Once "fb_linter_c_string_rules.bi"

'' -------------------------------------------------------------------------
'' Bounded policy model
'' -------------------------------------------------------------------------

Const NOT_NULL_TERMINATED_RULE_ID As String = "FBL-STR-027"
Const NOT_NULL_TERMINATED_WORK_LIMIT As LongInt = 32000000
Const NOT_NULL_TERMINATED_FINDING_LIMIT As LongInt = 4096

Const NNT_KIND_NONE As UByte = 0
Const NNT_KIND_COPY As UByte = 1
Const NNT_KIND_COPY_SAFE As UByte = 2
Const NNT_KIND_MOVE As UByte = 3
Const NNT_KIND_MOVE_SAFE As UByte = 4
Const NNT_KIND_FIND As UByte = 5
Const NNT_KIND_LENGTH As UByte = 6
Const NNT_KIND_COMPARE As UByte = 7
Const NNT_KIND_TRANSFORM As UByte = 8
Const NNT_KIND_ERROR As UByte = 9

Type NotNullTerminatedCall
    CallSlot As LongInt
    NodeId As LongInt
    BlockSlot As LongInt
    Kind As UByte
    WideValue As Integer
    AliasText As String
End Type

'' -------------------------------------------------------------------------
'' Exact external identities and signatures
'' -------------------------------------------------------------------------

Private Function NotNullTerminatedKind(ByRef AliasText As String, _
    ByRef WideValue As Integer) As UByte
    WideValue = 0
    Select Case AliasText
    Case "memcpy": Return NNT_KIND_COPY
    Case "memcpy_s": Return NNT_KIND_COPY_SAFE
    Case "memmove": Return NNT_KIND_MOVE
    Case "memmove_s": Return NNT_KIND_MOVE_SAFE
    Case "memchr": Return NNT_KIND_FIND
    Case "strlen": Return NNT_KIND_LENGTH
    Case "strncmp": Return NNT_KIND_COMPARE
    Case "strxfrm": Return NNT_KIND_TRANSFORM
    Case "strerror_s": Return NNT_KIND_ERROR
    Case "wmemcpy": WideValue = -1: Return NNT_KIND_COPY
    Case "wmemcpy_s": WideValue = -1: Return NNT_KIND_COPY_SAFE
    Case "wmemmove": WideValue = -1: Return NNT_KIND_MOVE
    Case "wmemmove_s": WideValue = -1: Return NNT_KIND_MOVE_SAFE
    Case "wcslen": WideValue = -1: Return NNT_KIND_LENGTH
    Case "wcsncmp": WideValue = -1: Return NNT_KIND_COMPARE
    Case "wcsxfrm": WideValue = -1: Return NNT_KIND_TRANSFORM
    End Select
    Return NNT_KIND_NONE
End Function

Private Function NotNullTerminatedSignature(ByVal KindValue As UByte, _
    ByVal WideValue As Integer, ByRef ArgumentKinds As String, _
    ByRef ResultKind As String) As Integer
    ArgumentKinds = "": ResultKind = ""
    Dim As String CharacterKind = IIf(WideValue, "w", "c")
    Select Case KindValue
    Case NNT_KIND_COPY, NNT_KIND_MOVE
        If WideValue Then
            ArgumentKinds = "wws"
        Else
            ArgumentKinds = "pps"
        End If
        ResultKind = "ptr"
    Case NNT_KIND_COPY_SAFE, NNT_KIND_MOVE_SAFE
        If WideValue Then
            ArgumentKinds = "wsws"
        Else
            ArgumentKinds = "psps"
        End If
        ResultKind = "int"
    Case NNT_KIND_FIND
        If WideValue Then Return 0
        ArgumentKinds = "pis"
        ResultKind = "ptr"
    Case NNT_KIND_LENGTH
        ArgumentKinds = CharacterKind
        ResultKind = "size"
    Case NNT_KIND_COMPARE
        ArgumentKinds = CharacterKind + CharacterKind + "s"
        ResultKind = "int"
    Case NNT_KIND_TRANSFORM
        ArgumentKinds = CharacterKind + CharacterKind + "s"
        ResultKind = "size"
    Case NNT_KIND_ERROR
        If WideValue Then Return 0
        ArgumentKinds = "csi"
        ResultKind = "int"
    Case Else
        Return 0
    End Select
    Return -1
End Function

Private Function NotNullTerminatedSignatureMatches( _
    ByVal ProcedureId As LongInt, ByVal KindValue As UByte, _
    ByVal WideValue As Integer) As Integer
    Dim As String ArgumentKinds, ResultKind
    If NotNullTerminatedSignature(KindValue, WideValue, ArgumentKinds, _
       ResultKind) = 0 Then Return 0
    Dim As LongInt ProcedureRow = Schema27Find("F", LTrim(Str(ProcedureId)))
    If Schema27Number(ProcedureRow, 4) <> Len(ArgumentKinds) OrElse _
       CStringResultMatches(ProcedureId, ResultKind) = 0 Then Return 0
    For Ordinal As Integer = 0 To Len(ArgumentKinds) - 1
        Dim As String KindText
        Select Case Mid(ArgumentKinds, Ordinal + 1, 1)
        Case "c": KindText = "char"
        Case "w": KindText = "wide"
        Case "p": KindText = "ptr"
        Case "s": KindText = "size"
        Case "i": KindText = "int"
        Case Else: Return 0
        End Select
        If SemanticCallFormal(ProcedureId, Ordinal, KindText) = 0 Then Return 0
    Next Ordinal
    Return -1
End Function

Private Function NotNullTerminatedExternalAlias( _
    ByRef Context As CStringContext, ByVal CallSlot As LongInt, _
    ByRef KindValue As UByte, ByRef WideValue As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As String
    KindValue = NNT_KIND_NONE: WideValue = 0
    Dim As String AliasText = SemanticCallExternalAlias(Context.Calls, _
        CallSlot, WorkLeft, FailureText, -1)
    If Len(AliasText) = 0 Then Return ""
    AliasText = CStringNormalizeAlias(AliasText)
    KindValue = NotNullTerminatedKind(AliasText, WideValue)
    If KindValue = NNT_KIND_NONE Then Return ""
    If Context.Calls.Nodes(CallSlot).SourceAmbiguous Then
        FailureText = "not-null-terminated call has ambiguous source observations"
        Return ""
    End If
    Dim As LongInt ProcedureId = Schema27Number( _
        Context.Calls.Nodes(CallSlot).RowIndex, 9)
    If NotNullTerminatedSignatureMatches(ProcedureId, KindValue, _
       WideValue) = 0 Then Return ""
    Return AliasText
End Function

'' -------------------------------------------------------------------------
'' Selected calls and exact argument relations
'' -------------------------------------------------------------------------

Private Function NotNullTerminatedBuildContext(ByRef Context As CStringContext, _
    Calls() As NotNullTerminatedCall, ByRef CallCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    CallCount = 0
    If CStringBuildContext(Context, WorkLeft, FailureText) = 0 Then Return 0
    ReDim Calls(0 To 31)
    For CallSlot As LongInt = 1 To Context.Calls.NodeCount
        If SemanticValueSpendWork(WorkLeft, _
           "not-null-terminated call-index budget exceeded", FailureText) = 0 Then _
            Return 0
        Dim As LongInt CallRow = Context.Calls.Nodes(CallSlot).RowIndex
        If Schema27Number(CallRow, 4) <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then _
            Continue For
        Dim As UByte KindValue
        Dim As Integer WideValue
        Dim As String AliasText = NotNullTerminatedExternalAlias(Context, _
            CallSlot, KindValue, WideValue, WorkLeft, FailureText)
        If Len(FailureText) Then Return 0
        If Len(AliasText) = 0 Then Continue For
        Dim As LongInt NodeId = Schema27Number(CallRow, 1), BlockSlot
        If CStringCallReachable(Context, NodeId, BlockSlot) = 0 Then Continue For
        If CallCount > UBound(Calls) Then
            ReDim Preserve Calls(0 To (UBound(Calls) + 1) * 2 - 1)
        End If
        With Calls(CallCount)
            .CallSlot = CallSlot: .NodeId = NodeId: .BlockSlot = BlockSlot
            .Kind = KindValue: .WideValue = WideValue: .AliasText = AliasText
        End With
        CallCount += 1
    Next CallSlot
    Return -1
End Function

Private Function NotNullTerminatedArgument(ByRef Context As CStringContext, _
    ByRef CallValue As NotNullTerminatedCall, ByVal Ordinal As Integer, _
    ByRef Fact As SemanticExpressionFact, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As LongInt NodeId
    Return CStringArgument(Context, CallValue.CallSlot, Ordinal, Fact, NodeId, _
        WorkLeft, FailureText)
End Function

Private Function NotNullTerminatedCallExpression( _
    ByRef Context As CStringContext, ByRef CallValue As NotNullTerminatedCall, _
    ByRef Fact As SemanticExpressionFact, ByRef FailureText As String) As Integer
    Dim As LongInt Identity = _
        Context.Calls.Nodes(CallValue.CallSlot).ExpressionId
    If Identity < 1 OrElse SemanticExpressionRead(Identity, Fact) = 0 Then
        FailureText = "not-null-terminated call expression is unavailable"
        Return 0
    End If
    Return -1
End Function

Private Function NotNullTerminatedCallOwnsExpression( _
    ByVal NodeId As LongInt, ByVal ExpressionId As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, _
           "not-null-terminated expression-link budget exceeded", _
           FailureText) = 0 Then Return 0
        If Schema27Value(RowIndex, 1) = "node" AndAlso _
           Schema27Number(RowIndex, 2) = NodeId AndAlso _
           Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Number(RowIndex, 4) = ExpressionId AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then Return -1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return 0
End Function

Private Function NotNullTerminatedLengthCall(ByRef Context As CStringContext, _
    Calls() As NotNullTerminatedCall, ByVal CallCount As LongInt, _
    ByRef LengthFact As SemanticExpressionFact, _
    ByRef SourceFact As SemanticExpressionFact, ByRef WideValue As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As SemanticExpressionFact Current
    If CStringInputReceipt(LengthFact, Current, WorkLeft, FailureText) = 0 Then _
        Return 0
    For Slot As LongInt = 0 To CallCount - 1
        If SemanticValueSpendWork(WorkLeft, _
           "not-null-terminated length-call budget exceeded", FailureText) = 0 Then _
            Return 0
        If Calls(Slot).Kind <> NNT_KIND_LENGTH Then Continue For
        If NotNullTerminatedCallOwnsExpression(Calls(Slot).NodeId, _
           Current.Identity, WorkLeft, FailureText) = 0 Then
            If Len(FailureText) Then Return 0
            Continue For
        End If
        If NotNullTerminatedArgument(Context, Calls(Slot), 0, SourceFact, _
           WorkLeft, FailureText) = 0 Then Return 0
        WideValue = Calls(Slot).WideValue
        Return -1
    Next Slot
    Return 0
End Function

Private Function NotNullTerminatedStorage(ByRef Fact As SemanticExpressionFact, _
    ByVal WideValue As Integer, ByRef Storage As CStringStorage, _
    ByRef Known As Integer, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As CStringStorage EmptyStorage
    Storage = EmptyStorage: Known = 0
    Dim As SemanticExpressionFact Current = Fact
    For Depth As Integer = 0 To C_STRING_EXPRESSION_DEPTH_LIMIT
        If SemanticValueSpendWork(WorkLeft, _
           "not-null-terminated buffer cast budget exceeded", FailureText) = 0 Then Return 0
        If SemanticExpressionUngroup(Current, Current, WorkLeft) = 0 Then
            FailureText = "not-null-terminated buffer grouping is unavailable": Return 0
        End If
        Dim As SemanticExpressionOperation Operation
        If SemanticExpressionGetOperation(Current, Operation) = 0 OrElse _
           Operation.Family <> "cast" OrElse Current.PointerDepth = 0 OrElse _
           Operation.OriginalLeft.PointerDepth = 0 Then Exit For
        ' A built-in pointer cast changes the view, not the addressed storage.
        ' Integer round trips and pointer arithmetic do not establish a buffer.
        If Current.HasStorageBytes = 0 OrElse Operation.OriginalLeft.HasStorageBytes = 0 OrElse _
           Current.StorageBytes <> Operation.OriginalLeft.StorageBytes OrElse _
           Current.ModuleOrdinal <> Operation.OriginalLeft.ModuleOrdinal OrElse _
           Current.StatementRow <> Operation.OriginalLeft.StatementRow Then Return -1
        If Operation.OriginalLeft.Identity >= Current.Identity Then
            FailureText = "not-null-terminated buffer cast provenance is invalid": Return 0
        End If
        Current = Operation.OriginalLeft
        If Depth = C_STRING_EXPRESSION_DEPTH_LIMIT Then
            FailureText = "not-null-terminated buffer cast depth exceeded": Return 0
        End If
    Next Depth
    If CStringFixedStorage(Current, Storage, Known, WorkLeft, FailureText) = 0 Then _
        Return 0
    If Known = 0 Then Return -1
    Dim As LongInt SymbolRow = Schema27Find("T", LTrim(Str(Storage.SymbolId)))
    If Storage.Rank = 0 Then
        Dim As String PrimitiveText = Schema27Value(SymbolRow, 5)
        If (WideValue AndAlso PrimitiveText <> "wstring") OrElse _
           (WideValue = 0 AndAlso PrimitiveText <> "zstring") Then Known = 0
        Return -1
    End If
    Dim As LongInt ExpectedBytes = 1
    If WideValue Then ExpectedBytes = Schema27Number(Schema27Find("Q", _
        LTrim(Str(Fact.ModuleOrdinal))), 8)
    If ExpectedBytes < 1 OrElse Storage.ElementBytes <> ExpectedBytes Then Known = 0
    Return -1
End Function

Private Function NotNullTerminatedLengthMatchesSource( _
    ByRef Context As CStringContext, Calls() As NotNullTerminatedCall, _
    ByVal CallCount As LongInt, ByRef LengthFact As SemanticExpressionFact, _
    ByRef ExpectedSource As SemanticExpressionFact, ByVal WideValue As Integer, _
    ByRef SourceStorage As CStringStorage, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As SemanticExpressionFact LengthSource
    Dim As Integer LengthWide
    If NotNullTerminatedLengthCall(Context, Calls(), CallCount, LengthFact, _
       LengthSource, LengthWide, WorkLeft, FailureText) = 0 Then Return 0
    If LengthWide <> WideValue Then Return 0
    Dim As CStringStorage LengthStorage
    Dim As Integer LengthKnown, SourceKnown
    If NotNullTerminatedStorage(LengthSource, WideValue, LengthStorage, _
       LengthKnown, WorkLeft, FailureText) = 0 OrElse _
       NotNullTerminatedStorage(ExpectedSource, WideValue, SourceStorage, _
       SourceKnown, WorkLeft, FailureText) = 0 Then Return 0
    If Len(FailureText) OrElse LengthKnown = 0 OrElse SourceKnown = 0 Then Return 0
    Return CStringSameStorage(LengthStorage, SourceStorage)
End Function

Private Function NotNullTerminatedDistinctDestination( _
    ByRef DestinationFact As SemanticExpressionFact, _
    ByRef SourceStorage As CStringStorage, ByVal WideValue As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As CStringStorage DestinationStorage
    Dim As Integer DestinationKnown
    If NotNullTerminatedStorage(DestinationFact, WideValue, DestinationStorage, _
       DestinationKnown, WorkLeft, FailureText) = 0 Then Return 0
    If Len(FailureText) OrElse DestinationKnown = 0 Then Return 0
    Return (CStringSameStorage(DestinationStorage, SourceStorage) = 0)
End Function

Private Function NotNullTerminatedZero(ByRef Fact As SemanticExpressionFact, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As SemanticNumericLiteral Literal
    If SemanticExpressionFindLiteral(Fact, Literal, WorkLeft) = 0 OrElse _
       Literal.TextComplete = 0 Then Return 0
    Dim As LongInt Value
    Return (FblintParseSemanticSignedInteger(Literal.CanonicalText, Value) AndAlso _
        Value = 0)
End Function

Private Function NotNullTerminatedPlusOne( _
    ByRef Context As CStringContext, Calls() As NotNullTerminatedCall, _
    ByVal CallCount As LongInt, ByRef LengthFact As SemanticExpressionFact, _
    ByRef FirstSource As SemanticExpressionFact, _
    ByRef SecondSource As SemanticExpressionFact, ByVal WideValue As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As SemanticExpressionFact Current
    If SemanticExpressionUngroup(LengthFact, Current, WorkLeft) = 0 Then
        FailureText = "not-null-terminated comparison grouping is unavailable"
        Return 0
    End If
    Dim As SemanticExpressionOperation Operation
    If SemanticExpressionGetOperation(Current, Operation) = 0 OrElse _
       Operation.Family <> "binary" OrElse Operation.OperatorText <> "add" Then _
        Return 0
    Dim As SemanticExpressionFact LengthInput
    If CStringLiteralOne(Operation.OriginalLeft, WorkLeft) Then
        LengthInput = Operation.OriginalRight
    ElseIf CStringLiteralOne(Operation.OriginalRight, WorkLeft) Then
        LengthInput = Operation.OriginalLeft
    Else
        Return 0
    End If
    Dim As CStringStorage SourceStorage
    If NotNullTerminatedLengthMatchesSource(Context, Calls(), CallCount, _
       LengthInput, FirstSource, WideValue, SourceStorage, WorkLeft, _
       FailureText) Then Return -1
    If Len(FailureText) Then Return 0
    Return NotNullTerminatedLengthMatchesSource(Context, Calls(), CallCount, _
        LengthInput, SecondSource, WideValue, SourceStorage, WorkLeft, _
        FailureText)
End Function

'' -------------------------------------------------------------------------
'' Policy and atomic publication
'' -------------------------------------------------------------------------

Private Function NotNullTerminatedRemember( _
    Findings() As CStringFinding, ByRef FindingCount As LongInt, _
    ByRef Context As CStringContext, ByRef CallValue As NotNullTerminatedCall, _
    ByRef MessageText As String, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As SemanticExpressionFact CallFact
    If NotNullTerminatedCallExpression(Context, CallValue, CallFact, _
       FailureText) = 0 Then Return 0
    Dim As String RuleText = NOT_NULL_TERMINATED_RULE_ID
    Dim As String CategoryText = "string"
    Return CStringRememberFinding(Findings(), FindingCount, CallFact, RuleText, _
        CategoryText, MessageText, WorkLeft, FailureText)
End Function

Private Function NotNullTerminatedCheckCall(ByRef Context As CStringContext, _
    Calls() As NotNullTerminatedCall, ByVal CallCount As LongInt, _
    ByRef CallValue As NotNullTerminatedCall, Findings() As CStringFinding, _
    ByRef FindingCount As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As Integer DestinationOrdinal = 0, SourceOrdinal, LengthOrdinal
    Select Case CallValue.Kind
    Case NNT_KIND_COPY, NNT_KIND_MOVE
        SourceOrdinal = 1: LengthOrdinal = 2
    Case NNT_KIND_COPY_SAFE, NNT_KIND_MOVE_SAFE
        SourceOrdinal = 2: LengthOrdinal = 3
    Case NNT_KIND_FIND
        DestinationOrdinal = -1: SourceOrdinal = 0: LengthOrdinal = 2
    Case NNT_KIND_COMPARE
        DestinationOrdinal = -1: SourceOrdinal = 0: LengthOrdinal = 2
    Case NNT_KIND_TRANSFORM
        SourceOrdinal = 1: LengthOrdinal = 2
    Case NNT_KIND_ERROR
        SourceOrdinal = -1: LengthOrdinal = 1
    Case Else
        Return -1
    End Select

    Dim As SemanticExpressionFact DestinationFact, SourceFact, LengthFact
    If DestinationOrdinal >= 0 Then
        If NotNullTerminatedArgument(Context, CallValue, DestinationOrdinal, _
           DestinationFact, WorkLeft, FailureText) = 0 Then Return 0
    End If
    If SourceOrdinal >= 0 Then
        If NotNullTerminatedArgument(Context, CallValue, SourceOrdinal, _
           SourceFact, WorkLeft, FailureText) = 0 Then Return 0
    End If
    If NotNullTerminatedArgument(Context, CallValue, LengthOrdinal, _
       LengthFact, WorkLeft, FailureText) = 0 Then Return 0

    If CallValue.Kind = NNT_KIND_COMPARE Then
        Dim As SemanticExpressionFact SecondSource
        If NotNullTerminatedArgument(Context, CallValue, 1, SecondSource, _
           WorkLeft, FailureText) = 0 Then Return 0
        If NotNullTerminatedPlusOne(Context, Calls(), CallCount, LengthFact, _
           SourceFact, SecondSource, CallValue.WideValue, WorkLeft, _
           FailureText) Then
            Dim As String MessageText = "comparison length includes the null " + _
                "terminator of one operand and can read one character past a " + _
                "shorter peer."
            Return NotNullTerminatedRemember(Findings(), FindingCount, Context, _
                CallValue, MessageText, WorkLeft, FailureText)
        End If
        Return IIf(Len(FailureText), 0, -1)
    End If

    If CallValue.Kind = NNT_KIND_ERROR Then
        Dim As SemanticExpressionFact IgnoredSource
        Dim As Integer LengthWide
        If NotNullTerminatedLengthCall(Context, Calls(), CallCount, LengthFact, _
           IgnoredSource, LengthWide, WorkLeft, FailureText) = 0 Then _
            Return IIf(Len(FailureText), 0, -1)
        Dim As CStringStorage DestinationStorage
        Dim As Integer DestinationKnown
        If NotNullTerminatedStorage(DestinationFact, 0, DestinationStorage, _
           DestinationKnown, WorkLeft, FailureText) = 0 Then Return 0
        If DestinationKnown = 0 OrElse LengthWide Then Return -1
        Dim As String MessageText = "error-string capacity equals a string " + _
            "length without space for the null terminator."
        Return NotNullTerminatedRemember(Findings(), FindingCount, Context, _
            CallValue, MessageText, WorkLeft, FailureText)
    End If

    Dim As CStringStorage SourceStorage
    If NotNullTerminatedLengthMatchesSource(Context, Calls(), CallCount, _
       LengthFact, SourceFact, CallValue.WideValue, SourceStorage, WorkLeft, _
       FailureText) = 0 Then Return IIf(Len(FailureText), 0, -1)

    If CallValue.Kind = NNT_KIND_FIND Then
        Dim As SemanticExpressionFact CharacterFact
        If NotNullTerminatedArgument(Context, CallValue, 1, CharacterFact, _
           WorkLeft, FailureText) = 0 Then Return 0
        If NotNullTerminatedZero(CharacterFact, WorkLeft) = 0 Then Return -1
        Dim As String MessageText = "search length excludes the null " + _
            "terminator, so this zero-character search cannot find it."
        Return NotNullTerminatedRemember(Findings(), FindingCount, Context, _
            CallValue, MessageText, WorkLeft, FailureText)
    End If

    If NotNullTerminatedDistinctDestination(DestinationFact, SourceStorage, _
       CallValue.WideValue, WorkLeft, FailureText) = 0 Then _
        Return IIf(Len(FailureText), 0, -1)
    Dim As String MessageText
    If CallValue.Kind = NNT_KIND_TRANSFORM Then
        MessageText = "transformation capacity equals the source character " + _
            "count without space for the null terminator."
    Else
        MessageText = "call copies exactly the source character count without " + _
            "the null terminator; reserve and copy one additional character."
    End If
    Return NotNullTerminatedRemember(Findings(), FindingCount, Context, _
        CallValue, MessageText, WorkLeft, FailureText)
End Function

Private Function NotNullTerminatedCollect(ByRef Context As CStringContext, _
    Calls() As NotNullTerminatedCall, ByVal CallCount As LongInt, _
    Findings() As CStringFinding, ByRef FindingCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    For Slot As LongInt = 0 To CallCount - 1
        If Calls(Slot).Kind = NNT_KIND_LENGTH Then Continue For
        If SemanticValueSpendWork(WorkLeft, _
           "not-null-terminated policy budget exceeded", FailureText) = 0 Then _
            Return 0
        If NotNullTerminatedCheckCall(Context, Calls(), CallCount, Calls(Slot), _
           Findings(), FindingCount, WorkLeft, FailureText) = 0 Then Return 0
    Next Slot
    Return -1
End Function

Private Function NotNullTerminatedPublish(Findings() As CStringFinding, _
    ByVal FindingCount As LongInt, ByRef WorkLeft As LongInt) As Integer
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To FindingCount - 1
        With Findings(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, _
               .RuleText, .MessageText) = 0 Then Return 0
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then Return 0
    For Slot As LongInt = 0 To FindingCount - 1
        With Findings(Slot)
            ConstantReportAt .Path, CInt(.LineNumber), CInt(.ColumnNumber), _
                .RuleText, .MessageText, .CategoryText, SEVERITY_WARNING
        End With
    Next Slot
    Return -1
End Function

Sub RunNotNullTerminatedChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse _
       RuleIsEnabled(NOT_NULL_TERMINATED_RULE_ID, "string") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse _
       ContractFactsComplete = 0 OrElse Schema27FactsComplete = 0 Then
        If Options.RequireSemantic OrElse SelectedRuleCount > 0 Then _
            RecordAnalysisFailure "fb-linter: not-null-terminated-result requires a complete compiler model for " + RootPath
        Exit Sub
    End If
    Dim As String FailureText
    If CStringCapabilitiesAvailable(FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As LongInt WorkLeft = NOT_NULL_TERMINATED_WORK_LIMIT
    If SemanticVerifySourceInputs(WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As CStringContext Context
    Dim As NotNullTerminatedCall Calls()
    Dim As LongInt CallCount
    If NotNullTerminatedBuildContext(Context, Calls(), CallCount, WorkLeft, _
       FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As CStringFinding Findings(0 To 31)
    Dim As LongInt FindingCount
    If NotNullTerminatedCollect(Context, Calls(), CallCount, Findings(), _
       FindingCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    ConstantInitializeReporting
    If NotNullTerminatedPublish(Findings(), FindingCount, WorkLeft) = 0 Then _
        RecordAnalysisFailure "fb-linter: not-null-terminated-result publication refused for " + RootPath
End Sub

#EndIf
'' end of fb_linter_not_null_terminated.bi
