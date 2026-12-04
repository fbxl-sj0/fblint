' Project: fb-linter regression fixtures
' ------------------------------------
'
' File: test_variadic_api_safe.bas
'
' Purpose:
'
'     Keep safe, fixed-arity calls and text that resembles a variadic call
'     outside FBL-API-007.
'
' Responsibilities:
'
'     - call a fixed-arity CDECL procedure
'     - place a variadic call spelling in a comment and string
'
' This file intentionally does NOT contain:
'
'     - a real call to the variadic procedure
'     - runtime test harness logic

#lang "fb"

Declare Function ExternalVariadic Cdecl _
    (ByVal tag As Integer, ...) As Integer
Declare Function ExternalFixed Cdecl _
    (ByVal tag As Integer, ByVal value As Integer) As Integer

Sub TestVariadicCallSafeCases()
    Dim As Integer result = ExternalFixed(1, 2)
    Dim As String callText = "ExternalVariadic(1, 2, 3)"
    ' ExternalVariadic(1, 2, 3)
    Print result, callText
End Sub

' end of test_variadic_api_safe.bas
