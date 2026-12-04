' Project: fb-linter assertion mutable-input qualification
' File: assertion_mutable_qb.bas
' Purpose: Separate declared mutable references from readonly legacy inputs.
' Responsibilities: Actual qb builtin macros and native formal qualifiers.
' This file intentionally does NOT execute assertion conditions.
#lang "qb"

Function MutableInput(ByRef value As Long) As Long
    value = value + 1
    MutableInput = value
End Function

Function ReadValue(ByVal value As Long) As Long
    ReadValue = value
End Function

Function ReadReference(ByRef value As Const Long) As Long
    ReadReference = value
End Function

Sub CheckMutableInputs(ByVal input_value As Long)
    Dim value As Long
    value = input_value
    __ASSERT(MutableInput(value) > 0) ' MUTABLE: __ASSERT
    __ASSERTWARN(MutableInput(value) > 0) ' MUTABLE: __ASSERTWARN
    __ASSERT(ReadValue(value) > 0)
    __ASSERT(ReadReference(value) > 0)
End Sub

' end of assertion_mutable_qb.bas
