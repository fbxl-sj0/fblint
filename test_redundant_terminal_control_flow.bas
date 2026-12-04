' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_redundant_terminal_control_flow.bas
'
' Purpose:
'
'     Check direct Return, Exit, and Continue statements immediately before
'     their procedure or loop terminators.
'
' Responsibilities:
'
'     - mark exact compiler-confirmed terminal control-flow statements
'     - keep value returns and nonterminal control flow quiet
'
' This file intentionally does NOT contain:
'
'     - automatic-fix expectations
'     - general control-flow or reachability analysis

#lang "fb"

Sub TerminalExitSub()
    Exit Sub ' EXPECT: FBL-CF-011
End Sub

Sub TerminalReturnSub()
    Return ' EXPECT: FBL-CF-011
End Sub

Function TerminalExitFunction() As Integer
    TerminalExitFunction = 1
    Exit Function ' EXPECT: FBL-CF-011
End Function

Function TerminalStringValueReturn() As String
    Return ""
End Function

Function TerminalNumericValueReturn() As Integer
    Return 1
End Function

Sub TerminalLoopContinues()
    Dim As Integer Index

    For Index = 1 To 3
        Continue For ' EXPECT: FBL-CF-011
    Next Index

    Do
        Continue Do ' EXPECT: FBL-CF-011
    Loop
End Sub

Sub NonterminalControlFlow()
    Dim As Integer Index

    For Index = 1 To 3
        Continue For
        Print Index
    Next Index

    For Index = 1 To 3
        Exit For
    Next Index

    Do
        Exit Do
    Loop

    Return
    Print "unreachable"
End Sub

Sub NonAdjacentReturn()
    Return ' EXPECT: FBL-CF-011
    ' A physical line separates the return from the procedure terminator.
End Sub

End

' end of test_redundant_terminal_control_flow.bas
