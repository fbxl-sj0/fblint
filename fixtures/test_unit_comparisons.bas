' Project: fb-linter unit comparison policy
' File: test_unit_comparisons.bas
' Purpose: Exercise unit adjustment shapes and real integer-domain exclusions.
' Responsibilities: Both sides/directions, selected promotion and safe cast ranges.
' This file intentionally does NOT execute its expressions or exercise UB.
#lang "fb"
Dim comparison_value As Long
Dim narrow_value As Byte
Dim unsigned_value As UByte
Dim full_value As Integer
Dim floating_value As Double
Dim result_value As Integer
result_value = comparison_value >= narrow_value + 1 ' UNIT: >=,1
result_value = narrow_value - 1 >= comparison_value ' UNIT: >=,1
result_value = comparison_value >= 1 + narrow_value ' UNIT: >=,1
result_value = -1 + narrow_value >= comparison_value ' UNIT: >=,1
result_value = narrow_value + 1 <= comparison_value ' UNIT: <=,1
result_value = comparison_value <= narrow_value - 1 ' UNIT: <=,1
result_value = 1 + narrow_value <= comparison_value ' UNIT: <=,1
result_value = comparison_value <= -1 + narrow_value ' UNIT: <=,1
result_value = (CLngInt(narrow_value) + 1) <= CLngInt(comparison_value) ' UNIT: <=,1
result_value = comparison_value <= (CLng(narrow_value) + -1) ' UNIT: <=,1
result_value = comparison_value >= unsigned_value + 1 ' UNIT: >=,1
result_value = full_value + 1 <= comparison_value
result_value = comparison_value <= full_value - 1
result_value = floating_value + 1 <= floating_value
result_value = narrow_value + 2 <= comparison_value
result_value = narrow_value + 1 < comparison_value
result_value = narrow_value + 1 = comparison_value
#Define UNIT_BOUND(v,r) ((v) + 1 <= (r))
result_value = UNIT_BOUND(narrow_value,comparison_value) ' UNIT: UNIT_BOUND,1
' FB-LINTER: DISABLE-NEXT-LINE FBL-NUM-051
result_value = narrow_value + 1 <= comparison_value
' end of test_unit_comparisons.bas
