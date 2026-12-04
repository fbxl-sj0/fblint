' Project: fb-linter Unix permission notation fixtures
' File: test_permission_modes.bas
' Purpose: Separate original mode literals from similarly named code and values.
' Responsibilities: C aliases, parameter roles, all literal bases and macros.
' This file intentionally does NOT run filesystem operations or link a test app.
#lang "fb"
#If Defined(__FB_DARWIN__) OrElse Defined(__FB_FREEBSD__) OrElse Defined(__FB_DRAGONFLY__) OrElse _
    (Defined(__FB_ANDROID__) AndAlso Not Defined(__FB_64BIT__))
    Type FixtureMode As UShort
#Else
    Type FixtureMode As ULong
#EndIf
Extern "C"
    Declare Function set_path_mode Alias "chmod" (ByVal As Const ZString Ptr, ByVal As FixtureMode) As Long
    Declare Function set_link_mode Alias "lchmod" (ByVal As Const ZString Ptr, ByVal As FixtureMode) As Long
    Declare Function set_fd_mode Alias "fchmod" (ByVal As Long, ByVal As FixtureMode) As Long
    Declare Function set_at_mode Alias "fchmodat" (ByVal As Long, ByVal As Const ZString Ptr, ByVal As FixtureMode, ByVal As Long) As Long
    Declare Function set_at_mode2 Alias "fchmodat2" (ByVal As Long, ByVal As Const ZString Ptr, ByVal As FixtureMode, ByVal As Long) As Long
    Declare Function create_dir Alias "mkdir" (ByVal As Const ZString Ptr, ByVal As FixtureMode) As Long
    Declare Function create_dir_at Alias "mkdirat" (ByVal As Long, ByVal As Const ZString Ptr, ByVal As FixtureMode) As Long
    Declare Function create_fifo Alias "mkfifo" (ByVal As Const ZString Ptr, ByVal As FixtureMode) As Long
    Declare Function create_fifo_at Alias "mkfifoat" (ByVal As Long, ByVal As Const ZString Ptr, ByVal As FixtureMode) As Long
    Declare Function create_file Alias "creat" (ByVal As Const ZString Ptr, ByVal As FixtureMode) As Long
    Declare Function create_file64 Alias "creat64" (ByVal As Const ZString Ptr, ByVal As FixtureMode) As Long
    Declare Function create_node Alias "mknod" (ByVal As Const ZString Ptr, ByVal As FixtureMode, ByVal As ULongInt) As Long
    Declare Function create_node_at Alias "mknodat" (ByVal As Long, ByVal As Const ZString Ptr, ByVal As FixtureMode, ByVal As ULongInt) As Long
    Declare Function set_creation_mask Alias "umask" (ByVal As FixtureMode) As FixtureMode
    Declare Function open_file Alias "open" (ByVal As Const ZString Ptr, ByVal As Long, ...) As Long
    Declare Function open_file64 Alias "open64" (ByVal As Const ZString Ptr, ByVal As Long, ...) As Long
    Declare Function open_at Alias "openat" (ByVal As Long, ByVal As Const ZString Ptr, ByVal As Long, ...) As Long
    Declare Function open_at64 Alias "openat64" (ByVal As Long, ByVal As Const ZString Ptr, ByVal As Long, ...) As Long
End Extern

Const NamedMode = 644
#Define DecimalMode 644
#Define OctalMode &O644
#Define ModeIdentity(x) (x)
#Macro SetMacroMode(x)
    status = set_path_mode("never-executed", x)
#EndMacro
#Macro SetFixedMacroMode()
    status = set_path_mode("never-executed", 644)
#EndMacro

Namespace UserCode
    Function chmod(ByVal PathText As Const ZString Ptr, ByVal ModeValue As FixtureMode) As Long
        Return 0
    End Function
End Namespace

Sub CheckModes()
    Dim As Long status
    Dim As FixtureMode variable_mode = 644
    status = set_path_mode("never-executed", 644) ' MODE: 644
    status = set_link_mode("never-executed", &H1A4) ' MODE: &H1A4
    status = set_fd_mode(42, 640UL) ' MODE: 640UL
    status = set_at_mode(42, "never-executed", 600, 0) ' MODE: 600
    status = set_at_mode2(42, "never-executed", 640, 0) ' MODE: 640
    status = create_dir("never-executed", 755) ' MODE: 755
    status = create_dir_at(42, "never-executed", 750) ' MODE: 750
    status = create_fifo("never-executed", 644) ' MODE: 644
    status = create_fifo_at(42, "never-executed", 640) ' MODE: 640
    status = create_file("never-executed", 600) ' MODE: 600
    status = create_file64("never-executed", 644) ' MODE: 644
    status = create_node("never-executed", 600, 0) ' MODE: 600
    status = create_node_at(42, "never-executed", 644, 0) ' MODE: 644
    status = set_creation_mask(22) ' MODE: 22
    status = open_file("never-executed", &O100, 644) ' MODE: 644
    status = open_file64("never-executed", &O100, 640) ' MODE: 640
    status = open_at(42, "never-executed", &O100, 600) ' MODE: 600
    status = open_at64(42, "never-executed", &O100, 644) ' MODE: 644
    status = open_file("never-executed", 0, 644, 888) ' MODE: 644
    status = set_path_mode("never-executed", 0) ' MODE: 0
    status = set_path_mode("never-executed", (644)) ' MODE: 644
    status = set_path_mode("never-executed", _
        640) ' MODE: 640

    status = set_path_mode("never-executed", &O644)
    status = set_path_mode("never-executed", &o644)
    status = set_path_mode("never-executed", &644)
    status = set_path_mode("never-executed", &B110100100)
    status = set_path_mode("never-executed", &b110100100)
    status = set_path_mode("never-executed", NamedMode)
    status = set_path_mode("never-executed", variable_mode)
    status = set_path_mode("never-executed", 600 + 44)
    status = set_path_mode("never-executed", &O600 Or &O44)
    status = set_path_mode("never-executed", CULng(644))
    status = set_path_mode("never-executed", -1)
    status = set_path_mode("never-executed", 644.0)
    status = open_file("never-executed", 644)
    status = open_file("never-executed", 0, &O644, 644)
    status = UserCode.chmod("never-executed", 644)

    status = set_path_mode("never-executed", DecimalMode)
    status = set_path_mode("never-executed", OctalMode)
    status = set_path_mode("never-executed", ModeIdentity(644)) ' MODE: ModeIdentity
    SetMacroMode(644)
    SetMacroMode(&O644)
    SetMacroMode(DecimalMode)
    SetFixedMacroMode() ' MODE: SetFixedMacroMode
    set_path_mode "never-executed", 644 ' MODE: 644
End Sub
' end of test_permission_modes.bas
