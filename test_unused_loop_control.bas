'
' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_unused_loop_control.bas
'
' Purpose:
'
'     Check that FOR control variables count as used only when source code
'     reads their values, not merely because the loop updates them.
'
' Responsibilities:
'
'     - detect unused simple and nested FOR control variables
'     - accept reads in the loop body or after the loop
'
' This file intentionally does NOT contain:
'
'     - runtime operations or unrelated expected diagnostics
'
#lang "fb"

Sub UnusedForControl()
    For index As Integer = 0 To 2 ' EXPECT: FBL311
        Print "tick"
    Next index
End Sub

Sub UsedForControl()
    For index As Integer = 0 To 2
        Print index
    Next index
End Sub

Sub ForControlReadAfterLoop()
    For lastIndex As Integer = 0 To 2
        Print "tick"
    Next lastIndex
    Print lastIndex
End Sub

Sub NestedForControls()
    For outerIndex As Integer = 0 To 1
        For innerIndex As Integer = 0 To 1 ' EXPECT: FBL311
            Print outerIndex
        Next innerIndex
    Next outerIndex
End Sub

' end of test_unused_loop_control.bas
