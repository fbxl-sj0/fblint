' Project: fb-linter
' File: fb_linter_file_eof_predicates.bi
' Purpose: Evaluate the small compiler-owned EOF predicate domain.
' Responsibilities: Exact constants, selected conversions and comparison polarity.
' This file intentionally does NOT evaluate arbitrary calls or infer common types.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_FILE_EOF_PREDICATES_BI
#Define FB_LINTER_FILE_EOF_PREDICATES_BI

' NumericRangeValue avoids negating the signed minimum. Integer conversion
' uses an unsigned bit pattern and the target width from Y; no shift by 64
' or signed overflow is needed. Floating conversion is retained only where
' the represented integer is exact, so this is not a rounding evaluator.
Private Function FileEofConvert(ByVal ExpressionRow As LongInt, ByRef Value As NumericRangeValue) As Integer
    If (Schema27Number(ExpressionRow, 12) And &H1FF) = 1 Then
        Value.Magnitude = IIf(Value.Magnitude = 0, 0, 1)
        Value.NegativeValue = (Value.Magnitude <> 0)
        Return -1
    End If
    Dim As ConversionNumericType SelectedType
    If NumericSemanticExpressionType(ExpressionRow, SelectedType) = 0 Then Return 0
    If SelectedType.IsFloating Then
        Dim As ULongInt ExactLimit = 1ull Shl 53
        If SelectedType.BitWidth = 32 Then ExactLimit = 1ull Shl 24
        Return (Value.Magnitude <= ExactLimit)
    End If
    Dim As ULongInt MaskValue = NumericRangeMask(SelectedType.BitWidth)
    Dim As ULongInt BitsValue = Value.Magnitude And MaskValue
    If Value.NegativeValue AndAlso Value.Magnitude > 0 Then BitsValue = MaskValue - ((Value.Magnitude - 1) And MaskValue)
    Value.NegativeValue = 0
    If SelectedType.IsSigned AndAlso (BitsValue And (1ull Shl (SelectedType.BitWidth - 1))) <> 0 Then
        Value.Magnitude = MaskValue - BitsValue + 1
        Value.NegativeValue = -1
    Else
        Value.Magnitude = BitsValue
    End If
    Return -1
End Function

Private Function FileEofComplement(ByVal ExpressionRow As LongInt, ByRef Value As NumericRangeValue) As Integer
    If (Schema27Number(ExpressionRow, 12) And &H1FF) = 1 Then
        Value.Magnitude = IIf(Value.Magnitude = 0, 1, 0)
        Value.NegativeValue = (Value.Magnitude <> 0)
        Return -1
    End If
    Dim As ConversionNumericType ResultType
    If NumericSemanticExpressionType(ExpressionRow, ResultType) = 0 OrElse ResultType.IsFloating Then Return 0
    Dim As ULongInt MaskValue = NumericRangeMask(ResultType.BitWidth)
    Dim As ULongInt BitsValue = Value.Magnitude And MaskValue
    If Value.NegativeValue AndAlso Value.Magnitude > 0 Then BitsValue = MaskValue - ((Value.Magnitude - 1) And MaskValue)
    Value.Magnitude = MaskValue Xor BitsValue
    Value.NegativeValue = 0
    Return FileEofConvert(ExpressionRow, Value)
End Function

Private Function FileEofComparison(ByRef OperationText As String, ByRef LeftValue As NumericRangeValue, _
    ByRef RightValue As NumericRangeValue, ByRef ResultValue As NumericRangeValue) As Integer
    Dim As Integer Comparison = NumericRangeCompare(LeftValue, RightValue)
    Dim As Integer TruthValue
    Select Case OperationText
    Case "equal": TruthValue = (Comparison = 0)
    Case "not-equal": TruthValue = (Comparison <> 0)
    Case "less-than": TruthValue = (Comparison < 0)
    Case "less-or-equal": TruthValue = (Comparison <= 0)
    Case "greater-than": TruthValue = (Comparison > 0)
    Case "greater-or-equal": TruthValue = (Comparison >= 0)
    Case Else: Return 0
    End Select
    ResultValue.Magnitude = IIf(TruthValue, 1, 0)
    ResultValue.NegativeValue = (TruthValue <> 0)
    Return -1
