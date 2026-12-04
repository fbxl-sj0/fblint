'
' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_misplaced_string_length_allocation_unsafe.bas
'
' Purpose:
'
'     Exercise pointer advancement inside string-length calls used to size
'     dynamic memory allocations.
'
' Responsibilities:
'
'     - cover Allocate, CAllocate, and ReAllocate size arguments
'     - retain the direct pointer-plus-one shape recognized by FBL-STR-014
'
' Ownership:
'
'     SourceText is initialized once; every temporary buffer is checked and
'     released, including the original pointer when reallocation fails.
'
' This file intentionally does NOT contain:
'
'     - application logic using the allocated memory
'

#Lang "fb"
#Include Once "crt/string.bi"

Sub ExerciseMisplacedStringLengthAllocation()
    Dim As ZString Ptr SourceText
    Dim As Any Ptr AllocateBuffer
    Dim As Any Ptr CallocateBuffer
    Dim As Any Ptr ReallocationBuffer
    Dim As Any Ptr ResizedBuffer

    SourceText = CAllocate(5, SizeOf(ZString))
    If SourceText = 0 Then Exit Sub
    *SourceText = "text"

    AllocateBuffer = Allocate(StrLen(SourceText + 1) + 1)
    If AllocateBuffer = 0 Then
        Deallocate(SourceText)
        Exit Sub
    End If
    Deallocate(AllocateBuffer)
    AllocateBuffer = 0

    ' Earlier SourceText cleanup only occurs on a branch that immediately exits. FB-LINTER: DISABLE-NEXT-LINE FBL316
    CallocateBuffer = CAllocate(StrLen(SourceText + 1), SizeOf(ZString))
    If CallocateBuffer = 0 Then
        Deallocate(SourceText)
        Exit Sub
    End If
    Deallocate(CallocateBuffer)
    CallocateBuffer = 0

    ReallocationBuffer = Allocate(1)
    If ReallocationBuffer = 0 Then
        Deallocate(SourceText)
        Exit Sub
    End If

    ResizedBuffer = ReAllocate(ReallocationBuffer, StrLen(SourceText + 1) + 1)
    If ResizedBuffer <> 0 Then ReallocationBuffer = ResizedBuffer

    Deallocate(ReallocationBuffer)
    ReallocationBuffer = 0
    Deallocate(SourceText)
End Sub

' end of test_misplaced_string_length_allocation_unsafe.bas
