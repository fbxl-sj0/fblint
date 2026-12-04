' Project: FBLint regression tests
' --------------------------------
'
' File: test_modulo_one.bas
'
' Purpose:
'
'     Verify compiler-backed diagnostics for integer Modulo by one.
'
' Responsibilities:
'
'     - detect direct positive-one and negative-one divisors
'     - accept compiler-valued named/computed integer unit divisors
'     - reject floating, overloaded, and unknown operands
'
' This file intentionally does NOT contain:
'
'     - autofix expectations
'     - compiler-less recognition of operator-shaped text

#lang "fb"

Const namedOne As LongInt = 1

Type ModuloValue
    Value As Long
End Type

Operator Mod (ByRef Lhs As ModuloValue, ByVal Rhs As Long) As Long
    Return Lhs.Value Mod Rhs
End Operator

Function ReadInteger() As LongInt
    Print "ReadInteger called"
    Return 7
End Function

Sub CheckModuloOne(ByVal integerValue As LongInt, _
    ByVal narrowValue As Long, ByVal unsignedValue As ULongInt, _
    ByVal floatValue As Double, ByVal divisor As Long, _
    ByRef customValue As ModuloValue)

    Dim As LongInt result

    result = integerValue Mod 1 ' EXPECT: FBL-NUM-033
    result = (integerValue) Mod (1) ' EXPECT: FBL-NUM-033
    result = integerValue Mod +1 ' EXPECT: FBL-NUM-033
    result = integerValue Mod &H1 ' EXPECT: FBL-NUM-033
    result = integerValue Mod 1ULL ' EXPECT: FBL-NUM-033
    result = ReadInteger() Mod 1 ' EXPECT: FBL-NUM-033
    result = (integerValue + 1) Mod 1 ' EXPECT: FBL-NUM-033
    result = 5 Mod 1 ' EXPECT: FBL-NUM-033
    result = integerValue /' hidden Mod -1 '/ Mod 1 ' EXPECT: FBL-NUM-033
    result = integerValue Mod -1 ' EXPECT: FBL-NUM-033
    result = (integerValue) Mod (-1) ' EXPECT: FBL-NUM-033
    result = narrowValue Mod -1 ' EXPECT: FBL-NUM-033
    If 5 Mod 1 = 0 Then result = 0 ' EXPECT: FBL-NUM-033

    result = integerValue Mod 2
    result = integerValue Mod divisor
    result = integerValue Mod namedOne ' EXPECT: FBL-NUM-033
    result = integerValue Mod (1 + 0) ' EXPECT: FBL-NUM-033
    result = integerValue Mod ReadInteger()
    result = integerValue Mod 1.0
    result = floatValue Mod 1
    result = unsignedValue Mod 2
    result = 1 Mod integerValue
    result = customValue Mod 1

    If integerValue Mod divisor = 0 Then result = 0
    If 0 = integerValue Mod 2 Then result = 0
    If integerValue Mod 3 > 0 Then result = 0
    Print "Mod 1"

    Print result
End Sub

' end of test_modulo_one.bas
