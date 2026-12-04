' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_redundant_else_after_exit_gosub.bas
'
' Purpose:
'
'     Ensure RETURN is not treated as a routine exit when OPTION GOSUB
'     changes its FreeBASIC meaning.
'
' Responsibilities:
'
'     - keep the gosub-return case quiet
'     - verify explicit EXIT SUB remains recognized
'
' This file intentionally does NOT contain:
'
'     - an active GOSUB call
'     - source-only procedure-bound assumptions

#lang "fblite"
Option Gosub

Sub GosubReturnCase(ByVal Condition As Integer)
    If Condition Then
        Return
    Else
        Print "gosub return is not a routine exit"
    End If
End Sub

Sub TerminalGosubReturn()
    Return
End Sub

Sub ExplicitExitCase(ByVal Condition As Integer)
    If Condition Then
        Exit Sub ' EXPECT: FBL-CF-011
    Else ' EXPECT: FBL-CF-010
        Print "fallback"
    End If
End Sub

Option Nogosub

Function ReturnAfterNogosub(ByVal Condition As Integer) As Integer
    If Condition Then
        Return 1
    Else ' EXPECT: FBL-CF-010
        Return 2
    End If
End Function

Sub TerminalReturnAfterNogosub()
    Return ' EXPECT: FBL-CF-011
End Sub

End

' end of test_redundant_else_after_exit_gosub.bas
