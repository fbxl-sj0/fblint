' Project: fb-linter unit comparison qualification
' File: test_unit_comparison_equivalence.bas
' Purpose: Execute bounded native comparisons for all narrow signed inputs.
' Responsibilities: Check every operand position while retaining selected casts.
' This file intentionally does NOT execute wrapping or pointer counterexamples.
#lang "fb"
Dim Shared comparisons_checked As LongInt
Dim Shared comparisons_failed As LongInt

Sub CheckEquivalent(ByVal original_value As Integer, ByVal strict_value As Integer)
    comparisons_checked += 1
    If original_value <> strict_value Then comparisons_failed += 1
End Sub

For source_value As Long = -128 To 127
    Dim narrow_value As Byte = CByte(source_value)
    For other_value As Long = -130 To 130
        Dim comparison_value As LongInt = other_value
        Dim converted_value As LongInt = CLngInt(narrow_value)
        CheckEquivalent comparison_value >= converted_value + 1ll, comparison_value > converted_value
        CheckEquivalent converted_value - 1ll >= comparison_value, converted_value > comparison_value
        CheckEquivalent comparison_value >= 1ll + converted_value, comparison_value > converted_value
        CheckEquivalent -1ll + converted_value >= comparison_value, converted_value > comparison_value
        CheckEquivalent converted_value + 1ll <= comparison_value, converted_value < comparison_value
        CheckEquivalent comparison_value <= converted_value - 1ll, comparison_value < converted_value
        CheckEquivalent 1ll + converted_value <= comparison_value, converted_value < comparison_value
        CheckEquivalent comparison_value <= -1ll + converted_value, comparison_value < converted_value
    Next other_value
Next source_value
For source_value As Long = 0 To 255
    Dim narrow_value As UByte = CUByte(source_value)
    For other_value As Long = 0 To 257
        Dim comparison_value As ULongInt = CULngInt(other_value)
        Dim converted_value As ULongInt = CULngInt(narrow_value)
        CheckEquivalent comparison_value >= converted_value + 1ull, comparison_value > converted_value
        CheckEquivalent converted_value + 1ull <= comparison_value, converted_value < comparison_value
    Next other_value
Next source_value
Print "UNIT_EQUIVALENCE_CHECKED="; comparisons_checked
Print "UNIT_EQUIVALENCE_FAILED="; comparisons_failed
If comparisons_failed Then End 1
' end of test_unit_comparison_equivalence.bas
