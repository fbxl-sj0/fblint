' Project: fb-linter floating angle inputs
' File: fb_linter_floating_angle_inputs.bi
' Purpose: Identify degree/radian arithmetic in the compiler-selected domain.
' Responsibilities: Exact coefficients, builtin operations and single input evaluation.
' This file intentionally does NOT infer units from names or rewrite expressions.
#Ifndef FB_LINTER_FLOATING_ANGLE_INPUTS_BI
#Define FB_LINTER_FLOATING_ANGLE_INPUTS_BI

Private Function FloatingAngleCoefficient(ByRef Operation As SemanticExpressionOperation, ByVal Ordinal As Integer, _
    ByVal PiCoefficient As Integer, ByRef Keys As FloatingAccuracyContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As SemanticExpressionFact SourceOperand, SelectedOperand
    If Ordinal = 0 Then
        SourceOperand = Operation.OriginalLeft: SelectedOperand = Operation.SelectedLeft
    Else
        SourceOperand = Operation.OriginalRight: SelectedOperand = Operation.SelectedRight
    End If
    If FloatingAccuracyPure(SourceOperand, Keys, WorkLeft) = 0 Then Return 0
    Dim As ULongInt Bits
    If FloatingAccuracyOperandConstant(Operation, Ordinal, Keys, Bits, WorkLeft, FailureText) = 0 Then
        If PiCoefficient Then Return 0
        Return FloatingAccuracyValue(SelectedOperand, 180)
    End If
    If Operation.Result.Primitive = "single" Then FloatingCallSingleBits Bits
    ' Pi is the nearest value in each selected domain. A half-turn is exactly
    ' 180 in both; binary32 pi is represented here as its binary64 expansion.
    If PiCoefficient Then
        Return ((Operation.Result.Primitive = "double" AndAlso Bits = &H400921FB54442D18ULL) OrElse _
            (Operation.Result.Primitive = "single" AndAlso Bits = &H400921FB60000000ULL))
    End If
    Return (Bits = &H4066800000000000ULL)
End Function

Private Function FloatingAnglePair(ByRef InputFact As SemanticExpressionFact, _
    ByRef Numerator As SemanticExpressionOperation, ByVal NumeratorOrdinal As Integer, _
    ByRef Denominator As SemanticExpressionOperation, ByRef Keys As FloatingAccuracyContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As SemanticExpressionFact OriginalInput
    If FloatingAccuracyOriginal(InputFact, Keys, OriginalInput, WorkLeft) = 0 Then Return 0
    ' An already constant expression has no runtime division to remove. This
    ' also excludes the correct x * (pi / 180) form when its factor is visited.
    If OriginalInput.ValueRow > 0 Then Return 0
    If FloatingAngleCoefficient(Numerator, NumeratorOrdinal, -1, Keys, WorkLeft, FailureText) AndAlso _
       FloatingAngleCoefficient(Denominator, 1, 0, Keys, WorkLeft, FailureText) Then Return FLOAT_ACCURACY_RADIANS
    If FloatingAngleCoefficient(Numerator, NumeratorOrdinal, 0, Keys, WorkLeft, FailureText) AndAlso _
       FloatingAngleCoefficient(Denominator, 1, -1, Keys, WorkLeft, FailureText) Then Return FLOAT_ACCURACY_DEGREES
    Return 0
End Function

Private Function FloatingAngleOperation(ByRef Operation As SemanticExpressionOperation, ByRef Keys As FloatingAccuracyContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As SemanticExpressionOperation Child
    Dim As Integer Pattern
    If Operation.OperatorText = "divide" Then
        If FloatingAccuracyBinary(Operation.OriginalLeft, "multiply", Keys, Child, WorkLeft, FailureText) = 0 OrElse _
           SemanticExpressionSameType(Operation.Result, Child.Result) = 0 Then Return 0
        Pattern = FloatingAnglePair(Child.OriginalLeft, Child, 1, Operation, Keys, WorkLeft, FailureText)
        If Pattern Then Return Pattern
        Return FloatingAnglePair(Child.OriginalRight, Child, 0, Operation, Keys, WorkLeft, FailureText)
    End If
    If Operation.OperatorText <> "multiply" Then Return 0
    ' Only the coefficients disappear into a constant factor. The other input
    ' may have effects because it still evaluates exactly once in the advice.
    If FloatingAccuracyBinary(Operation.OriginalLeft, "divide", Keys, Child, WorkLeft, FailureText) AndAlso _
       SemanticExpressionSameType(Operation.Result, Child.Result) Then
        Pattern = FloatingAnglePair(Child.OriginalLeft, Operation, 1, Child, Keys, WorkLeft, FailureText)
        If Pattern Then Return Pattern
    End If
    If FloatingAccuracyBinary(Operation.OriginalRight, "divide", Keys, Child, WorkLeft, FailureText) AndAlso _
       SemanticExpressionSameType(Operation.Result, Child.Result) Then _
        Return FloatingAnglePair(Child.OriginalLeft, Operation, 0, Child, Keys, WorkLeft, FailureText)
    Return 0
End Function

#EndIf
' end of fb_linter_floating_angle_inputs.bi
