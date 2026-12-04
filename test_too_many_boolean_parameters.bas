' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_too_many_boolean_parameters.bas
'
' Purpose:
'
'     Verify compiler-backed scalar Boolean parameter limits.
'
' Responsibilities:
'
'     - flag procedures above the default Boolean-parameter limit
'     - exclude Boolean pointers and array descriptors
'     - count aliases and ByRef Boolean scalars by resolved type
'     - keep nested callback-type parameters with their own signature
'     - ignore prototype-only declarations without a procedure body
'
' This file intentionally does NOT contain:
'
'     - calls to the fixture procedures
'     - compiler-less positive expectations

#lang "fb"

Type EnabledFlag As Boolean

Declare Function FourBooleanPrototype( _
    ByVal firstFlag As Boolean, _
    ByVal secondFlag As Boolean, _
    ByVal thirdFlag As Boolean, _
    ByVal fourthFlag As Boolean) As Integer

Function FourBooleanParameters( _
    ByVal firstFlag As Boolean, _
    ByVal secondFlag As Boolean, _
    ByVal thirdFlag As Boolean, _
    ByRef fourthFlag As Boolean) As Integer ' EXPECT: FBL-API-005
    Return CInt(firstFlag) + CInt(secondFlag) + _
        CInt(thirdFlag) + CInt(fourthFlag)
End Function

Function FourBooleanAliases( _
    ByVal firstFlag As EnabledFlag, _
    ByVal secondFlag As EnabledFlag, _
    ByVal thirdFlag As EnabledFlag, _
    ByVal fourthFlag As EnabledFlag) As Integer ' EXPECT: FBL-API-005
    Return CInt(firstFlag) + CInt(secondFlag) + _
        CInt(thirdFlag) + CInt(fourthFlag)
End Function

Function ThreeFlagsAndBooleanCallback( _
    ByVal firstFlag As Boolean, _
    ByVal callback As Function( _
        ByVal callbackFirst As Boolean, _
        ByVal callbackSecond As Boolean, _
        ByVal callbackThird As Boolean, _
        ByVal callbackFourth As Boolean) As Boolean, _
    ByVal secondFlag As Boolean, _
    ByVal thirdFlag As Boolean) As Boolean
    Return firstFlag Or secondFlag Or thirdFlag
End Function

Sub ThreeFlagsAndNonScalarOptions( _
    ByVal firstFlag As Boolean, _
    ByVal secondFlag As Boolean, _
    ByVal thirdFlag As Boolean, _
    ByVal flagPointer As Boolean Ptr, _
    flags() As Boolean)
    If flagPointer <> 0 AndAlso UBound(flags) >= LBound(flags) Then
        Print firstFlag, secondFlag, thirdFlag
    End If
End Sub

Type BooleanOptionOwner
    fixtureValue As Integer
    Declare Function FourBooleanMethod( _
        ByVal firstFlag As Boolean, _
        ByVal secondFlag As Boolean, _
        ByVal thirdFlag As Boolean, _
        ByVal fourthFlag As Boolean) As Integer
End Type

Function BooleanOptionOwner.FourBooleanMethod( _
    ByVal firstFlag As Boolean, _
    ByVal secondFlag As Boolean, _
    ByVal thirdFlag As Boolean, _
    ByVal fourthFlag As Boolean) As Integer ' EXPECT: FBL-API-005
    Return CInt(firstFlag) + CInt(secondFlag) + _
        CInt(thirdFlag) + CInt(fourthFlag)
End Function

' end of test_too_many_boolean_parameters.bas
