' Project: fb-linter assertion mutable-input qualification
' File: assertion_mutable_deprecated.bas
' Purpose: Separate declared mutable references from readonly legacy inputs.
' Responsibilities: Actual deprecated builtin macros and native formal qualifiers.
' This file intentionally does NOT execute assertion conditions.
#lang "deprecated"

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
    Assert(MutableInput(value) > 0) ' MUTABLE: Assert
    AssertWarn(MutableInput(value) > 0) ' MUTABLE: AssertWarn
    Assert(ReadValue(value) > 0)
    Assert(ReadReference(value) > 0)
End Sub

' end of assertion_mutable_deprecated.bas
