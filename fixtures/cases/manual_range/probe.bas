' Project: fb-linter manual range qualification
' File: probe.bas
' Purpose: Exercise ordinary and table CASE integer alternatives.
' Responsibilities: Named/folded constants, ranges and exact selector types.
' This file intentionally does NOT implement an analysis rule.
#Lang "fb"
Const firstValue As Integer = -1
Enum ChoiceValue
    choiceFirst = 2
    choiceSecond
    choiceThird
End Enum
Sub CheckRanges(ByVal selectedValue As Integer, ByVal enumValue As ChoiceValue)
    Select Case selectedValue
    Case firstValue, 0, (1 + 0) ' expected range
        Print 1
    Case 4, 5 To 7 ' expected range
        Print 2
    Case 10, 12, 14
        Print 3
    End Select
    Select Case As Const selectedValue
    Case -3, -2, -1 ' expected range
        Print 4
    Case 10 To 100, 101 ' expected range
        Print 5
    End Select
    Select Case enumValue
    Case choiceFirst, choiceSecond, choiceThird ' expected range
        Print 6
    End Select
    Select Case selectedValue
    Case Cast(Integer<128>, -1), 0, Cast(UInteger<128>, 1) ' expected range
        Print 8
    Case Cast(Integer<128>, 4) To 6, 7 ' expected range
        Print 9
    End Select
End Sub
Sub CheckWide(ByVal wideValue As Integer<128>)
    Select Case wideValue
    Case Cast(Integer<128>, 10), Cast(Integer<128>, 11), Cast(Integer<128>, 12) ' expected range
        Print 7
    End Select
End Sub
CheckRanges 0, choiceFirst
CheckWide 10
' end of probe.bas
