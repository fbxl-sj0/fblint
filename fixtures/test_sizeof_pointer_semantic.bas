'
' Project: fb-linter semantic regression fixtures
' ----------------------------------------------
'
' File: test_sizeof_pointer_semantic.bas
'
' Purpose:
'
'     Verify that FBL428 identifies SizeOf(pointer-variable) only when
'     compiler symbol and source-binding facts prove the argument is a
'     pointer variable.
'
' Responsibilities:
'
'     - cover a pointer with an ordinary name and a pointer parameter
'     - keep pointer dereferences, pointer type expressions, and a scalar
'       named ptr quiet
'
' This file intentionally does NOT contain:
'
'     - pointer arithmetic or allocation-size analysis
'

#Lang "fb"

Sub CheckLocalPointer()
    Dim As Integer PTRCount = 1
    Dim As Integer Ptr BufferValue

    Print SizeOf(PTRCount)
    Print SizeOf(BufferValue) ' EXPECT: FBL428
    Print SizeOf(*BufferValue)
    Print SizeOf(Integer Ptr)
    Print "SizeOf(BufferValue)"
End Sub

Sub CheckPointerParameter(ByVal SourceAddress As Any Ptr)
    Print SizeOf(SourceAddress) ' EXPECT: FBL428
End Sub

' end of test_sizeof_pointer_semantic.bas
