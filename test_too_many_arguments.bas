'
' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_too_many_arguments.bas
'
' Purpose:
'
'     Verify compiler-counted procedure parameter thresholds.
'
' Responsibilities:
'
'     - flag routines above the configured argument limit
'     - count optional and descriptor-array parameters
'     - exclude the compiler-generated instance parameter from methods
'     - include compiler-confirmed prototype-only interfaces
'     - keep nested function-pointer parameters separate from their owner
'
' This file intentionally does NOT contain:
'
'     - calls to the fixture routines
'     - compiler-less positive expectations
'
#lang "fb"

Type ArgumentOwner
    ownerValue As Integer
    Declare Sub SevenMethod(ByVal firstValue As Integer, _
        ByVal secondValue As Integer, ByVal thirdValue As Integer, _
        ByVal fourthValue As Integer, ByVal fifthValue As Integer, _
        ByVal sixthValue As Integer, ByVal seventhValue As Integer)
    Declare Sub EightMethod(ByVal firstValue As Integer, _
        ByVal secondValue As Integer, ByVal thirdValue As Integer, _
        ByVal fourthValue As Integer, ByVal fifthValue As Integer, _
        ByVal sixthValue As Integer, ByVal seventhValue As Integer, _
        ByVal eighthValue As Integer)
    Declare Sub NinePrototype(ByVal firstValue As Integer, _
        ByVal secondValue As Integer, ByVal thirdValue As Integer, _
        ByVal fourthValue As Integer, ByVal fifthValue As Integer, _
        ByVal sixthValue As Integer, ByVal seventhValue As Integer, _
        ByVal eighthValue As Integer, ByVal ninthValue As Integer) ' EXPECT: FBL-API-004
End Type

Function SevenParameters(ByVal firstValue As Integer, _
    ByVal secondValue As Integer, ByVal thirdValue As Integer, _
    ByVal fourthValue As Integer, ByVal fifthValue As Integer, _
    ByVal sixthValue As Integer, ByVal seventhValue As Integer) As Integer
    Return firstValue + secondValue + thirdValue + fourthValue + _
        fifthValue + sixthValue + seventhValue
End Function

Function EightParameters(ByVal firstValue As Integer, _
    ByVal secondValue As Integer, ByVal thirdValue As Integer, _
    ByVal fourthValue As Integer, ByVal fifthValue As Integer, _
    ByVal sixthValue As Integer, ByVal seventhValue As Integer, _
    ByVal eighthValue As Integer) As Integer ' EXPECT: FBL-API-004
    Return firstValue + secondValue + thirdValue + fourthValue + _
        fifthValue + sixthValue + seventhValue + eighthValue
End Function

Function NineParameters(ByVal firstValue As Integer, _
    ByVal secondValue As Integer, ByVal thirdValue As Integer, _
    ByVal fourthValue As Integer, ByVal fifthValue As Integer, _
    ByVal sixthValue As Integer, ByVal seventhValue As Integer, _
    ByVal eighthValue As Integer, ByVal ninthValue As Integer) As Integer ' EXPECT: FBL-API-004
    Return firstValue + secondValue + thirdValue + fourthValue + _
        fifthValue + sixthValue + seventhValue + eighthValue + ninthValue
End Function

Function ThreeParametersWithNestedCallback( _
    ByVal firstValue As Integer, ByVal secondValue As Integer, _
    ByVal thirdValue As Integer, _
    ByVal callback As Function( _
        ByVal callbackFirst As Integer, _
        ByVal callbackSecond As Integer, _
        ByVal callbackThird As Integer, _
        ByVal callbackFourth As Integer, _
        ByVal callbackFifth As Integer, _
        ByVal callbackSixth As Integer, _
        ByVal callbackSeventh As Integer, _
        ByVal callbackEighth As Integer) As Integer) As Integer
    Return firstValue + secondValue + thirdValue
End Function

Sub EightMixedParameters(ByVal firstValue As Integer, _
    ByVal secondValue As Integer, ByVal thirdValue As Integer, _
    ByVal fourthValue As Integer, ByVal fifthValue As Integer, _
    ByVal sixthValue As Integer, _
    ByVal seventhValue As Integer = 7, finalValues() As Integer) ' EXPECT: FBL-API-004
    If UBound(finalValues) >= LBound(finalValues) Then
        Print firstValue + secondValue + thirdValue + fourthValue + _
            fifthValue + sixthValue + seventhValue + finalValues(LBound(finalValues))
    End If
End Sub

Sub ArgumentOwner.SevenMethod(ByVal firstValue As Integer, _
    ByVal secondValue As Integer, ByVal thirdValue As Integer, _
    ByVal fourthValue As Integer, ByVal fifthValue As Integer, _
    ByVal sixthValue As Integer, ByVal seventhValue As Integer)
    Print firstValue + secondValue + thirdValue + fourthValue + _
        fifthValue + sixthValue + seventhValue
End Sub

Sub ArgumentOwner.EightMethod(ByVal firstValue As Integer, _
    ByVal secondValue As Integer, ByVal thirdValue As Integer, _
    ByVal fourthValue As Integer, ByVal fifthValue As Integer, _
    ByVal sixthValue As Integer, ByVal seventhValue As Integer, _
    ByVal eighthValue As Integer) ' EXPECT: FBL-API-004
    Print firstValue + secondValue + thirdValue + fourthValue + _
        fifthValue + sixthValue + seventhValue + eighthValue
End Sub

' end of test_too_many_arguments.bas
