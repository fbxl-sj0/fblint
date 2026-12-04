'
' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_recurring_logic.bas
'
' Purpose:
'
'     Cover recurring logic and semantic rules with exact diagnostic expectations.
'
' Responsibilities:
'
'     - exercise Boolean alternatives, simplifications, and chained comparisons
'     - cover CASE expressions and FOR array ranges
'     - distinguish querying a file number from reserving it with OPEN
'
' This file intentionally does NOT contain:
'
'     - disk operations or deliberate faulty code executed at module scope
'
#lang "fb"

Dim Shared As Boolean GlobalGate


Sub BooleanMistakes(ByVal choice As Integer, ByRef userId As String)
    If choice = 1 Or 2 Then Print "bad" ' EXPECT: FBL-BOOL-011
    If choice = 1 OrElse 2 Then Print "bad" ' EXPECT: FBL-BOOL-011
    If 2 Or choice = 1 Then Print "bad" ' EXPECT: FBL-BOOL-011
    If choice <> 1 Or choice <> 2 Then Print "bad" ' EXPECT: FBL-BOOL-012
    If choice <> 1 OrElse choice <> 2 Then Print "bad" ' EXPECT: FBL-BOOL-012
    If (choice = 1) AndAlso (choice = 2) Then Print "bad" ' EXPECT: FBL-BOOL-012
    ' FBL-BOOL-012 excludes ByRef inputs because repeated reads can change.
    If userId <> "Alex" Or userId <> "James" Then Print "bad"
    If userId = "a" And userId = "A" Then Print "bad"
    While choice <> 1 Or choice <> 2 ' EXPECT: FBL-BOOL-012
        Exit While
    Wend
    Do Until choice = 1 And choice = 2 ' EXPECT: FBL-BOOL-012
        Exit Do
    Loop
End Sub

Sub AcceptBoolean(ByVal value As Boolean)
End Sub

Function ReadBoolean(ByVal value As Boolean) As Boolean
    Return value
End Function

Function ReturnBooleanBranch(ByVal gate As Boolean) As Boolean
    If gate Then ' EXPECT: FBL-BOOL-015
        Return TRUE
    Else
        Return FALSE
    End If
End Function

Function ReturnNegatedBooleanBranch(ByVal gate As Boolean) As Boolean
    If gate Then ' EXPECT: FBL-BOOL-015
        Return FALSE
    Else
        Return TRUE
    End If
End Function

Function ReturnBooleanFromNegatedCondition(ByVal gate As Boolean) As Boolean
    If Not gate Then ' EXPECT: FBL-BOOL-015
        Return FALSE
    Else
        Return TRUE
    End If
End Function

Function ReturnBooleanBranchWithExtraStatement(ByVal gate As Boolean) As Boolean
    If gate Then
        Print gate
        Return TRUE
    Else
        Return FALSE
    End If
End Function

Function ReturnBooleanBranchFromNumericCondition(ByVal gate As Integer) As Boolean
    If gate Then ' EXPECT: FBL-BOOL-015
        Return TRUE
    Else
        Return FALSE
    End If
End Function

Function ReturnSameBooleanBranch(ByVal gate As Boolean) As Boolean
    If gate Then
        Return TRUE
    Else
        Return TRUE
    End If
End Function

Sub GlobalBooleanLiteralComparison()
    If GlobalGate = TRUE Then Print "global enabled" ' EXPECT: FBL-BOOL-014
End Sub

Sub BooleanLiteralComparisonMistakes(ByVal gate As Boolean, _
    ByVal count As Integer)
    If gate = TRUE Then Print "enabled" ' EXPECT: FBL-BOOL-014
    If gate = FALSE Then Print "disabled" ' EXPECT: FBL-BOOL-014
    If TRUE = gate Then Print "reversed true" ' EXPECT: FBL-BOOL-014
    If FALSE <> gate Then Print "reversed not-false" ' EXPECT: FBL-BOOL-014
    If gate <> TRUE Then Print "not true" ' EXPECT: FBL-BOOL-014
    If gate <> FALSE Then Print "not false" ' EXPECT: FBL-BOOL-014
    If (gate) = (TRUE) Then Print "parenthesized" ' EXPECT: FBL-BOOL-014

    Dim As Boolean copiedGate = gate = TRUE ' EXPECT: FBL-BOOL-014
    copiedGate = gate <> FALSE ' EXPECT: FBL-BOOL-014
    Print gate = TRUE ' EXPECT: FBL-BOOL-014
    AcceptBoolean(gate = TRUE) ' EXPECT: FBL-BOOL-014
    If gate = TRUE Then copiedGate = FALSE ' EXPECT: FBL-BOOL-014
    Select Case gate = TRUE ' EXPECT: FBL-BOOL-014
    Case TRUE
        Print copiedGate
    End Select

    If count = TRUE Then Print "numeric is not Boolean"
    If count <> FALSE Then Print "numeric is not Boolean"
    If gate = (count = 0) Then Print "compare two expressions"
    If ReadBoolean(gate) = TRUE Then Print "function call result" ' EXPECT: FBL-BOOL-014
