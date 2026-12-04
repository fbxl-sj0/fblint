/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_double_parentheses_semantics.bas

    Purpose:

        Exercise redundant expression parentheses without changing FreeBASIC
        BYREF argument behavior.

    Responsibilities:

        - pass a parenthesized variable to a BYREF parameter
        - exercise nested grouping and complete If/ElseIf conditions
        - keep partial conditions, macros, and inactive code quiet

    This file intentionally does NOT contain:

        - assembly expressions
'/

#lang "fb"

#define ParenthesizedValue(source_value) ((source_value))

Sub IncrementValue(ByRef targetValue As Integer)
    targetValue += 1
End Sub

Sub IncrementPair(ByRef firstValue As Integer, _
    ByRef secondValue As Integer)
    firstValue += 1
    secondValue += 1
End Sub

Dim value As Integer = 4

IncrementValue((value)) ' EXPECT: FBL-STYLE-001
If value <> 5 Then End 1
If (value = 5) Then Print "condition" ' EXPECT: FBL-STYLE-001
If (value = 5) OrElse value = 7 Then Print "part of condition"
If value = 4 Then
    Print "first branch"
ElseIf (value = 5) Then ' EXPECT: FBL-STYLE-001
    Print "else-if branch"
End If

Print ((value + 1)) ' EXPECT: FBL-STYLE-001
Print ((value + 1)) + ((value + 2)) ' EXPECT: FBL-STYLE-001 x2
IncrementPair((value), value)
If value <> 7 Then End 1

Print "((value + 1))"
Print (value + 1)
Print value + 1
Print ParenthesizedValue(value)

#if 1
Print ((value + 3))
#endif

' end of test_double_parentheses_semantics.bas
