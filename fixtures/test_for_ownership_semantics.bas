' Project: fb-linter regression fixtures
' File: test_for_ownership_semantics.bas
' Purpose: Exercise accepted FOR ownership through scopes and macro expansion.
' Responsibilities: Formal aliases, nested reuse and captured bound writes.
' This file intentionally does NOT execute any loop or model callee side effects.
#lang "fb"

#define WRITE_COUNTER counter += 1
Sub FormalLoops(ByVal counter As Integer, ByRef limit As Integer)
    For counter = 0 To limit
        WRITE_COUNTER
        limit -= 1
        For counter = 0 To 1
            counter = 1
        Next
    Next
    counter = 0
    limit = 0
End Sub

Sub ShadowedLoops()
    Dim As Integer counter, limit = 3
    For counter = 0 To limit
        Scope
            Dim As Integer counter = 1
            Dim As Integer limit = 2
            counter += 1
            limit += 1
        End Scope
        counter = 1
    Next
End Sub

' end of test_for_ownership_semantics.bas
