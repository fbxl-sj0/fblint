' Project: fb-linter Unicode configuration regression
' File: test_confusable_allowlist.bas
' Purpose: Check the production scalar-list parser with runtime bounds enabled.
' Responsibilities: Aliased output, limits, normalization and rejected prefixes.
' This file intentionally does NOT scan source text or change linter settings.

#lang "fb"
#Include Once "fb_linter_confusable_options.bi"

' This single-threaded test counter belongs only to the native driver.
Dim Shared As Integer CaseCount

Sub CheckAllowlist(ByRef InputText As String, ByVal ExpectedResult As Integer, ByRef ExpectedText As String)
    Dim As String NormalizedText = "unchanged"
    If ConfusableAllowlist(InputText, NormalizedText) <> ExpectedResult OrElse NormalizedText <> ExpectedText Then
        Print "Allowlist check failed: "; Left(InputText, 80)
        End 1
    End If
    Dim As String AliasedText = InputText
    If ConfusableAllowlist(AliasedText, AliasedText) <> ExpectedResult OrElse AliasedText <> ExpectedText Then
        Print "Aliased allowlist check failed: "; Left(InputText, 80)
        End 1
    End If
    CaseCount += 2
End Sub

CheckAllowlist "", -1, ""
CheckAllowlist "   ", -1, ""
CheckAllowlist "u+0391, U+000041,u+0391", -1, "U+0391,U+0041"
CheckAllowlist "U+0000,U+D7FF,U+E000,U+10FFFF", -1, "U+0000,U+D7FF,U+E000,U+10FFFF"
CheckAllowlist "U+10415,U+0415,U+010415", -1, "U+10415,U+0415"
CheckAllowlist Space(4090) + "U+0041", -1, "U+0041"
CheckAllowlist Space(4091) + "U+0041", 0, ""
CheckAllowlist "U+", 0, ""
CheckAllowlist "U+003", 0, ""
CheckAllowlist "U+0000041", 0, ""
CheckAllowlist "U+XYZ1", 0, ""
CheckAllowlist "U+D800", 0, ""
CheckAllowlist "U+DFFF", 0, ""
CheckAllowlist "U+110000", 0, ""
CheckAllowlist "U+0391,", 0, ""
CheckAllowlist ",U+0391", 0, ""
CheckAllowlist "U+0391,U+0041,invalid", 0, ""

Dim As String BoundaryList
For ItemIndex As Integer = 0 To 255
    If Len(BoundaryList) > 0 Then BoundaryList += ","
    BoundaryList += "U+" + Hex(&H400 + ItemIndex, 4)
Next ItemIndex
CheckAllowlist BoundaryList, -1, BoundaryList
CheckAllowlist BoundaryList + ",U+0500", 0, ""
CheckAllowlist BoundaryList + ",U+0400", -1, BoundaryList
Print "Native allowlist checks passed: "; CaseCount; " cases."

' end of test_confusable_allowlist.bas
