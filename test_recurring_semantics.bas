'
' Project: fb-linter semantic probes
' ----------------------------------
'
' File: test_recurring_semantics.bas
'
' Purpose:
'
'     Verify FreeBASIC behavior used by recurring-problem rules.
'
' Responsibilities:
'
'     - prove selected-branch IIF evaluation with a guarded null pointer
'     - check that FREEFILE queries do not reserve handles
'     - confirm captured FOR bounds and Boolean assignment normalization
'
' This file intentionally does NOT contain:
'
'     - filesystem writes, interactive input, or linter implementation logic
'
#lang "fb"

Dim As Integer Ptr item = 0
Dim As Integer condition = 0
If Iif(condition, *item, 7) <> 7 Then End 1
If Iif(condition = 0, 7, *item) <> 7 Then End 2
Dim As Integer firstHandle = FreeFile
Dim As Integer secondHandle = FreeFile
If firstHandle <> secondHandle Then End 3

Dim As Integer lastIndex = 3
Dim As Integer count
For i As Integer = 1 To lastIndex
    lastIndex = 1
    count += 1
Next i
If count <> 3 Then End 4

Dim As Integer choice = 1
If (choice <> 1 Or choice <> 2) = 0 Then End 5
If (choice = 1 And choice = 2) <> 0 Then End 6
If (choice = 2 Or 3) = 0 Then End 7
' Relational chaining is left associative: False becomes zero, then zero is less than one.
If (1 < 0 < 1) = 0 Then End 9

Dim As Boolean normalizedBoolean
normalizedBoolean = 1
If normalizedBoolean <> TRUE Then End 10
normalizedBoolean = 123
If normalizedBoolean <> TRUE Then End 11
normalizedBoolean = 0
If normalizedBoolean <> FALSE Then End 12

' FreeBASIC Boolean values are -1/0; Abs(CInt(...)) produces the Clippy-style 1/0.
If Abs(CInt(TRUE)) <> 1 Then End 13
If Abs(CInt(FALSE)) <> 0 Then End 14
If Abs(CInt(Not TRUE)) <> 0 Then End 15
If Abs(CInt(Not FALSE)) <> 1 Then End 16

Dim As Integer hit
Select Case 2
Case 2 Or 3
    hit = 1
End Select
If hit <> 0 Then End 8

Print "FreeBASIC semantic probes passed"
End 0

' end of test_recurring_semantics.bas
