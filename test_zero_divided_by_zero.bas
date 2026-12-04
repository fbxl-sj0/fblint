/'
    Project: FBLint regression tests
    --------------------------------

    File: test_zero_divided_by_zero.bas

    Purpose:

        Verify the opt-in diagnostic for floating division of two
        compiler-valued zeros that constructs NaN.

    Responsibilities:

        - cover signed, suffixed, and radix-prefixed zero literals
        - accept named/computed zeros without inferring runtime values
        - reject infinity and runtime-dependent operands

    This file intentionally does NOT contain:

        - runtime-dependent lint expectations
        - an automatic NaN replacement
'/

#lang "fb"

Const namedZero As Double = 0.0

Function ReadZero() As Double
    Print "ReadZero called"
    Return 0.0
End Function

Sub CheckZeroDivisions(ByVal divisor As Double, _
    ByVal integerDivisor As Long)

    Dim As Double result
    Dim As Single singleResult

    result = 0.0 / 0.0 ' EXPECT: FBL-NUM-032
    result = -0.0 / +0.0 ' EXPECT: FBL-NUM-032
    result = 0 / 0 ' EXPECT: FBL-NUM-032
    result = &H0 / 0.0 ' EXPECT: FBL-NUM-032
    singleResult = 0.0! / 0.0F ' EXPECT: FBL-NUM-032
    result = (0.0) / (-(0.0)) ' EXPECT: FBL-NUM-032
    result = 0e0 / 0e0 ' EXPECT: FBL-NUM-032

    result = 1.0 / 0.0
    result = 0.0 / 1.0
    result = 0.0 / namedZero ' EXPECT: FBL-NUM-032
    result = namedZero / 0.0 ' EXPECT: FBL-NUM-032
    result = 0.0 / divisor
    result = ReadZero() / 0.0
    result = 0.0 / ReadZero()
    result = (0.0 + 0.0) / 0.0 ' EXPECT: FBL-NUM-032
    result = 0.0 / (0.0 + 0.0) ' EXPECT: FBL-NUM-032
    result = 0 \ integerDivisor
    Print result, singleResult
End Sub

/' end of test_zero_divided_by_zero.bas '/