End Sub

Sub BooleanNameScopeCounterexample(ByVal gate As Integer)
    If gate = TRUE Then Print "integer with same name is not Boolean"
End Sub

Sub BooleanAssignedInIfElse(ByVal gate As Boolean, ByVal count As Integer)
    Dim As Boolean branchResult
    Dim As Boolean otherResult
    Dim As Integer numericResult

    If gate Then ' EXPECT: FBL-BOOL-015
        branchResult = TRUE
    Else
        branchResult = FALSE
    End If

    If Not gate Then ' EXPECT: FBL-BOOL-015
        branchResult = FALSE
    Else
        branchResult = TRUE
    End If

    If (gate = FALSE) Then ' EXPECT: FBL-BOOL-015 EXPECT: FBL-BOOL-014
        branchResult = TRUE
    Else
        branchResult = FALSE
    End If

    If ReadBoolean(gate) Then ' EXPECT: FBL-BOOL-015
        branchResult = TRUE
    Else
        branchResult = FALSE
    End If

    If gate Then
        branchResult = TRUE
    ElseIf count <> 0 Then
        branchResult = FALSE
    Else
        branchResult = FALSE
    End If

    If count Then ' EXPECT: FBL-BOOL-015
        branchResult = TRUE
    Else
        branchResult = FALSE
    End If

    If gate Then ' EXPECT: FBL-BOOL-015
        numericResult = TRUE
    Else
        numericResult = FALSE
    End If

    If gate Then
        branchResult = TRUE
        Print branchResult
    Else
        branchResult = FALSE
    End If

    If gate Then
        branchResult = TRUE
    Else
        otherResult = FALSE
    End If

    If gate Then
        branchResult = TRUE
    Else
        branchResult = TRUE
    End If
End Sub

Sub ChainedComparisonMistakes(ByVal lowValue As Integer, ByVal value As Integer, _
    ByVal highValue As Integer, ByVal firstValue As Integer, _
    ByVal secondValue As Integer, ByVal thirdValue As Integer, _
    ByVal expectedResult As Integer, ByRef userId As String)
    If lowValue < value < highValue Then Print "range" ' EXPECT: FBL-BOOL-013
    If (lowValue < value < highValue) Then Print "grouped chain" ' EXPECT: FBL-BOOL-013
    If firstValue = secondValue = thirdValue Then Print "chain" ' EXPECT: FBL-BOOL-013
    If firstValue < secondValue = thirdValue Then Print "mixed chain" ' EXPECT: FBL-BOOL-013
End Sub

Sub AcceptTwoValues(ByVal firstValue As Integer, ByVal secondValue As Integer)
End Sub

Sub ChainedComparisonExpressionMistakes(ByVal lowValue As Integer, _
    ByVal value As Integer, ByVal highValue As Integer)
    Dim As Integer comparisonResult
    Dim As Integer initializedResult = lowValue < value < highValue ' EXPECT: FBL-BOOL-013

    comparisonResult = lowValue < value < highValue ' EXPECT: FBL-BOOL-013
    Print lowValue < value < highValue ' EXPECT: FBL-BOOL-013
    AcceptTwoValues(lowValue < value < highValue, highValue) ' EXPECT: FBL-BOOL-013
    If value <> 0 Then comparisonResult = lowValue < value < highValue ' EXPECT: FBL-BOOL-013

    Select Case value
    Case lowValue < value < highValue ' EXPECT: FBL-BOOL-013
        Print comparisonResult
    End Select

    comparisonResult = (lowValue < value) < highValue
    comparisonResult = value
    AcceptTwoValues(lowValue < value, value < highValue)
    Print lowValue < value, value < highValue
    Print initializedResult
End Sub

Function ChainedComparisonReturn(ByVal lowValue As Integer, _
    ByVal value As Integer, ByVal highValue As Integer) As Integer
    Return lowValue < value < highValue ' EXPECT: FBL-BOOL-013
End Function

