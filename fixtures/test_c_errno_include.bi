''
'' Project: fb-linter regression fixtures
'' --------------------------------------
''
'' File: test_c_errno_include.bi
''
'' Purpose:
''
''     Supply included and macro-expanded errno access sites.
''
'' Responsibilities:
''
''     * exercise physical include-file attribution
''     * exercise macro invocation attribution
''     * keep the expected diagnostic at a stable source token
''
'' This file intentionally does NOT contain:
''
''     * C runtime declarations
''     * executable startup code
''     * direct external errno storage
''

#Macro C_ERRNO_CHECK_SUCCESS(ResultValue)
    If (ResultValue) >= 0 Then
        If errno <> 0 Then Print "undefined errno"
    End If
#EndMacro

Private Sub IncludedDescriptorPath()
    Dim As ZString * 16 TemplateText = "fblint-XXXXXX"
    Dim As Long ResultValue = ErrnoMkstemp(@TemplateText)
    If ResultValue >= 0 Then
        If errno <> 0 Then Print "undefined errno" '' EXPECT[macro-read:include-success]: errno
    End If
End Sub

'' end of test_c_errno_include.bi
