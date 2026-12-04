' Project: fblint regression fixtures
' File: test_constant_expressions.bas
' Purpose: Exercise compiler constants in ordinary expression and test roles.
' Responsibilities: Numeric/string comparisons, nested tests and physical ranges.
' This file intentionally does NOT rely on linter evaluation of expressions.
#lang "fb"
Const As Long LimitValue = 4
Private Sub ConsumeValue(ByVal incoming As Long)
End Sub
Private Function ReadValue() As Long
    Return 1
End Function
Private Function CheckExpressions(ByVal incoming As Long) As Long
    Dim As Long resultValue
    resultValue = (1 = 1)
    resultValue = LimitValue <> 4
    resultValue = (2.0 < 3.0)
    resultValue = ($"a" = $"a")
    resultValue = (CUInt(1) > 0)
    resultValue = ((1 < 2) <> (3 > 2))
    resultValue = IIf(1 = 1, 9, incoming)
    resultValue = IIf(incoming, 1 = 1, 2 = 2)
    resultValue = (1 = 1) And incoming
    ConsumeValue 3 = 3
    If 1 + 1 = 2 Then
        resultValue += 1
    ElseIf 1 Then
        resultValue += 1
    End If
    If 0 Then
        resultValue += 1
    End If
    If $"THEN = <>" = $"THEN = <>" Then resultValue += 1
    If (LimitValue _
        = 4) Then resultValue += 1
    resultValue = (1 /' outer /' nested '/ comment '/ _
        = 1)
    resultValue = IIf(0, IIf(1, 2, incoming), 8)
    resultValue = incoming = 1
    resultValue = ReadValue() = 1
    If (1 = 1) AndAlso incoming = 2 Then resultValue += 1
    If incoming Then resultValue += 1
    Return (7 = 7)
End Function
#If 1
#Else
If 2 = 2 Then Print "inactive"
#EndIf
#define FIXED_TEST (1 = 1)
If FIXED_TEST Then ConsumeValue 1
CheckExpressions 2
' end of test_constant_expressions.bas
