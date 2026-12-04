''
'' Project: fb-linter regression fixtures
'' --------------------------------------
''
'' File: test_c_errno_global.bas
''
'' Purpose:
''
''     Exercise C libraries that expose errno as external storage.
''
'' Responsibilities:
''
''     * cover the exact external signed-int alias
''     * distinguish read, write, read-write, address and ByRef access roles
''     * preserve physical reporting through a generated overwrite
''     * reject case variants and FreeBASIC Err
''     * avoid the target errno macro and accessor declarations
''
'' This file intentionally does NOT contain:
''
''     * crt/errno.bi
''     * host execution of the declared C functions
''     * platform-specific linker assumptions
''
#Lang "fb"

Extern "C"
    Extern GlobalErrno Alias "errno" As Long
    Extern UpperGlobalErrno Alias "ERRNO" As Long
    Declare Function GlobalMkstemp Alias "mkstemp" ( _
        ByVal TemplateText As ZString Ptr) As Long
    Declare Sub GlobalRewind Alias "rewind" (ByVal StreamValue As Any Ptr)
End Extern

#Macro C_ERRNO_GLOBAL_OVERWRITE()
    GlobalErrno = 0
#EndMacro

Private Sub RetainGlobalReference(ByRef Value As Long)
    If Value = &H7FFFFFFF Then Print Value
End Sub

Private Sub GlobalStoragePaths()
    Dim As ZString * 16 TemplateText = "fblint-XXXXXX"
    Dim As Long ResultValue = GlobalMkstemp(@TemplateText)
    If ResultValue >= 0 Then
        If GlobalErrno <> 0 Then Print "undefined errno" '' EXPECT[read:global-success]: GlobalErrno
        If UpperGlobalErrno <> 0 Then Print "case-sensitive control"
        If Err <> 0 Then Print "FreeBASIC Err control"
    End If

    GlobalRewind(0)
    GlobalErrno = 0 '' EXPECT[write:global-overwrite]: GlobalErrno

    GlobalRewind(0)
    Dim As Long Ptr GlobalPointer = @GlobalErrno
    GlobalErrno = 0 '' EXPECT[write:address-does-not-check]: GlobalErrno

    GlobalRewind(0)
    GlobalErrno += 1

    GlobalRewind(0)
    RetainGlobalReference(GlobalErrno)
    GlobalErrno = 0

    GlobalRewind(0)
    C_ERRNO_GLOBAL_OVERWRITE() '' EXPECT[macro-write:macro-overwrite]: C_ERRNO_GLOBAL_OVERWRITE

    If GlobalPointer = CPtr(Long Ptr, -1) Then Print GlobalPointer
End Sub

If Command(0) = "__fblint_c_errno_global__" Then GlobalStoragePaths()

'' end of test_c_errno_global.bas
