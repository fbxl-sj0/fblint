' Project: fb-linter case-folded SELECT qualification
' File: test_case_fold_select.bas
' Purpose: Exercise impossible equality alternatives without text matching.
' Responsibilities: Native narrow/wide/Unicode calls and quiet boundaries.
' This file intentionally does NOT call external code or implement the rule.
#lang "fb"

Sub CheckCases(ByRef SourceText As String, ByRef WideText As WString, ByRef UnicodeText As UString, ByVal FoldMode As Long)
    Select Case LCase(SourceText, 1)
    Case "UPPER" ' BAD-BYTES: "UPPER"
    Case "lower", "Mixed" ' BAD-BYTES: "Mixed"
    Case Is = "EQUAL" ' BAD-BYTES: "EQUAL"
    Case Is <> "NOT-EQUAL"
    Case "A" To "Z"
    Case Else
    End Select
    Select Case UCase(WideText, 1)
    Case WStr("lower") ' BAD: WStr
    Case WStr("UPPER")
    End Select
    Select Case LCase(UnicodeText)
    Case "UPPER" ' BAD: "UPPER"
    Case !"\u03a3" ' BAD-NONDOS: !"
    Case !"\u03c2" ' BAD-DOS: !"
    End Select
    Select Case UCase(UnicodeText)
    Case "lower" ' BAD: "lower"
    Case !"\u00df" ' BAD: !"
    Case "SS"
    End Select
    ' A nested fold does not constrain a concatenated selector.
    Select Case LCase(SourceText, 1) + "X"
    Case "X"
    End Select
    ' C locale and an unknown mode are deliberately not guessed.
    Select Case LCase(SourceText)
    Case "UPPER"
    End Select
    Select Case UCase(WideText, FoldMode)
    Case "lower"
    End Select
End Sub

' end of test_case_fold_select.bas
