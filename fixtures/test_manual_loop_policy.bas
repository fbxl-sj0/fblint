' Project: fb-linter regression fixtures
' File: test_manual_loop_policy.bas
' Purpose: Exercise accepted non-counted loops and deliberate quiet controls.
' Responsibilities: WHILE/DO forms, nesting, macro sites and dormant syntax.
' This file intentionally does NOT claim a loop can be rewritten as FOR.
#Lang "fb"

#Define OpenWhile(Predicate) While (Predicate)
#Define OpenDo Do
#Define PredicateValue (Counter < 2)
#Macro TwoLoops()
    While 0
    Wend
    Do
        Exit Do
    Loop
#EndMacro

Sub ManualLoops(ByVal Counter As Integer)
    While Counter < 2 ' MANUAL-LOOP: While
        Counter += 1
    Wend
    While 0 ' MANUAL-LOOP: While
    Wend
    While 1 ' MANUAL-LOOP: While
        Exit While
    Wend
    While PredicateValue ' MANUAL-LOOP: While
        Counter += 1
    End While
    Do While Counter < 2 ' MANUAL-LOOP: Do
        Counter += 1
    Loop
    Do Until Counter >= 2 ' MANUAL-LOOP: Do
        Counter += 1
    Loop
    Do ' MANUAL-LOOP: Do
        Counter += 1
    Loop While Counter < 2
    Do ' MANUAL-LOOP: Do
        Counter += 1
    Loop Until Counter >= 2
    Do ' MANUAL-LOOP: Do
        Exit Do
    Loop
    For Index As Integer = 1 To 2
        While Counter < 2 ' MANUAL-LOOP: While
            Do ' MANUAL-LOOP: Do
                Exit Do
            Loop
            Exit While
        Wend
    Next
    OpenWhile(Counter < 2) ' MANUAL-LOOP: OpenWhile
        Counter += 1
    Wend
    OpenDo ' MANUAL-LOOP: OpenDo
        Exit Do
    Loop
    TwoLoops() ' MANUAL-LOOP: TwoLoops

    ' While 1: Wend and Do: Loop are not executable here.
    /' While 1: /' Do: Loop '/ Wend '/
    Dim As String LoopWords
    LoopWords = "While 1: Wend /' Do '/ Loop"
    Counter += Len(LoopWords)
#If 0
    While 1
    Wend
    Do
    Loop
#EndIf
End Sub

ManualLoops(0)
' end of test_manual_loop_policy.bas