Sub ValidConditions(ByVal choice As Integer, ByVal flags As Integer, ByRef userId As String)
    If choice = 1 Or choice = 2 Then Print "ok"
    If choice <> 1 AndAlso choice <> 2 Then Print "ok"
    If choice = 1 And choice = 01 Then Print "same value"
    If choice = 1 And choice = +1 Then Print "same value"
    If (flags Or 2) = 3 Then Print "mask"
    If choice = (flags Or 2) Then Print "mask"
    If choice = 1 Or flags Then Print "flag"
    If choice = 1 Or 0 Then Print "explicit false"
    If choice = 1 Xor 2 Then Print "bitwise xor"
    If userId = "OR 2" Then Print "quoted operator"
    If userId = "< = < >" Then Print "quoted comparisons"
    If userId = "a" Or userId = "A" Then Print "alternatives"
    If Rnd < 1 And Rnd < 2 Then Print "different evaluations"
    If choice < flags AndAlso flags < 4 Then Print "range"
    If (choice < flags) = (flags < 4) Then Print "grouped comparisons"
    If (choice < flags) < 4 Then Print "intentional comparison result"
    If (choice + flags) < 4 Then Print "grouped operand"
End Sub

Sub UnreachableCaseMistakes(ByVal choice As Integer)
    Select Case choice
    Case 1
        Print "first case"
    Case 1 ' EXPECT: FBL-CASE-003
        Print "duplicate case"
    Case Else
        Print "other"
    End Select

    Select Case choice
    Case 2 To 5
        Print "broad case"
    Case 3 ' EXPECT: FBL-CASE-006
        Print "covered case"
    Case Else
        Print "other"
    End Select
End Sub

Sub CaseMistakes(ByVal choice As Integer)
    Const FLAG_READ As Integer = 1
    Const FLAG_WRITE As Integer = 2
    Select Case choice
    Case 2 Or 3 ' EXPECT: FBL-CASE-009
        Print "bad"
    Case 4 Or 5 Or 6 ' EXPECT: FBL-CASE-009
        Print "bad"
    Case 7, 8 ' EXPECT: FBL-CASE-003
        Print "alternatives"
    Case (8 Or 16)
        Print "intentional combined value"
    Case FLAG_READ Or FLAG_WRITE ' EXPECT: FBL-CASE-003
        Print "named bit flags"
    Case Else
        Print "other"
    End Select
End Sub

Sub ArrayLoopMistakes()
    Dim entries(0 To 3) As Integer
    For i As Integer = 0 To 4
        Print entries(i) ' EXPECT: FBL-ARR-013
    Next i
    For i As Integer = LBound(entries) To UBound(entries)
        Print entries(i + 1) ' EXPECT: FBL-ARR-013
    Next i
    For i As Integer = 3 To 0 Step -1
        Print entries(i - 1) ' EXPECT: FBL-ARR-013
    Next i
    For i As Integer = 0 To 4 Step 3
        Print entries(i)
    Next i
    For i As Integer = 0 To 4
        If i < 4 Then Print entries(i)
    Next i
    For i As Integer = 0 To 4
        i = 1 ' EXPECT: FBL-LOOP-004
        Print entries(i)
    Next i
    For i As Integer = 4 To 0
        Print entries(i)
    Next i
    For i As Integer = 0 To 3
        For j As Integer = 0 To 3
            Print entries(i), entries(j)
        Next j
    Next i
End Sub

Sub BadFreeFileSequence()
    Dim As Integer firstHandle, secondHandle
    firstHandle = FreeFile
    ' Blank lines and comments do not reserve the first file number.
    secondHandle = FreeFile() ' EXPECT: FBL-IO-017
    Open "first.txt" For Input As #firstHandle
    Open "second.txt" For Input As #secondHandle
    Close #firstHandle, #secondHandle
End Sub

Sub BadFreeFileInitializers()
    Dim As Integer firstHandle = FreeFile
    Dim secondHandle As Integer = FreeFile ' EXPECT: FBL-IO-017
    Print firstHandle, secondHandle
End Sub

Sub SafeFreeFileSequence()
    Dim As Integer firstHandle, secondHandle
    firstHandle = FreeFile
    Open "first.txt" For Input As #firstHandle
    secondHandle = FreeFile
    Open "second.txt" For Input As #secondHandle
    Close #firstHandle, #secondHandle
    firstHandle = FreeFile
    firstHandle = FreeFile
End Sub

Sub SuppressedExamples(ByVal choice As Integer)
    ' Intentionally retained as a migration teaching example. fblint: disable-next-line FBL-BOOL-011
    If choice = 1 Or 2 Then Print "example"
    Select Case choice
    Case 2 Or 3 ' fblint: disable-line FBL-CASE-009
        Print "example"
    End Select
End Sub

' end of test_recurring_logic.bas
