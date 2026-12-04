'
' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_misplaced_string_length_allocation_safe.bas
'
' Purpose:
'
'     Keep intentional and unrelated string-length uses out of FBL-STR-014.
'
' Responsibilities:
'
'     - cover lengths measured from the original string pointer
'     - preserve explicit parentheses as an intent boundary
'     - distinguish allocation size arguments from pointer arguments
'
' Ownership:
'
'     SourceText and each checked temporary buffer are released before the
'     test routine returns.
'
' This file intentionally does NOT contain:
'
'     - a pointer increment with ambiguous buffer intent
'     - application logic using the allocated memory
'

#Lang "fb"
#Include Once "crt/string.bi"

Declare Function GetLengthAfterFirstCharacter( _
    ByVal SourceText As ZString Ptr) As Integer

Sub ExerciseSafeStringLengthAllocation()
    Dim As ZString Ptr SourceText
    Dim As Any Ptr LengthBuffer
    Dim As Any Ptr CountBuffer
    Dim As Any Ptr ReallocationBuffer
    Dim As Any Ptr ParenthesizedBuffer
    Dim As Any Ptr ResizedBuffer

    SourceText = CAllocate(5, SizeOf(ZString))
    If SourceText = 0 Then Exit Sub
    *SourceText = "text"

    LengthBuffer = Allocate(StrLen(SourceText) + 1)
    If LengthBuffer = 0 Then
        Deallocate(SourceText)
        Exit Sub
    End If
    Deallocate(LengthBuffer)
    LengthBuffer = 0

    ' Earlier SourceText cleanup only occurs on a branch that immediately exits. FB-LINTER: DISABLE-NEXT-LINE FBL316
    CountBuffer = CAllocate(StrLen(SourceText) + 1, SizeOf(ZString))
    If CountBuffer = 0 Then
        Deallocate(SourceText)
        Exit Sub
    End If
    Deallocate(CountBuffer)
    CountBuffer = 0

    ReallocationBuffer = Allocate(1)
    If ReallocationBuffer = 0 Then
        Deallocate(SourceText)
        Exit Sub
    End If
    ResizedBuffer = ReAllocate(ReallocationBuffer, StrLen(SourceText) + 1)
    If ResizedBuffer <> 0 Then ReallocationBuffer = ResizedBuffer
    Deallocate(ReallocationBuffer)
    ReallocationBuffer = 0

    ParenthesizedBuffer = Allocate(StrLen((SourceText + 1)) + 1)
    If ParenthesizedBuffer = 0 Then
        Deallocate(SourceText)
        Exit Sub
    End If
    Deallocate(ParenthesizedBuffer)
    ParenthesizedBuffer = 0

    GetLengthAfterFirstCharacter(SourceText)
    Deallocate(SourceText)
    SourceText = 0
End Sub

Function GetLengthAfterFirstCharacter( _
    ByVal SourceText As ZString Ptr) As Integer

    Return StrLen(SourceText + 1)
End Function

' end of test_misplaced_string_length_allocation_safe.bas
