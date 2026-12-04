' Project: fb-linter optional source filename policy
' File: fb_linter_source_file_name_policy.bi
' Purpose: Review ASCII portability of actual selected input basenames.
' Responsibilities: Root/header filenames and ordinary source-local suppression.
' This file intentionally does NOT parse source, check directories or rename files.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SOURCE_FILE_NAME_POLICY_BI
#Define FB_LINTER_SOURCE_FILE_NAME_POLICY_BI

#Ifdef __FB_WIN32__
Const SOURCE_FILE_WINDOWS_SEPARATORS As Integer = -1
#Else
Const SOURCE_FILE_WINDOWS_SEPARATORS As Integer = 0
#EndIf

Function SourceFileNameNonAscii(ByRef FilePath As String, _
    ByVal WindowsSeparators As Integer = SOURCE_FILE_WINDOWS_SEPARATORS, _
    ByVal WindowsCodePage As ULong = 0) As Integer
    Dim As Integer AnsiPath, Result, Position = 1
#Ifdef __FB_WIN32__
    ' Traversal supplies UTF-8; native argv may retain the active ANSI page.
    ' A Shift-JIS trail byte can equal backslash, so it is not a separator.
    If WindowsSeparators AndAlso Len(FilePath) Then
        AnsiPath = (MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, StrPtr(FilePath), Len(FilePath), 0, 0) = 0)
    End If
#EndIf
    Do While Position <= Len(FilePath)
        Dim As Integer Code = Asc(FilePath, Position)
        If Code = Asc("/") OrElse (WindowsSeparators AndAlso Code = Asc("\")) Then
            Result = 0
        ElseIf Code > 127 Then
            Result = -1
        End If
#Ifdef __FB_WIN32__
        If AnsiPath AndAlso Position < Len(FilePath) AndAlso IsDBCSLeadByteEx(WindowsCodePage, CByte(Code)) Then Position += 1
#EndIf
        Position += 1
    Loop
    Return Result
End Function

Sub RunSourceFileNamePolicyChecks(ByRef FilePath As String)
    If SelectedRuleCount = 0 OrElse RuleIsEnabled("FBL-FILE-NAME-001", "filename-policy") = 0 Then Exit Sub
    If SourceFileNameNonAscii(FilePath) Then
        ConstantReportAt FilePath, 1, 1, "FBL-FILE-NAME-001", _
            "Source filename contains a non-ASCII character; review editor/toolchain portability. This is an optional naming policy, not a compiler error.", _
            "filename-policy"
    End If
End Sub

#EndIf
' end of fb_linter_source_file_name_policy.bi
