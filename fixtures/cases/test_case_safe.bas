' Project: fb-linter Select Case fixtures
' File: test_case_safe.bas
' Purpose: Reject the old name, stripped-string and adjacent-range guesses.
' Responsibilities: Dynamic bounds, arrays, skipped calls and expanded constants.
' This file intentionally does NOT advertise runtime variables as constants.
#Lang "fb"
Dim Shared As Integer MutableSelector
Function ChangeSelector() As Integer
    MutableSelector = 5
    Return 999
End Function
Dim As Integer Overlap, OtherState, WideInteger, LowerValue, UpperValue
Dim As Integer Values(0 To 1)
Dim As String TextValue
Select Case MutableSelector
Case 5
Case ChangeSelector()
Case 5
End Select
Select Case OtherState
Case Overlap
Case Values(0)
Case LowerValue To UpperValue
Case LowerValue To -1
Case 100 To 200
Case 99
Case 201
End Select
Select Case TextValue
Case "\"
Case "/"
Case "A"
Case "a"
Case "A;B"
Case "B;A"
Case "C" To "D"
End Select
Select Case As Const WideInteger
Case 1
Case 2
End Select
#Define HiddenFive 5
Select Case MutableSelector
Case HiddenFive
Case 5                              ' EXPECT: FBL-CASE-003@6
End Select
Select Case MutableSelector
#If 0
Case 1
Case 1
#EndIf
Case 1
End Select
' end of test_case_safe.bas
