' Project: fb-linter regression tests
' File: test_array_loop_range_semantics.bas
' Purpose: Verify stable accepted FOR ranges at typed array accesses.
' Responsibilities: Actual step endpoints, offsets, nesting and mutation controls.
' This file intentionally does NOT execute out-of-bounds accesses.
#lang "fb"

#define READ_SLOT(arrayValue, slotValue) arrayValue(slotValue)
#define CHANGE_SLOT(slotValue) slotValue = 1
Sub ChangeSlot(ByRef slotValue As Integer)
    slotValue = 1
End Sub

Sub LoopRanges()
    Dim entries(0 To 3) As Integer
    Dim shifted(-3 To 0) As Integer
    For i As Integer = 0 To 4
        Print entries(i) ' EXPECT: FBL-ARR-013
    Next i
    For i As Integer = LBound(entries) To UBound(entries)
        Print entries(i + 1) ' EXPECT: FBL-ARR-013
    Next i
    For i As Integer = 3 To 0 Step -1
        Print entries(i - 1) ' EXPECT: FBL-ARR-013
    Next i
    For i As Integer = -3 To 1
        Print shifted(i) ' EXPECT: FBL-ARR-013
    Next i
    For i As Integer = 0 To 4
        Print READ_SLOT(entries, i) ' EXPECT: FBL-ARR-013
    Next i
    For i As Integer = 0 To 4
        entries(i) = 0 ' EXPECT: FBL-ARR-013
    Next i
    For i As Integer = 0 To 4
        For j As Integer = 0 To 1
            Print entries(i) ' EXPECT: FBL-ARR-013
        Next j
    Next i
    For i As Integer = 0 To 4 Step 3
        Print entries(i)
    Next i
    For i As Integer = 4 To 0
        Print entries(i)
    Next i
    For i As Integer = 0 To 4
        If i < 4 Then Print entries(i)
    Next i
    For i As Integer = 0 To 4
        CHANGE_SLOT(i)
        Print entries(i)
    Next i
    For i As Integer = 0 To 4
        ChangeSlot(i)
        Print entries(i)
    Next i
    For i As Integer = 0 To 4
        Dim escaped As Integer Ptr = @i
        *escaped = 1
        Print entries(i)
    Next i
    For i As UByte = 0 To 255
        Print entries(i)
    Next i
    For i As Double = 0 To 4
        Print entries(i)
    Next i
    For i As Integer = 0 To 4
        Print SizeOf(entries(i))
    Next i
End Sub

' end of test_array_loop_range_semantics.bas
