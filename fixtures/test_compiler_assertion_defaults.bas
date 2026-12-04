' Project: fb-linter compiler assertion regression tests
' File: test_compiler_assertion_defaults.bas
' Purpose: Keep default-argument source origins distinct from runtime parents.
' Responsibilities: Check assertion subtree removal and ordinary-call retention.
' This file intentionally does NOT define replacement assertion macros.
#lang "fb"

Enum TokenCheck
    CHECK_EVERYTHING = 1
End Enum

Function CurrentToken(ByVal flags As TokenCheck = CHECK_EVERYTHING) As Integer
    Return flags + 41
End Function

' The ordinary call must survive both replay frames. Assertion calls acquire
' their own default-argument clones with the same declaration source origin.
Dim As Integer current_value = CurrentToken()
Assert(current_value = 42)
Assert(CurrentToken() = 42)
AssertWarn(CurrentToken() = 42)

' end of test_compiler_assertion_defaults.bas
