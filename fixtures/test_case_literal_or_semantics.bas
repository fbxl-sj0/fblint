' Project: fb-linter regression tests
' File: test_case_literal_or_semantics.bas
' Purpose: Verify literal OR advice against accepted compiler CASE inputs.
' Responsibilities: Folded operations, deliberate masks, macros and clauses.
' This file intentionally does NOT execute selector or case-side effects.
#Lang "fb"

Declare Function NextCaseValue() As LongInt
Const NamedFirst As LongInt = 1
Const NamedSecond As LongInt = 2
#Define LiteralExpression 1 Or 2
#Define LiteralClause Case 1 Or 2

Sub ReviewLiteralCases(ByVal SelectorValue As LongInt)
    Select Case SelectorValue
    Case 1 Or 2 ' EXPECT: FBL-CASE-009@5
        Print SelectorValue
    Case 1 Or 2 Or 4 ' EXPECT: FBL-CASE-009@5
        Print SelectorValue
    Case -1 Or 2 ' EXPECT: FBL-CASE-009@5
        Print SelectorValue
    Case 1 Or 2, 4 ' EXPECT: FBL-CASE-009@5
        Print SelectorValue
    Case LiteralExpression ' EXPECT: FBL-CASE-009@5
        Print SelectorValue
    LiteralClause ' EXPECT: FBL-CASE-009@5
        Print SelectorValue
    Case 1 _
        Or 2 ' EXPECT-PREVIOUS: FBL-CASE-009@5
        Print SelectorValue
    Case (1 Or 2)
        Print SelectorValue
    Case (1) Or 2
        Print SelectorValue
    Case NamedFirst Or NamedSecond
        Print SelectorValue
    Case &H1 Or &H2
        Print SelectorValue
    Case 1.0 Or 2.0
        Print SelectorValue
    Case 1 Or NextCaseValue()
        Print SelectorValue
    Case SizeOf(1 Or 2)
        Print SelectorValue
    Case Is = 1 Or 2
        Print SelectorValue
    Case 1 Or 2 To 4
        Print SelectorValue
#If 0
    Case 1 Or 2
#EndIf
    Case Else
        Print SelectorValue
    End Select
End Sub

Sub ReviewConstantCases(ByVal SelectorValue As Long)
    Select Case As Const SelectorValue
    Case 1 Or 2 ' EXPECT: FBL-CASE-009@5
        Print SelectorValue
    Case 4
        Print SelectorValue
    Case Else
        Print SelectorValue
    End Select
End Sub

' end of test_case_literal_or_semantics.bas
