' Project: fb-linter assertion side-effect qualification
' File: assertion_legacy.bas
' Purpose: Verify the scalar assertion contract in the fblite dialect.
' Responsibilities: Selected calls and quiet scalar comparisons.
' This file intentionally does NOT execute assertions or use modern objects.
#lang "fblite"

Dim Shared EffectCount As Long

Function Touch(ByVal value As Long) As Long
    EffectCount += 1
    Touch = value + 1
End Function

Sub CheckEffects(ByVal runtime_value As Long)
    Assert(Touch(1) > 0) ' EFFECT: Assert
    AssertWarn(Touch(1) > 0) ' EFFECT: AssertWarn
    Assert(runtime_value = 1)
    Assert(Abs(runtime_value) >= 0)
End Sub

' end of assertion_legacy.bas
