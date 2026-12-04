' Project: fb-linter native path boundary
' File: fb_linter_native_paths.bi
' Purpose: Decode Windows filesystem bytes without rewriting semantic identities.
' Responsibilities: UTF-8 precedence, ANSI fallback and bounded UTF-16 storage.
' This file intentionally does NOT open streams, normalize paths or cache state.
#Ifndef FB_LINTER_NATIVE_PATHS_BI
#Define FB_LINTER_NATIVE_PATHS_BI

#Ifdef __FB_WIN32__
#Include Once "windows.bi"

Function FblintPathWindowsUnits(ByRef NativePath As String, Units() As UShort) As Long
    ' Bound the conversion before calling Win32; paths cannot contain NUL.
    If Len(NativePath) = 0 OrElse Len(NativePath) > 32767 * 4 OrElse InStr(NativePath, Chr(0)) Then Return 0
    ' This is the rtlib/win32/file_hconvpath.c contract, not a guessed source
    ' encoding: valid UTF-8 first, otherwise the host's active ANSI code page.
    Dim As UInteger CodePage = CP_UTF8, Flags = MB_ERR_INVALID_CHARS
    Dim As Long UnitCount = MultiByteToWideChar(CodePage, Flags, StrPtr(NativePath), Len(NativePath), 0, 0)
    If UnitCount = 0 Then
        CodePage = CP_ACP: Flags = 0
        UnitCount = MultiByteToWideChar(CodePage, Flags, StrPtr(NativePath), Len(NativePath), 0, 0)
    End If
    ' Windows paths are limited to 32767 UTF-16 units. The extra zero unit is
    ' required by CRT wide-path APIs even though conversion uses an exact count.
    If UnitCount < 1 OrElse UnitCount > 32767 Then Return 0
    ReDim Units(0 To UnitCount)
    If MultiByteToWideChar(CodePage, Flags, StrPtr(NativePath), Len(NativePath), _
       Cast(WString Ptr, @Units(0)), UnitCount) <> UnitCount Then Erase Units: Return 0
    Units(UnitCount) = 0
    Return UnitCount
End Function
#EndIf

Function FblintPathUtf8View(ByRef NativePath As String) As String
#Ifdef __FB_WIN32__
    Dim As UShort Units(Any)
    Dim As Long UnitCount = FblintPathWindowsUnits(NativePath, Units())
    If UnitCount = 0 Then Return NativePath
    Dim As Long ByteCount = WideCharToMultiByte(CP_UTF8, 0, Cast(WString Ptr, @Units(0)), UnitCount, 0, 0, 0, 0)
    If ByteCount < 1 OrElse ByteCount > 32767 * 4 Then Return NativePath
    Dim As String Utf8Path = Space(ByteCount)
    If WideCharToMultiByte(CP_UTF8, 0, Cast(WString Ptr, @Units(0)), UnitCount, _
       StrPtr(Utf8Path), ByteCount, 0, 0) <> ByteCount Then Return NativePath
    Return Utf8Path
#Else
    Return NativePath
#EndIf
End Function

#EndIf
' end of fb_linter_native_paths.bi
