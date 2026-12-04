' Project: fb-linter floating accuracy inputs
' File: fb_linter_floating_accuracy_inputs.bi
' Purpose: Read original floating operations and exact selected numeric domains.
' Responsibilities: Pure identities, constants, intrinsic bindings and body guards.
' This file intentionally does NOT approximate constants or choose rewrites.
#Ifndef FB_LINTER_FLOATING_ACCURACY_INPUTS_BI
#Define FB_LINTER_FLOATING_ACCURACY_INPUTS_BI
#Include Once "fb_linter_floating_call_inputs.bi"

Enum FloatingAccuracyPattern
    FLOAT_ACCURACY_NONE
    FLOAT_ACCURACY_FMA
    FLOAT_ACCURACY_EXP2
    FLOAT_ACCURACY_EXP
    FLOAT_ACCURACY_SQRT
    FLOAT_ACCURACY_SQUARE
    FLOAT_ACCURACY_LOG2
    FLOAT_ACCURACY_LOG10
    FLOAT_ACCURACY_NATURAL_LOG
    FLOAT_ACCURACY_RADIANS
    FLOAT_ACCURACY_DEGREES
    FLOAT_ACCURACY_ABS
    FLOAT_ACCURACY_NEGATIVE_ABS
    FLOAT_ACCURACY_INTEGER_ABS
    FLOAT_ACCURACY_INTEGER_NEGATIVE_ABS
    FLOAT_ACCURACY_PROMOTED_ABS
    FLOAT_ACCURACY_PROMOTED_NEGATIVE_ABS
    FLOAT_ACCURACY_EXPM1
    FLOAT_ACCURACY_LOG1P
    FLOAT_ACCURACY_HYPOT
    FLOAT_ACCURACY_CBRT
End Enum

