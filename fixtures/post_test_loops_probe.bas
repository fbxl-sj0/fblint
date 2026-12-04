' Project: fb-linter regression fixtures
' File: post_test_loops_probe.bas
' Purpose: Distinguish original post-tested loops from pre-tested controls.
' Responsibilities: WHILE, UNTIL, unconditional and macro opening cases.
' This file intentionally does NOT run the example routines or rewrite loops.
#Lang "fb"
#Define OpenIteration Do
#Define ContinueIteration(x, limit) Loop While x < limit
#Define OpenNestedIteration OpenIteration

Sub CountIterations(ByVal limit As Integer)
    Dim count As Integer
    Do ' POST-LOOP: Do
        count += 1
    Loop While count < limit
    Do ' POST-LOOP: Do
        count -= 1
    Loop Until count = 0
    Do While count < limit
        count += 1
    Loop
    Do Until count = 0
        count -= 1
    Loop
    Do
        Exit Do
    Loop
    OpenIteration ' POST-MACRO: OpenIteration
        count += 1
    Loop While count < limit
    OpenNestedIteration ' POST-MACRO: OpenNestedIteration
        count += 1
    Loop Until count >= limit
    Do ' POST-LOOP: Do
        count += 1
    ContinueIteration(count, limit)
    Do: count += 1: Loop While count < limit ' POST-LOOP: Do
    Do ' POST-LOOP: Do
        Do ' POST-LOOP: Do
            count += 1
        Loop Until count >= limit
    Loop While count < limit
    ' Text is not executable loop structure, including compiler-inactive text.
    Print "Do: Loop While condition"
    /' Do: Loop Until condition '/
#If 0
    Do: invalid non-FreeBASIC text: Loop While undefined
#EndIf
End Sub
' end of post_test_loops_probe.bas
