' Project: fb-linter single iteration policy
' File: test_single_loop.bas
' Purpose: Exercise native scalar FOR bounds and counter-effect boundaries.
' Responsibilities: One-pass controls, nontrivial bodies and unsafe lookalikes.
' This file intentionally does NOT remove loops or hide final counter values.
#lang "fb"

Sub consume_value(ByVal value As Long)
    Print value
End Sub

Sub mutate_value(ByRef value As Long)
    value = value - 1
End Sub

' SINGLE: For
For local_index As Long = 5 To 5
    Print local_index
Next

' SINGLE: For
For local_index As Long = 5 To 7 Step 3
    consume_value(local_index)
Next

' SINGLE: For
For local_index As Long = 5 To 3 Step -3
    Print local_index
Next

For local_index As Long = 1 To 2
    Print local_index
Next

For local_index As Long = 5 To 5
    local_index = local_index - 1
Next

For local_index As Long = 5 To 5
    mutate_value(local_index)
Next

For local_index As Long = 5 To 5
    Dim alias_index As Long Ptr = @local_index
    *alias_index = 0
Next

For local_index As Long = 5 To 5
    Continue For
Next

For local_index As Long = 5 To 5
    Exit For
Next

For local_index As Long = 5 To 5
Next

' end of test_single_loop.bas
