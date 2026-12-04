' Project: fb-linter assertion mutable-input qualification
' File: assertion_readonly_builtins.bas
' Purpose: Keep readonly source builtin inputs distinct from runtime ABI storage.
' Responsibilities: Dynamic strings, arrays and ordinary scalar builtin controls.
' This file intentionally does NOT execute assertions or mutate input storage.
#lang "fb"

Sub CheckReadonlyBuiltins(ByRef text_value As Const String, ByVal number As Long)
    Dim values(0 To 1) As Long
    Assert(Len(text_value) > 0)
    Assert(InStr(text_value, "x") >= 0)
    Assert(UBound(values) >= 0)
    Assert(Abs(number) >= 0)
End Sub

' end of assertion_readonly_builtins.bas
