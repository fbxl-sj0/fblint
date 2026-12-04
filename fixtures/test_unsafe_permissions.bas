' Project: fb-linter Unix permission security fixtures
' File: test_unsafe_permissions.bas
' Purpose: Distinguish effective unsafe mode bits from spelling and API names.
' Responsibilities: Native aliases, partial masks, conversions and call sites.
' This file intentionally does NOT execute or link filesystem operations.
#lang "fb"
#If Defined(__FB_DARWIN__) OrElse Defined(__FB_FREEBSD__) OrElse Defined(__FB_DRAGONFLY__)
    Type TestMode As UShort
#Else
    Type TestMode As ULong
#EndIf
Extern "C"
    Declare Function set_mode Alias "chmod" (ByVal As Const ZString Ptr, ByVal As TestMode) As Long
    Declare Function set_link Alias "lchmod" (ByVal As Const ZString Ptr, ByVal As TestMode) As Long
    Declare Function set_fd Alias "fchmod" (ByVal As Long, ByVal As TestMode) As Long
    Declare Function set_at Alias "fchmodat" (ByVal As Long, ByVal As Const ZString Ptr, ByVal As TestMode, ByVal As Long) As Long
    Declare Function set_at2 Alias "fchmodat2" (ByVal As Long, ByVal As Const ZString Ptr, ByVal As TestMode, ByVal As Long) As Long
    Declare Function create_directory Alias "mkdir" (ByVal As Const ZString Ptr, ByVal As TestMode) As Long
    Declare Function set_mask Alias "umask" (ByVal As TestMode) As TestMode
    Declare Function default_mode Alias "chmod" (ByVal As Const ZString Ptr, ByVal As TestMode = &O666) As Long
End Extern
Const SharedWrite = &O2
Const SafeMode = &O644
#Define UnsafeMode (&O666)
#Define ModeIdentity(x) (x)
#Macro SetExpandedMode()
    status = set_mode("never-executed", &O666)
#EndMacro

Namespace LocalCode
    Function chmod(ByVal PathText As Const ZString Ptr, ByVal Bits As TestMode) As Long
        Return 0
    End Function
End Namespace

Sub CheckPermissions(ByVal runtime_mode As TestMode)
    Dim As Long status
    status = set_mode("never-executed", &O666) ' UNSAFE: &O666
    status = set_mode("never-executed", &O750) ' UNSAFE: &O750
    status = set_mode("never-executed", &O777) ' UNSAFE: &O777
    status = set_mode("never-executed", &H1B6) ' UNSAFE: &H1B6
    status = set_mode("never-executed", 438) ' UNSAFE: 438
    status = set_mode("never-executed", SafeMode Or SharedWrite) ' UNSAFE: SafeMode Or SharedWrite
    status = set_mode("never-executed", (runtime_mode Or SharedWrite)) ' UNSAFE: (runtime_mode Or SharedWrite)
    status = set_mode("never-executed", (runtime_mode And &O7777) Or &O10) ' UNSAFE: (runtime_mode And &O7777) Or &O10
    status = set_mode("never-executed", &O10000) ' UNSAFE: &O10000
    status = set_mode("never-executed", -1) ' UNSAFE: -1
    status = set_mode("never-executed", Not 0) ' UNSAFE: Not 0
    status = set_mode("never-executed", CULngInt(&O666)) ' UNSAFE: CULngInt(&O666)
    status = set_mode("never-executed", UnsafeMode) ' UNSAFE: UnsafeMode
    status = set_mode("never-executed", ModeIdentity(&O666)) ' UNSAFE: ModeIdentity(&O666)
    status = set_link("never-executed", &O666) ' UNSAFE: &O666
    status = set_fd(42, &O666) ' UNSAFE: &O666
    status = set_at(42, "never-executed", &O666, 0) ' UNSAFE: &O666
    status = set_at2(42, "never-executed", &O666, 0) ' UNSAFE: &O666
    status = default_mode("never-executed") ' UNSAFE: default_mode("never-executed")
    SetExpandedMode() ' UNSAFE: SetExpandedMode()
    set_mode("never-executed", &O666) ' UNSAFE: &O666
    status = set_mode("never-executed", _
        &O666) ' UNSAFE: &O666
    status = set_mode("never-executed", &O600)
    status = set_mode("never-executed", &O644)
    status = set_mode("never-executed", &O700)
    status = set_mode("never-executed", &O7644)
    status = set_mode("never-executed", &O640)
    status = set_mode("never-executed", &O641)
    status = set_mode("never-executed", &O660)
    status = set_mode("never-executed", runtime_mode)
    status = set_mode("never-executed", runtime_mode And &O644)
    status = set_mode("never-executed", (runtime_mode Or &O2) And Not &O2)
    status = set_mode("never-executed", runtime_mode Xor &O2)
    status = set_mode("never-executed", CUByte(runtime_mode Or &O10000))
    status = set_mode("never-executed", default_mode("never-executed") And 0) ' UNSAFE: default_mode("never-executed")
    status = default_mode("never-executed", &O600)
    status = create_directory("never-executed", &O777)
    Dim As TestMode previous_mask = set_mask(&O777)
    status = LocalCode.chmod("never-executed", &O666)
    Dim As String example_text = "chmod(777)"
End Sub
' end of test_unsafe_permissions.bas