Private Function FloatingAccuracyOriginal(ByRef Fact As SemanticExpressionFact, ByRef Keys As FloatingAccuracyContext, _
    ByRef Result As SemanticExpressionFact, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt RowIndex = ExpressionParsedResult(Fact.RowIndex, Keys.Values.OriginHeads(), Keys.Values.NextOrigins(), WorkLeft)
    If RowIndex = 0 OrElse SemanticExpressionRead(Schema27Number(RowIndex, 1), Result) = 0 Then Return 0
    Dim As SemanticExpressionFact Ungrouped
    If SemanticExpressionUngroup(Result, Ungrouped, WorkLeft) = 0 Then Return 0
    Result = Ungrouped: Return -1
End Function

Private Function FloatingAccuracyFloat(ByRef Fact As SemanticExpressionFact) As Integer
    Return (SemanticExpressionLive(Fact) AndAlso Fact.PointerDepth = 0 AndAlso Fact.SubtypeId = 0 AndAlso _
        (Fact.Primitive = "single" OrElse Fact.Primitive = "double"))
End Function

Private Function FloatingAccuracyBinary(ByRef Fact As SemanticExpressionFact, ByVal OperationText As String, _
    ByRef Keys As FloatingAccuracyContext, ByRef Operation As SemanticExpressionOperation, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As SemanticExpressionFact Original
    If FloatingAccuracyOriginal(Fact, Keys, Original, WorkLeft) = 0 Then Return 0
    If OperationText = "power" Then
        Dim As FloatingAccuracyCall CallFact
        If FloatingCallRead(Original, Keys, CallFact, WorkLeft, FailureText) Then
            If CallFact.Kind = FLOAT_CALL_POW Then
                Dim As SemanticExpressionOperation EmptyOperation
                Operation = EmptyOperation
                Operation.Result = CallFact.Result
                Operation.OriginalLeft = CallFact.Inputs(0): Operation.OriginalRight = CallFact.Inputs(1)
                Operation.Family = "external-binary": Operation.OperatorText = "power"
                Return -1
            End If
        End If
        If Len(FailureText) Then Return 0
    End If
    If SemanticExpressionGetOperation(Original, Operation) = 0 Then Return 0
    If Operation.Family <> "binary" OrElse Operation.OperatorText <> OperationText OrElse _
       FloatingAccuracyFloat(Operation.Result) = 0 OrElse SemanticNumericBuiltinResult(Operation) = 0 OrElse _
       SemanticNumericOperandsCovered(Operation) = 0 Then Return 0
    If Operation.HasSelectedOperands = 0 Then FailureText = "floating accuracy selected operands are unavailable": Return 0
    If SemanticNumericSelectionConsistent(Operation.OriginalLeft, Operation.SelectedLeft) = 0 OrElse _
       SemanticNumericSelectionConsistent(Operation.OriginalRight, Operation.SelectedRight) = 0 Then
        FailureText = "floating accuracy selected operands disagree with their inputs": Return 0
    End If
    If SemanticExpressionSameType(Operation.Result, Operation.SelectedLeft) = 0 OrElse _
       SemanticExpressionSameType(Operation.Result, Operation.SelectedRight) = 0 Then Return 0
    Return -1
End Function

Private Function FloatingAccuracyIntrinsic(ByRef Fact As SemanticExpressionFact, ByVal OperationText As String, _
    ByRef Keys As FloatingAccuracyContext, ByRef Operation As SemanticExpressionOperation, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As SemanticExpressionFact Original
    If FloatingAccuracyOriginal(Fact, Keys, Original, WorkLeft) = 0 Then Return 0
    Dim As FloatingAccuracyCall CallFact
    If FloatingCallRead(Original, Keys, CallFact, WorkLeft, FailureText) Then
        ' Ratio classification accepts equal log bases. Cancellation advice
        ' still requests only the natural logarithm, never log2 or log10.
        Dim As Integer AnyLogarithm = (OperationText = "any-logarithm" AndAlso _
            (CallFact.Kind = FLOAT_CALL_LOG OrElse CallFact.Kind = FLOAT_CALL_LOG2 OrElse CallFact.Kind = FLOAT_CALL_LOG10))
        If (OperationText = "exponential" AndAlso CallFact.Kind = FLOAT_CALL_EXP) OrElse _
           (OperationText = "logarithm" AndAlso CallFact.Kind = FLOAT_CALL_LOG) OrElse _
           (OperationText = "square-root" AndAlso CallFact.Kind = FLOAT_CALL_SQRT) OrElse AnyLogarithm Then
            Dim As SemanticExpressionOperation EmptyOperation
            Operation = EmptyOperation
            Operation.Result = CallFact.Result: Operation.OriginalLeft = CallFact.Inputs(0)
            Operation.Family = "external-unary": Operation.OperatorText = OperationText
            If AnyLogarithm Then
                Select Case CallFact.Kind
                Case FLOAT_CALL_LOG: Operation.OperatorText = "logarithm"
                Case FLOAT_CALL_LOG2: Operation.OperatorText = "base-two-logarithm"
                Case FLOAT_CALL_LOG10: Operation.OperatorText = "base-ten-logarithm"
                End Select
            End If
            Return -1
        End If
    End If
    If Len(FailureText) Then Return 0
    If SemanticExpressionGetOperation(Original, Operation) = 0 Then Return 0
    Dim As String BuiltinText = IIf(OperationText = "any-logarithm", "logarithm", OperationText)
    Return (Operation.Family = "intrinsic-unary" AndAlso Operation.OperatorText = BuiltinText AndAlso _
        Schema27Value(Original.RowIndex, 11) = "builtin" AndAlso FloatingAccuracyFloat(Original) AndAlso _
        SemanticExpressionIsNumeric(Operation.OriginalLeft))
End Function

Private Function FloatingAccuracyConstant(ByRef Fact As SemanticExpressionFact, ByRef Bits As ULongInt) As Integer
    If SemanticExpressionIsNumeric(Fact) = 0 OrElse Fact.ValueRow = 0 Then Return 0
    If Fact.ValueKind = "float64-bits" Then
        If ConversionFloatBits(Fact.ValueText, Bits) = 0 Then Return 0
        Return ((Bits And &H7FF0000000000000ULL) <> &H7FF0000000000000ULL)
    End If
    Return 0
End Function

Private Function FloatingAccuracyValue(ByRef Fact As SemanticExpressionFact, ByVal Expected As Double) As Integer
    Dim As ConversionFloat64 Value
    If FloatingAccuracyConstant(Fact, Value.Bits) Then Return (Value.Value = Expected)
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If Fact.ValueRow > 0 AndAlso (Fact.ValueKind = "signed" OrElse Fact.ValueKind = "unsigned") AndAlso _
       ConversionIntegerMagnitude(Fact.ValueText, Magnitude, NegativeValue) Then
        Value.Value = CDbl(Magnitude)
        If NegativeValue Then Value.Value = -Value.Value
        Return (Value.Value = Expected)
    End If
    Return 0
End Function

Private Function FloatingAccuracyOperandConstant(ByRef Operation As SemanticExpressionOperation, ByVal Ordinal As Integer, _
    ByRef Keys As FloatingAccuracyContext, ByRef Bits As ULongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If Operation.Family = "external-binary" OrElse Operation.Family = "external-unary" Then
        Dim As FloatingAccuracyCall CallFact
        If FloatingCallRead(Operation.Result, Keys, CallFact, WorkLeft, FailureText) = 0 Then Return 0
        Return FloatingCallConstant(CallFact, Ordinal, Bits, FailureText)
    End If
    If Operation.Family = "intrinsic-unary" Then
        If Ordinal <> 0 OrElse FloatingAccuracyConstant(Operation.OriginalLeft, Bits) = 0 Then Return 0
        ' The compiler's folded Single payload can still occupy binary64.
        ' Compare the actual operand domain rather than its accumulator width.
        If Operation.Result.Primitive = "single" Then FloatingCallSingleBits Bits
        Return -1
    End If
    If Ordinal = 0 Then Return FloatingAccuracyConstant(Operation.SelectedLeft, Bits)
    Return FloatingAccuracyConstant(Operation.SelectedRight, Bits)
End Function

Private Function FloatingAccuracyOperandValue(ByRef Operation As SemanticExpressionOperation, ByVal Ordinal As Integer, _
    ByVal Expected As Double, ByRef Keys As FloatingAccuracyContext, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If Operation.Family = "external-binary" OrElse Operation.Family = "external-unary" OrElse _
       Operation.Family = "intrinsic-unary" Then
        Dim As ConversionFloat64 Value
        If FloatingAccuracyOperandConstant(Operation, Ordinal, Keys, Value.Bits, WorkLeft, FailureText) = 0 Then
            If Operation.Family = "intrinsic-unary" AndAlso Ordinal = 0 Then _
                Return FloatingAccuracyValue(Operation.OriginalLeft, Expected)
            Return 0
        End If
        Return (Value.Value = Expected)
    End If
    If Ordinal = 0 Then Return FloatingAccuracyValue(Operation.SelectedLeft, Expected)
    Return FloatingAccuracyValue(Operation.SelectedRight, Expected)
End Function

Private Function FloatingAccuracyCanonicalE(ByRef Operation As SemanticExpressionOperation, ByVal Ordinal As Integer, _
    ByRef Keys As FloatingAccuracyContext, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As ULongInt Bits
    If FloatingAccuracyOperandConstant(Operation, Ordinal, Keys, Bits, WorkLeft, FailureText) = 0 Then Return 0
    ' Nearest representations of e: binary64, then binary32 expanded to binary64.
    Return ((Operation.Result.Primitive = "double" AndAlso Bits = &H4005BF0A8B145769ULL) OrElse _
        (Operation.Result.Primitive = "single" AndAlso Bits = &H4005BF0A80000000ULL))
End Function

Private Function FloatingAccuracyPure(ByRef Fact As SemanticExpressionFact, ByRef Keys As FloatingAccuracyContext, _
    ByRef WorkLeft As LongInt) As Integer
    Return (Len(RepeatedSourceKey(Fact.RowIndex, Keys.Values, WorkLeft)) > 0)
End Function

Private Function FloatingAccuracyEqual(ByRef LeftFact As SemanticExpressionFact, ByRef RightFact As SemanticExpressionFact, _
    ByRef Keys As FloatingAccuracyContext, ByRef WorkLeft As LongInt) As Integer
    Dim As String LeftKey = RepeatedSourceKey(LeftFact.RowIndex, Keys.Values, WorkLeft)
    If Len(LeftKey) = 0 Then Return 0
    Dim As String RightKey = RepeatedSourceKey(RightFact.RowIndex, Keys.Values, WorkLeft)
    Return (Len(RightKey) > 0 AndAlso LeftKey = RightKey)
End Function

Private Function FloatingAccuracySquare(ByRef Fact As SemanticExpressionFact, ByRef Keys As FloatingAccuracyContext, _
    ByRef BaseFact As SemanticExpressionFact, ByRef Domain As SemanticExpressionFact, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As SemanticExpressionOperation Operation
    If FloatingAccuracyBinary(Fact, "multiply", Keys, Operation, WorkLeft, FailureText) Then
        If FloatingAccuracyEqual(Operation.OriginalLeft, Operation.OriginalRight, Keys, WorkLeft) Then
            BaseFact = Operation.OriginalLeft: Domain = Operation.Result: Return -1
        End If
    ElseIf FloatingAccuracyBinary(Fact, "power", Keys, Operation, WorkLeft, FailureText) Then
        If FloatingAccuracyOperandValue(Operation, 1, 2, Keys, WorkLeft, FailureText) AndAlso FloatingAccuracyPure(Operation.OriginalLeft, Keys, WorkLeft) Then
            BaseFact = Operation.OriginalLeft: Domain = Operation.Result: Return -1
        End If
    End If
    Return 0
End Function

Private Function FloatingAccuracyProduct(ByRef Fact As SemanticExpressionFact, ByRef Keys As FloatingAccuracyContext, _
    ByRef Operation As SemanticExpressionOperation, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If FloatingAccuracyBinary(Fact, "multiply", Keys, Operation, WorkLeft, FailureText) Then Return -1
    Dim As SemanticExpressionFact BaseFact, Domain
    If FloatingAccuracySquare(Fact, Keys, BaseFact, Domain, WorkLeft, FailureText) = 0 Then Return 0
    ' A selected power of two has one source evaluation. Only a stable base may
    ' be used twice as the fused operation's multiplicands. Keep the power's
    ' selected domain, rather than inferring a domain from its source literal.
    Operation.Result = Domain
    Operation.OriginalLeft = BaseFact
    Operation.OriginalRight = BaseFact
    Return -1
End Function

Private Function FloatingAccuracyFusedNorm(ByRef Fact As SemanticExpressionFact, ByRef Domain As SemanticExpressionFact, _
    ByRef Keys As FloatingAccuracyContext, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As SemanticExpressionFact Original, RightBase, RightDomain
    If FloatingAccuracyOriginal(Fact, Keys, Original, WorkLeft) = 0 Then Return 0
    Dim As FloatingAccuracyCall CallFact
    If FloatingCallRead(Original, Keys, CallFact, WorkLeft, FailureText) = 0 Then Return 0
    If CallFact.Kind <> FLOAT_CALL_FMA OrElse SemanticExpressionSameType(CallFact.Result, Domain) = 0 Then Return 0
    Return (FloatingAccuracyEqual(CallFact.Inputs(0), CallFact.Inputs(1), Keys, WorkLeft) AndAlso _
        FloatingAccuracySquare(CallFact.Inputs(2), Keys, RightBase, RightDomain, WorkLeft, FailureText) AndAlso _
        SemanticExpressionSameType(RightDomain, Domain))
End Function

#Include Once "fb_linter_integer_abs_inputs.bi"

' The comparison and negated-arm proof is shared by expression and statement
' choices. It reads compiler operators and stable value identities only.
Private Function FloatingAccuracySignTest(ByRef Condition As SemanticExpressionFact, ByRef Keys As FloatingAccuracyContext, _
    ByRef Subject As SemanticExpressionFact, ByRef NegativeOnTrue As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As SemanticExpressionFact TestFact
    Dim As SemanticExpressionOperation TestOperation
    If FloatingAccuracyOriginal(Condition, Keys, TestFact, WorkLeft) = 0 OrElse _
       SemanticExpressionGetOperation(TestFact, TestOperation) = 0 OrElse TestOperation.Family <> "binary" OrElse _
       SemanticNumericBuiltinResult(TestOperation) = 0 Then Return 0
    Dim As String CompareText = TestOperation.OperatorText
    Subject = TestOperation.OriginalLeft
    Dim As SemanticExpressionFact ZeroFact = TestOperation.OriginalRight
    Dim As ConversionNumericType IntegerType
    If FloatingAccuracyValue(Subject, 0) Then
        Swap Subject, ZeroFact: CompareText = NumericReverseComparison(CompareText)
    End If
    If FloatingAccuracyValue(ZeroFact, 0) = 0 OrElse FloatingAccuracyPure(ZeroFact, Keys, WorkLeft) = 0 OrElse _
       (FloatingAccuracyFloat(Subject) = 0 AndAlso FloatingIntegerAbsType(Subject, IntegerType) = 0) OrElse _
       FloatingAccuracyPure(Subject, Keys, WorkLeft) = 0 Then Return 0
    If FloatingAccuracyFloat(Subject) = 0 Then
        If FloatingIntegerAbsComparison(TestOperation, Subject, FailureText) = 0 Then Return 0
    End If
    Select Case CompareText
    Case "less-than", "less-or-equal": NegativeOnTrue = -1
    Case "greater-than", "greater-or-equal": NegativeOnTrue = 0
    Case Else: Return 0
    End Select
    Return -1
End Function

Private Function FloatingAccuracySignedChoice(ByRef Condition As SemanticExpressionFact, ByRef TrueFact As SemanticExpressionFact, _
    ByRef FalseFact As SemanticExpressionFact, ByRef Fact As SemanticExpressionFact, ByRef Keys As FloatingAccuracyContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String, ByVal StatementChoice As Integer = 0) As Integer
    Dim As SemanticExpressionFact Subject
    Dim As Integer NegativeOnTrue
    If FloatingAccuracySignTest(Condition, Keys, Subject, NegativeOnTrue, WorkLeft, FailureText) = 0 Then Return 0
    If FloatingAccuracyFloat(Subject) = 0 Then _
        Return FloatingIntegerAbsChoice(Subject, NegativeOnTrue, TrueFact, FalseFact, Fact, Keys, WorkLeft, FailureText, StatementChoice)
    If SemanticExpressionSameType(Subject, Fact) = 0 Then Return 0
    Dim As Integer NegatedArm
    For Arm As Integer = 1 To 2
        Dim As SemanticExpressionFact ArmFact = IIf(Arm = 1, TrueFact, FalseFact), Original
        Dim As SemanticExpressionOperation UnaryOperation
        If FloatingAccuracyOriginal(ArmFact, Keys, Original, WorkLeft) = 0 Then Return 0
        If SemanticExpressionGetOperation(Original, UnaryOperation) AndAlso UnaryOperation.Family = "unary" AndAlso _
           UnaryOperation.OperatorText = "negate" AndAlso Schema27Value(Original.RowIndex, 11) = "builtin" Then
            If NegatedArm OrElse FloatingAccuracyEqual(Subject, UnaryOperation.OriginalLeft, Keys, WorkLeft) = 0 Then Return 0
            NegatedArm = Arm
        ElseIf FloatingAccuracyEqual(Subject, Original, Keys, WorkLeft) = 0 Then
            Return 0
        End If
    Next Arm
    If NegatedArm = 0 Then Return 0
    If (NegativeOnTrue AndAlso NegatedArm = 1) OrElse (NegativeOnTrue = 0 AndAlso NegatedArm = 2) Then Return FLOAT_ACCURACY_ABS
    Return FLOAT_ACCURACY_NEGATIVE_ABS
End Function

Private Function FloatingAccuracyAbs(ByRef Fact As SemanticExpressionFact, ByRef Keys As FloatingAccuracyContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt ConditionId, TrueId, FalseId
    Dim As String IdentityText = LTrim(Str(Fact.Identity))
    If Schema27Find("K", "expression", IdentityText, "original-iif-inputs") = 0 Then Return 0
    If ExpressionReceiptIIfArguments(IdentityText, Fact.RowIndex, ConditionId, TrueId, FalseId) = 0 Then
        FailureText = "floating accuracy original IIf inputs are unavailable": Return 0
    End If
    Dim As SemanticExpressionFact Condition, TrueFact, FalseFact
    If SemanticExpressionRead(ConditionId, Condition) = 0 OrElse SemanticExpressionRead(TrueId, TrueFact) = 0 OrElse _
       SemanticExpressionRead(FalseId, FalseFact) = 0 Then FailureText = "floating accuracy IIf input identity is unavailable": Return 0
    Return FloatingAccuracySignedChoice(Condition, TrueFact, FalseFact, Fact, Keys, WorkLeft, FailureText)
End Function

Private Function FloatingAccuracyBodyGuards(Blocked() As UByte, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As LongInt BodyRow = Schema27First("P")
    Do While BodyRow > 0
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "floating accuracy body guard work limit exceeded": Return 0
        Dim As String SymbolText = Schema27Value(BodyRow, 1)
        Dim As LongInt SymbolRow = Schema27Find("T", SymbolText), SignatureRow = Schema27Find("F", SymbolText)
        Dim As String ConventionText = Schema27Value(SignatureRow, 3)
        Dim As String TargetText = Schema27Value(Schema27Find("Q", LTrim(Str(Schema27Rows(BodyRow).ModuleOrdinal))), 2)
        If ConventionText = "cdecl" OrElse (ConventionText = "stdcall" AndAlso TargetText = "win64") Then
            Dim As String AliasText = Schema27Value(SymbolRow, 15)
            If Right(AliasText, 1) = "f" Then AliasText = Left(AliasText, Len(AliasText) - 1)
            Select Case AliasText
            Case "exp": Blocked(FLOAT_ACCURACY_EXPM1) = 1: Blocked(FLOAT_ACCURACY_EXP) = 1
            Case "expm1": Blocked(FLOAT_ACCURACY_EXPM1) = 1
            Case "log"
                Blocked(FLOAT_ACCURACY_LOG1P) = 1: Blocked(FLOAT_ACCURACY_LOG2) = 1
                Blocked(FLOAT_ACCURACY_LOG10) = 1: Blocked(FLOAT_ACCURACY_NATURAL_LOG) = 1
            Case "log1p": Blocked(FLOAT_ACCURACY_LOG1P) = 1
            Case "sqrt": Blocked(FLOAT_ACCURACY_HYPOT) = 1: Blocked(FLOAT_ACCURACY_SQRT) = 1
            Case "hypot": Blocked(FLOAT_ACCURACY_HYPOT) = 1
            Case "pow"
                For Pattern As Integer = FLOAT_ACCURACY_EXP2 To FLOAT_ACCURACY_SQUARE
                    Blocked(Pattern) = 1
                Next Pattern
                Blocked(FLOAT_ACCURACY_CBRT) = 1
            Case "exp2": Blocked(FLOAT_ACCURACY_EXP2) = 1
            Case "log2": Blocked(FLOAT_ACCURACY_LOG2) = 1
            Case "log10": Blocked(FLOAT_ACCURACY_LOG10) = 1
            Case "fma": Blocked(FLOAT_ACCURACY_FMA) = 1
            Case "fabs": Blocked(FLOAT_ACCURACY_ABS) = 1: Blocked(FLOAT_ACCURACY_NEGATIVE_ABS) = 1
            Case "cbrt": Blocked(FLOAT_ACCURACY_CBRT) = 1
            End Select
        End If
        BodyRow = Schema27Rows(BodyRow).NextTag
    Loop
    Return -1
End Function

#EndIf
' end of fb_linter_floating_accuracy_inputs.bi
