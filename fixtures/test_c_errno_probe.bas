''
'' Project: fb-linter semantic probes
'' ----------------------------------
''
'' File: test_c_errno_probe.bas
''
'' Purpose:
''
''     Measure compiler facts needed for result-sensitive C errno analysis.
''
'' Responsibilities:
''
''     * exercise the target-selected errno macro and accessor
''     * retain C call results and complementary success/failure branches
''     * expose direct, aliased, conditional and assignment errno accesses
''
'' This file intentionally does NOT contain:
''
''     * expected linter diagnostics
''     * native calls at normal program startup
''     * FreeBASIC runtime Err handling
''
#Lang "fb"
#Include Once "crt/errno.bi"

Extern "C"
    Declare Function ErrnoMkstemp Alias "mkstemp" ( _
        ByVal TemplateText As ZString Ptr) As Long
    Declare Function ErrnoMkdtemp Alias "mkdtemp" ( _
        ByVal TemplateText As ZString Ptr) As ZString Ptr
    Declare Function ErrnoPuts Alias "puts" ( _
        ByVal TextValue As ZString Ptr) As Long
    Declare Sub ErrnoRewind Alias "rewind" (ByVal StreamValue As Any Ptr)
End Extern

Private Sub DescriptorResultPaths()
    Dim As ZString * 16 TemplateText = "fblint-XXXXXX"
    Dim As Long DescriptorValue = ErrnoMkstemp(@TemplateText)
    If DescriptorValue >= 0 Then
        If errno <> 0 Then Print "unexpected errno"
    ElseIf DescriptorValue = -1 Then
        If errno <> 0 Then Print "expected failure errno"
    End If
End Sub

Private Sub PointerResultPaths()
    Dim As ZString * 16 TemplateText = "fblint-XXXXXX"
    Dim As ZString Ptr DirectoryValue = ErrnoMkdtemp(@TemplateText)
    If DirectoryValue <> 0 Then
        If errno <> 0 Then Print "unexpected errno"
    Else
        If errno <> 0 Then Print "expected failure errno"
    End If
End Sub

Private Sub AccessShapes(ByVal StreamValue As Any Ptr)
    Dim As Long Ptr ErrnoPointer = @errno
    ErrnoRewind(StreamValue)
    Dim As Long SavedValue = *ErrnoPointer
    ErrnoRewind(StreamValue)
    ErrnoPuts("overwrites pending errno")
    ErrnoRewind(StreamValue)
    *ErrnoPointer = 0
    ErrnoRewind(StreamValue)
    If *ErrnoPointer <> 0 Then Print SavedValue
End Sub

Private Sub ExerciseProbe()
    DescriptorResultPaths()
    PointerResultPaths()
    AccessShapes(0)
End Sub

If Command(0) = "__fblint_c_errno_probe__" Then ExerciseProbe()

'' end of test_c_errno_probe.bas
