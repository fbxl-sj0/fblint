' Project: fb-linter assertion regression tests
' File: test_compiler_assertion_lookalikes.bas
' Purpose: Keep user-defined assertion names separate from compiler macros.
' Responsibilities: Redefined macros, ordinary calls and unused definitions.
' This file intentionally does NOT exercise the builtin assertion body.
#lang "fb"

#undef Assert
#undef AssertWarn
#define Assert(value) Print value
#define AssertWarn(value)
Assert(0)
AssertWarn(0)
#macro UnusedCheck(value)
    Assert(value)
#endmacro
#undef Assert

Sub Assert(ByVal Value As Integer)
    Print Value
End Sub
Assert(0)

' end of test_compiler_assertion_lookalikes.bas
