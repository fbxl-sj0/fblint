'
' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_string_buffer_unsafe.bas
'
' Purpose:
'
'     Preserve diagnostics for a ZSTRING allocation with no terminator
'     space and a dereferenced LINE INPUT target with no maxlength.
'
' This file intentionally does NOT contain:
'
'     - interactive application behavior
'     - a safe bounded input form
'

#Lang "fb"

Sub ExerciseUnsafeStringInput()
    Dim As ZString Ptr TextBuffer = CAllocate(Len("text"), SizeOf(ZString))

    Line Input "Enter a line"; *TextBuffer
    Deallocate(TextBuffer)
    TextBuffer = 0
End Sub

' end of test_string_buffer_unsafe.bas
