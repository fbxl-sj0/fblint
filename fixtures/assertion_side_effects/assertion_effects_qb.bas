' Project: fb-linter assertion side-effect qualification
' File: assertion_effects_qb.bas
' Purpose: Preserve QB builtin identities beside ordinary Assert procedures.
' Responsibilities: Native QB macro selection and source-call lookalikes.
' This file intentionally does NOT execute assertion conditions.
#lang "qb"

Dim Shared EffectCount As Long

Function Touch(ByVal value As Integer) As Integer
    EffectCount += 1
    Touch = value + 1
End Function

Function Assert(ByVal value As Integer) As Integer
    Assert = Touch(value)
End Function

Sub CheckEffects(ByVal runtime_value As Integer)
    __ASSERT(Touch(1) > 0) ' EFFECT: __ASSERT
    __ASSERTWARN(Touch(1) > 0) ' EFFECT: __ASSERTWARN
    __ASSERT( _ ' EFFECT: __ASSERT
        Touch(1) > 0)
    Assert(Touch(1))
    __ASSERT(runtime_value = 1)
    __ASSERT(Abs(runtime_value) >= 0)
    __ASSERT(__SIZEOF(Touch(1)) > 0)
End Sub

' end of assertion_effects_qb.bas
