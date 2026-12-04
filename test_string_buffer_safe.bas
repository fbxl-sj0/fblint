'
' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_string_buffer_safe.bas
'
' Purpose:
'
'     Keep capacity-based ZSTRING allocation and bounded LINE INPUT forms
'     out of the string-safety false-positive path.
'
' This file intentionally does NOT contain:
'
'     - interactive application behavior
'     - an undersized ZSTRING allocation
'

#Lang "fb"

Sub ExerciseBoundedStringInput()
    Const MaximumLength = 11
    Dim As ZString Ptr TextBuffer = CAllocate(MaximumLength, SizeOf(ZString))

    If TextBuffer <> 0 Then
        Line Input "Enter a line"; *TextBuffer, MaximumLength
        Deallocate(TextBuffer)
        TextBuffer = 0
    End If
End Sub

' end of test_string_buffer_safe.bas
