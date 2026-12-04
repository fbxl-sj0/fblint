' Project: fb-linter regression tests
' File: namespace_comment_lexical_modes.bas
' Purpose: Exercise committed lexical modes at native namespace closers.
' Responsibilities: Removed REM keywords and legacy escaped plain strings.
' This file intentionally does NOT infer keyword state from written OPTIONS.
#lang "fblite"

Option NoKeyword Rem
Dim As Integer Rem
Namespace RemovedKeyword
    Dim As Integer ItemValue
End Namespace : Rem = 0

Namespace ApostropheStillWorks
    Dim As Integer ItemValue
End Namespace ' namespace ApostropheStillWorks

Option Escape
Namespace EscapedPlainString
    Dim As Integer ItemValue
End Namespace : Print "escaped \" quote" ' namespace EscapedPlainString

' end of namespace_comment_lexical_modes.bas
