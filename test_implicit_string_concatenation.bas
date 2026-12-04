' Project: fb-linter regression fixtures
' ------------------------------------
'
' File: test_implicit_string_concatenation.bas
'
' Purpose:
'     Exercise the compiler's adjacent-string-literal grammar and distinguish
'     missing initializer separators from deliberately grouped concatenation.
'
' Responsibilities:
'     - cover plain, escaped, and explicitly unescaped literal tokens
'     - keep explicit operators and separate elements free of findings
'
' This file intentionally does NOT contain:
'     - production string processing
'     - unsafe runtime probes

#lang "fb"

Sub TestImplicitStringConcatenation()
    Dim labels(0 To 1) As String = { "left" "right", "tail" } ' EXPECT: FBL-STR-018@45 EXPECT-STYLE: FBL-STYLE-007@45
    Dim separateLabels(0 To 1) As String = { "left", "right" }
    Dim groupedLabels(0 To 1) As String = { ("left" "right"), "tail" } ' EXPECT-STYLE: FBL-STYLE-007@53
    Dim explicitLabels(0 To 1) As String = { "left" & "right", "tail" } ' EXPECT-STYLE: FBL-STYLE-009@55
    Dim escapedLabels(0 To 1) As String = { !"left\t" $"right", "tail" } ' EXPECT: FBL-STR-018@55 EXPECT-STYLE: FBL-STYLE-007@55
    Dim text As String = "left" "right" ' EXPECT-STYLE: FBL-STYLE-007@33
    Dim explicitText As String = "left" + "right" ' EXPECT-STYLE: FBL-STYLE-009@43
    Dim continuedLabels(0 To 1) As String = { _
        "left" _
        "right", _ ' EXPECT: FBL-STR-018@9 EXPECT-STYLE: FBL-STYLE-008@9
        "tail" _
    }
    Dim continuedText As String = "left" _
        "right" ' EXPECT-STYLE: FBL-STYLE-008@9
    Dim emptyLabels(0 To 1) As String = { "" "", "tail" } ' EXPECT: FBL-STR-018@46 EXPECT-STYLE: FBL-STYLE-007@46
    Dim doubledQuotes(0 To 1) As String = { !"a""b" "tail", "last" } ' EXPECT: FBL-STR-018@53 EXPECT-STYLE: FBL-STYLE-007@53
    Dim commentedLabels(0 To 1) As String = { "left" /' join '/ "right", "tail" } ' EXPECT: FBL-STR-018@65 EXPECT-STYLE: FBL-STYLE-007@65
    Dim quotedText As String = "left""right"
    Dim commentText As String = "left 'right'"
    Dim literalRun(0 To 1) As String = { "a" "b" "c", "tail" } ' EXPECT: FBL-STR-018@46 EXPECT-STYLE: FBL-STYLE-007@46 EXPECT-STYLE: FBL-STYLE-007@50
    Dim twoJoins(0 To 1) As String = { "a" "b", "c" "d" } ' EXPECT: FBL-STR-018@44 EXPECT: FBL-STR-018@53 EXPECT-STYLE: FBL-STYLE-007@44 EXPECT-STYLE: FBL-STYLE-007@53
    Print labels(0), separateLabels(0), groupedLabels(0), explicitLabels(0)
    Print escapedLabels(0), text, explicitText
    Print continuedLabels(0), continuedText
    Print emptyLabels(0), doubledQuotes(0), commentedLabels(0)
    Print quotedText, commentText, literalRun(0), twoJoins(0)
    Print #1, "left" "right" ' EXPECT-STYLE: FBL-STYLE-007@22
End Sub

#macro InactiveLiteralBody()
    Dim macroText As String = "left" "right"
#endmacro

#if 0
    { "left" "right"
#endif

' end of test_implicit_string_concatenation.bas
