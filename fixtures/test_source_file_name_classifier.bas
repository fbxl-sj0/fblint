' Project: fb-linter filename classifier regression
' File: test_source_file_name_classifier.bas
' Purpose: Exercise host separators and multibyte filename bytes directly.
' Responsibilities: Pure path controls without requiring a system code-page change.
' This file intentionally does NOT read source files or implement the policy.
#Lang "fb"
#Ifdef __FB_WIN32__
#Include Once "windows.bi"
#EndIf

Dim Shared As Integer SelectedRuleCount
Function RuleIsEnabled(ByRef RuleId As String, ByRef Category As String) As Integer
    Return 0
End Function
Sub ConstantReportAt(ByRef FilePath As String, ByVal LineNumber As Integer, _
    ByVal ColumnNumber As Integer, ByRef RuleId As String, ByRef MessageText As String, ByRef Category As String)
    End 1
End Sub
#Include Once "../src/fb_linter_source_file_name_policy.bi"

Sub CheckPath(ByRef PathText As String, ByVal Expected As Integer, _
    ByVal WindowsSeparators As Integer, ByVal CodePage As ULong = 0)
    If SourceFileNameNonAscii(PathText, WindowsSeparators, CodePage) <> Expected Then End 1
End Sub

CheckPath "", 0, 0
CheckPath "/ordinary.bas", 0, 0
CheckPath "/caf" + Chr(&HC3, &HA9) + "/ordinary.bas", 0, 0
CheckPath "/caf" + Chr(&HC3, &HA9) + ".bas", -1, 0
CheckPath "/caf" + Chr(&HC3, &HA9) + "\ordinary.bas", -1, 0
CheckPath "C:\caf" + Chr(&HC3, &HA9) + "\ordinary.bas", 0, -1
CheckPath "C:\caf" + Chr(&HE9) + ".bas", -1, -1
#Ifdef __FB_WIN32__
' Windows code page 932 is Shift-JIS. 83 5C is SO, not a path separator.
CheckPath "C:\" + Chr(&H83, &H5C) + ".bas", -1, -1, 932
CheckPath "C:\" + Chr(&H83, &H5C) + "\ordinary.bas", 0, -1, 932
' UTF-8 SO ends in 83. It must not consume the following real backslash.
CheckPath "C:\" + Chr(&HE3, &H82, &H83) + "\ordinary.bas", 0, -1, 932
#EndIf
Print "Source filename classifiers passed."
' end of test_source_file_name_classifier.bas
