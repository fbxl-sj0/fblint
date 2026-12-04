' Project: fb-linter Select Case fixtures
' File: test_case_fallback.bas
' Purpose: Exercise non-enum fallback policy independently of enum advice.
' Responsibilities: Numeric, string, Boolean, pointer and As Const selectors.
' This file intentionally does NOT require an unreachable Else by default.
#Lang "fb"
Enum FallbackEnum Explicit
    OnlyValue = 1
End Enum
Dim As Integer IntegerSelector
Dim As Double DoubleSelector
Dim As String StringSelector
Dim As Boolean BooleanSelector
Dim As Any Ptr PointerSelector
Dim As FallbackEnum EnumSelector
Select Case IntegerSelector          ' POLICY: FBL-CASE-012@1
Case 1
End Select
Select Case DoubleSelector           ' POLICY: FBL-CASE-012@1
Case 1
End Select
Select Case StringSelector           ' POLICY: FBL-CASE-012@1
Case "one"
End Select
Select Case BooleanSelector          ' POLICY: FBL-CASE-012@1
Case False
End Select
Select Case PointerSelector          ' POLICY: FBL-CASE-012@1
Case 0
End Select
Select Case As Const IntegerSelector ' POLICY: FBL-CASE-012@1
Case 1
End Select
Select Case EnumSelector
Case FallbackEnum.OnlyValue
End Select
Select Case IntegerSelector
Case 1
Case Else
End Select
Select Case BooleanSelector
Case False
Case Else
End Select
Select Case PointerSelector
Case 0
Case Else
End Select
' end of test_case_fallback.bas
