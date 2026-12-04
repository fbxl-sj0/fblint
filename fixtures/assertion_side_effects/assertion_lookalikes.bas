' Project: fb-linter assertion side-effect qualification
' File: assertion_lookalikes.bas
' Purpose: Keep ordinary procedures and replacement macros outside builtin policy.
' Responsibilities: Compiler identities despite identical Assert spellings.
' This file intentionally does NOT define removable builtin assertions.
#lang "fb"
#undef Assert
#undef AssertWarn

Dim Shared As Long EffectCount

Function Touch(ByVal value As Long) As Long
    EffectCount += 1
    Return value + 1
End Function

Function Assert(ByVal value As Long) As Long
    Return Touch(value)
End Function

#define AssertWarn(value) (value)

Sub CheckLookalikes()
    Print Assert(Touch(1))
    Print AssertWarn(Touch(1))
End Sub

' end of assertion_lookalikes.bas
