' Project: fb-linter binary spacing controls
' File: test_binary_spacing.bas
' Purpose: Original binary operators, not lookalike text or unary prefixes.
' Responsibilities: Tight/asymmetric sites and adjacent lexical trivia.
' This file intentionally does NOT execute its arithmetic.
#lang "fb"
Dim As Long left_value = 5, right_value = 2, output_value
Const _right_value = 2
output_value = left_value+right_value ' SPACING: 023 +
output_value = left_value- right_value ' SPACING: 023 -
output_value = left_value *right_value ' SPACING: 023 *
output_value = left_value/right_value ' SPACING: 023 /
output_value = left_value\right_value ' SPACING: 023 \
output_value = left_value ^right_value ' SPACING: 023 ^
output_value = left_value^ right_value ' SPACING: 023 ^
output_value = (left_value)And(right_value) ' SPACING: 024 And
output_value = (left_value)Or (right_value) ' SPACING: 024 Or
output_value = (left_value) Xor(right_value) ' SPACING: 024 Xor
output_value = (left_value)Eqv(right_value) ' SPACING: 024 Eqv
output_value = (left_value)Imp(right_value) ' SPACING: 024 Imp
output_value = (left_value)Shl(right_value) ' SPACING: 024 Shl
output_value = (left_value)Shr(right_value) ' SPACING: 024 Shr
output_value = (left_value)Mod(right_value) ' SPACING: 025 Mod
output_value = left_value ^ right_value
output_value = left_value^right_value
output_value = -left_value + +right_value
output_value = left_value * -right_value
output_value += right_value
output_value And= (left_value)Or(right_value) ' SPACING: 024 Or
output_value = left_value/' comment '/+/' comment '/right_value
output_value = left_value + _
    right_value
output_value = left_value _
    + right_value
output_value = left_value+_
    right_value ' SPACING-PREVIOUS: 023 +
output_value = left_value +_right_value ' SPACING: 023 +
Const folded_value = 1+2 ' SPACING: 023 +
Declare Function default_expression(ByVal argument As Long = 3+4) As Long ' SPACING: 023 +
Enum EnumExpressions
    EnumValue = 4+5 ' SPACING: 023 +
End Enum
#Define BINARY_EXPRESSION (left_value+right_value)
output_value = BINARY_EXPRESSION
#Define OPERAND 3
output_value = OPERAND+right_value ' SPACING: 023 +
output_value = left_value+OPERAND ' SPACING: 023 +
Dim As String literal_text = "left_value+right_value"
' left_value+right_value is a comment
/' nested /' left_value+right_value '/ comment '/
If 0 Then
    output_value = left_value+right_value ' SPACING: 023 +
End If
#If 0
    output_value = left_value+right_value
#EndIf
' end of test_binary_spacing.bas
