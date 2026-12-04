' Project: fb-linter assertion side-effect qualification
' File: assertion_included.bi
' Purpose: Provide assertion expressions owned by an entered include file.
' Responsibilities: Included procedures and physical builtin invocation sites.
' This file intentionally does NOT own an executable entry point.
#pragma once

Dim Shared As Long IncludedEffectCount

Function IncludedTouch(ByVal value As Long) As Long
    IncludedEffectCount += 1
    Return value + 1
End Function

Sub CheckIncludedEffects()
    Assert(IncludedTouch(1) > 0) ' EFFECT: Assert
    AssertWarn( _ ' EFFECT: AssertWarn
        IncludedTouch(1) > 0)
End Sub

' end of assertion_included.bi
