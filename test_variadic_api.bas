' Project: fb-linter regression fixtures
' ------------------------------------
'
' File: test_variadic_api.bas
'
' Purpose:
'
'     Verify that FBL-API-007 reports compiler-bound direct calls to
'     CDECL procedures declared with a trailing ellipsis.
'
' Responsibilities:
'
'     - cover Function and Sub call forms
'     - require exact compiler bindings for the variadic callee
'     - check nested calls and calls with no trailing arguments
'
' This file intentionally does NOT contain:
'
'     - linked implementations for imported procedures
'     - runtime behavior assertions

#lang "fb"

Declare Function ExternalVariadic Cdecl (ByVal tag As Integer, ...) As Integer
Declare Sub ExternalVariadicSub Cdecl (ByVal tag As Integer, ...)
Declare Function ExternalFixed Cdecl (ByVal tag As Integer, _
    ByVal value As Integer) As Integer

Sub TestVariadicCalls()
    Dim As Integer result

    result = ExternalVariadic(1, 2, 3) ' EXPECT: FBL-API-007
    ExternalVariadicSub(1, 2, 3) ' EXPECT: FBL-API-007
    result = ExternalVariadic(1) ' EXPECT: FBL-API-007
    result = ExternalVariadic(1, ExternalVariadic(2, 3), 4) ' EXPECT: FBL-API-007 x2
    result = ExternalFixed(1, 2)
    Print result
End Sub

' end of test_variadic_api.bas
