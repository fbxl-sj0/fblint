' Project: fb-linter regression fixtures
' File: portability_tokens.bas
' Purpose: Distinguish environment API tokens from containing identifiers.
' Responsibilities: Plain/suffixed builtins and valid same-substring controls.
' This file intentionally does NOT inspect or print environment contents.
#Lang "fblite"

Function ReadEnviron$()
    Return "local function"
End Function

Dim As Integer EnvironmentalValue = 1
Dim As String LocalValue = ReadEnviron$()
Dim As String QuotedValue = "Environ and Environ$ are text here"
' Environ("PATH") and Environ$("PATH") are comments here.
Dim As String PlainValue = Environ("PATH") ' EXPECT-ENVIRON
Dim As String SuffixedValue = Environ$("PATH") ' EXPECT-ENVIRON
If EnvironmentalValue <> 1 OrElse Len(LocalValue) = 0 OrElse Len(QuotedValue) = 0 Then End 1
If Len(PlainValue) <> Len(SuffixedValue) Then End 1

' end of portability_tokens.bas
