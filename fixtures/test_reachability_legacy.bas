' Project: fb-linter regression tests
' File: test_reachability_legacy.bas
' Purpose: Keep legacy routine, GOSUB and error-handler transfers distinct.
' Responsibilities: Accepted QB scopes and unresolved runtime-managed control.
' This file intentionally does NOT use modern RETURN semantics in QB routines.
#Lang "qb"

Sub KnownExit()
    Do ' EXPECT-ONCE
        Exit Sub
        Print "dead routine exit" ' EXPECT-DEAD
    Loop
End Sub

Sub ErrorHandler()
    On Error Goto HandlerEntry
    Exit Sub
    Print "unknown error-managed region"
HandlerEntry:
    Resume Next
End Sub

Sub LegacyGosub()
    Do
        Gosub SharedEntry
        Exit Do
    Loop
    Exit Sub
SharedEntry:
    Return
End Sub

Print "legacy reachability fixture executed"
' end of test_reachability_legacy.bas
