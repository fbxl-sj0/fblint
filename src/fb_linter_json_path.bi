' Project: fb-linter diagnostic path output
' File: fb_linter_json_path.bi
' Purpose: Keep JSON paths valid without changing filesystem byte identities.
' Responsibilities: Windows native path decoding and lossless POSIX byte escaping.
' This file intentionally does NOT normalize source keys, reopen files or rename them.
#Ifndef FB_LINTER_JSON_PATH_BI
#Define FB_LINTER_JSON_PATH_BI
#Include Once "fb_linter_native_paths.bi"

#Ifdef __FB_WIN32__
Const JSON_PATH_WINDOWS_DEFAULT As Integer = -1
#Else
Const JSON_PATH_WINDOWS_DEFAULT As Integer = 0
#EndIf

Private Function JsonPathWindowsView(ByRef NativePath As String) As String
    Return FblintPathUtf8View(NativePath)
End Function

Function JsonEscapePath(ByRef NativePath As String, ByVal WindowsPath As Integer = JSON_PATH_WINDOWS_DEFAULT) As String
    Dim As String PathText = IIf(WindowsPath, JsonPathWindowsView(NativePath), NativePath)
    Dim As String Result, Slash = Chr(92)
    Dim As Integer Position = 1, ByteLength
    Dim As UInteger Scalar
    Do While Position <= Len(PathText)
        If SourceLengthReadScalar(PathText, Position, -1, Scalar, ByteLength) Then
            If ByteLength = 1 Then
                Dim As String Ch = Mid(PathText, Position, 1)
                Result += JsonEscapeSequence(Asc(Ch), Ch, Slash)
            Else
                Result += Mid(PathText, Position, ByteLength)
            End If
            Position += ByteLength
        Else
            ' POSIX names may contain non-UTF-8 bytes. JSON strings cannot.
            ' Surrogateescape preserves each such byte without manufacturing
            ' a replacement character or changing the path used for I/O.
            Result += Slash + "udc" + Right("0" + LCase(Hex(Asc(PathText, Position))), 2)
            Position += 1
        End If
        If Len(Result) > FIX_MAX_STRING_LENGTH - 6 Then Return ""
    Loop
    Return Result
End Function

#EndIf
' end of fb_linter_json_path.bi
