' Project: FBLint regression fixtures
' ----------------------------------
'
' File: test_unused_parameter_safe.bas
'
' Purpose:
'
'     Exercise cases where the opt-in unused-parameter check should stay
'     quiet because the parameter is used, written, intentional, or part of
'     a signature that the conservative rule does not inspect.
'
' Responsibilities:
'
'     - cover reads, writes, underscore names, and visible procedure APIs
'     - cover callback, macro, and signature boundaries
'
' This file intentionally does NOT contain:
'
'     - private module-level routines with genuinely unused parameters
'     - compiler-specific lint setup

#lang "fb"

Private Sub ReadParameter(ByVal readValue As Integer)
    Print readValue
End Sub

Private Sub WriteByRefParameter(ByRef outputValue As Integer)
    outputValue = 1
End Sub

Private Sub KeepUnderscoreParameter(ByVal _unusedContext As Any Ptr)
End Sub

Public Sub KeepPublicSignature(ByVal publicContext As Integer)
End Sub

Sub KeepDefaultVisibilitySignature(ByVal callbackContext As Integer)
End Sub

Private Sub KeepCdeclCallback cdecl(ByVal callbackContext As Integer)
End Sub

#macro ReadMacroParameter()
    Print macroOnlyValue
#endmacro

Private Sub KeepMacroRead(ByVal macroOnlyValue As Integer)
    ReadMacroParameter()
End Sub

' end of test_unused_parameter_safe.bas
