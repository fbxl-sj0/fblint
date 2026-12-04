/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_operator_precedence.bas

    Purpose:

        Verify compiler-backed detection of mixed native operator families.

    Responsibilities:

        - report mixed arithmetic, shift, and bitwise expressions
        - ignore explicit grouping and expressions with no mixed families
        - retain written grouping for overloaded operator expressions

    This file intentionally does NOT contain:

        - automatic source rewriting
        - multiline operator expressions
'/

#lang "fb"

Type OverloadedInteger
    value As Integer
End Type

Operator +(ByRef lhs As OverloadedInteger, ByVal rhs As Integer) As Integer
    Return lhs.value + rhs
End Operator

Function MixedArithmeticBeforeShift(ByVal value As Integer, _
    ByVal shiftCount As Integer) As Integer
    Return value + shiftCount Shl 1 ' EXPECT: FBL-STYLE-006
End Function

Function MixedShiftBeforeArithmetic(ByVal value As Integer, _
    ByVal shiftCount As Integer) As Integer
    Return value Shl shiftCount + 1 ' EXPECT: FBL-STYLE-006
End Function

Function MixedShiftAndMask(ByVal value As Integer, _
    ByVal shiftCount As Integer, ByVal mask As Integer) As Integer
    Return value Shl shiftCount And mask ' EXPECT: FBL-STYLE-006
End Function

Function MixedBitwiseAndArithmetic(ByVal value As Integer, _
    ByVal mask As Integer) As Integer
    Return value And mask + 1 ' EXPECT: FBL-STYLE-006
End Function

Function MixedArithmeticAndXor(ByVal value As Integer, _
    ByVal mask As Integer) As Integer
    Return value * 2 Xor mask ' EXPECT: FBL-STYLE-006
End Function

Function GroupedArithmeticBeforeShift(ByVal value As Integer, _
    ByVal shiftCount As Integer) As Integer
    Return (value + 1) Shl shiftCount
End Function

Function GroupedShiftBeforeArithmetic(ByVal value As Integer, _
    ByVal shiftCount As Integer) As Integer
    Return value + (shiftCount Shl 1)
End Function

Function GroupedMaskAndShift(ByVal value As Integer, _
    ByVal shiftCount As Integer, ByVal mask As Integer) As Integer
    Return (value And mask) Shl shiftCount
End Function

Function OneOperatorFamily(ByVal value As Integer, _
    ByVal mask As Integer, ByVal extraBits As Integer) As Integer
    Return value And mask Or extraBits
End Function

Function OneShiftFamily(ByVal value As Integer, _
    ByVal firstShift As Integer, ByVal secondShift As Integer) As Integer
    Return value Shl firstShift Shr secondShift
End Function

Function OverloadedArithmetic(ByRef value As OverloadedInteger) As Integer
    Return value + 1 Shl 1 ' EXPECT: FBL-STYLE-006
End Function

Sub OperatorNamesInText()
    Print "value + count Shl 1"
End Sub

/' end of test_operator_precedence.bas '/