End Function

' Evaluate two hypothetical runtime results, EOF false/true (0/-1), using
' the retained parsed tree and the compiler's selected operand conversions.
' A successful proof contains one actual EOF call. Unknown or overloaded
' operands stay unknown, including conditions with additional runtime calls.
Private Function FileEofPredicate(ByVal ExpressionRow As LongInt, ByVal EofTruth As Integer, _
    ByRef CallId As LongInt, ByRef Value As NumericRangeValue, ByRef Context As FileEofContext, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    ExpressionRow = ExpressionParsedResult(ExpressionRow, Context.Origins(), Context.NextOrigins(), WorkLeft)
    ExpressionRow = NumericUngroup(ExpressionRow, WorkLeft)
    Dim As LongInt ExpressionId = Schema27Number(ExpressionRow, 1)
    If ExpressionId < 1 OrElse ExpressionId > UBound(Context.EofExpressions) OrElse _
       Schema27Value(ExpressionRow, 11) = "overloaded" Then Return 0
    Dim As LongInt EofCall = Context.EofExpressions(ExpressionId)
    If EofCall > 0 Then
        If CallId > 0 AndAlso CallId <> EofCall Then Return 0
        CallId = EofCall
        Value.Magnitude = IIf(EofTruth, 1, 0): Value.NegativeValue = (EofTruth <> 0)
        Return -1
    End If
    If NumericSemanticInteger(ExpressionRow, Value.Magnitude, Value.NegativeValue) Then Return -1
    If NumericPolicyZero(ExpressionRow) Then Value.Magnitude = 0: Value.NegativeValue = 0: Return -1
    Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
    Dim As LongInt LeftRow = Schema27Find("E", Schema27Value(OperandRow, 4))
    Dim As LongInt RightRow = Schema27Find("E", Schema27Value(OperandRow, 5))
    Dim As String KindText = Schema27Value(OperandRow, 2)
    If KindText = "cast" Then
        If FileEofPredicate(LeftRow, EofTruth, CallId, Value, Context, WorkLeft, Depth + 1) = 0 Then Return 0
        Return FileEofConvert(ExpressionRow, Value)
    End If
    If KindText = "unary" AndAlso Schema27Value(OperandRow, 3) = "not" Then
        If FileEofPredicate(LeftRow, EofTruth, CallId, Value, Context, WorkLeft, Depth + 1) = 0 Then Return 0
        Return FileEofComplement(ExpressionRow, Value)
    End If
    If KindText <> "binary" Then Return 0
    Dim As NumericRangeValue LeftValue, RightValue
    If FileEofPredicate(LeftRow, EofTruth, CallId, LeftValue, Context, WorkLeft, Depth + 1) = 0 OrElse _
       FileEofPredicate(RightRow, EofTruth, CallId, RightValue, Context, WorkLeft, Depth + 1) = 0 Then Return 0
    Dim As LongInt SelectedLeft = NumericSelectedOperand(ExpressionId, 0)
    Dim As LongInt SelectedRight = NumericSelectedOperand(ExpressionId, -1)
    If SelectedLeft < 1 OrElse SelectedRight < 1 OrElse _
       FileEofConvert(SelectedLeft, LeftValue) = 0 OrElse FileEofConvert(SelectedRight, RightValue) = 0 Then Return 0
    Dim As String OperationText = Schema27Value(OperandRow, 3)
    Return FileEofComparison(OperationText, LeftValue, RightValue, Value)
End Function

#EndIf
' end of fb_linter_file_eof_predicates.bi
