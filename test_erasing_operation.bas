/'
    Project: FBLint regression tests
    --------------------------------

    File: test_erasing_operation.bas

    Purpose:

        Verify that compiler-valued zero erases a selected integer result.
        Operand side effects must remain when reviewing an expression.

    Responsibilities:

        - cover multiplication and bitwise And with zero
        - keep floating-point, overloaded and trapping cases quiet

    This file intentionally does NOT contain:

        - a recommendation to rewrite the surrounding expression
'/

#lang "fb"

Type ErasingValue
    Value As Long
End Type

Operator * (ByRef leftValue As ErasingValue, _
    ByVal rightValue As Long) As Long
    Return leftValue.Value * rightValue
End Operator

Operator And (ByRef leftValue As ErasingValue, _
    ByVal rightValue As Long) As Long
    Return leftValue.Value And rightValue
End Operator

Dim Shared As Long nextValueCalls

Function NextValue() As Long
    nextValueCalls += 1
    Return nextValueCalls
End Function

Const zeroValue As Long = 0

Sub CheckErasingOperations(ByVal value As Long, _
    ByVal anotherValue As Long, ByVal floatingValue As Double, _
    ByRef customValue As ErasingValue)

    Dim As Long result
    Dim As Double floatingResult

    result = value * 0 ' EXPECT: FBL-NUM-031
    result = 0 * value ' EXPECT: FBL-NUM-031
    result = value And 0 ' EXPECT: FBL-NUM-031
    result = 0 And value ' EXPECT: FBL-NUM-031
    result = value * &H0 ' EXPECT: FBL-NUM-031
    result = value And &O0 ' EXPECT: FBL-NUM-031
    result = 1 + (value * 0) ' EXPECT: FBL-NUM-031

    result = value * anotherValue
    result = value * 1
    result = value And 1
    result = value * (0 + 0) ' EXPECT: FBL-NUM-031
    result = value * zeroValue ' EXPECT: FBL-NUM-031
    result = NextValue() * 0 ' EXPECT: FBL-NUM-031
    result = customValue * 0
    result = customValue And 0
    result = 0 \ value
    floatingResult = floatingValue * 0
    Print result, floatingResult
End Sub

/' end of test_erasing_operation.bas '/
