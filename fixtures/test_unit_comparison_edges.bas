' Project: fb-linter unit comparison policy
' File: test_unit_comparison_edges.bas
' Purpose: Separate checked unit steps from wrapping and changed-order cases.
' Responsibilities: Wide endpoints, cast chains, calls and nonnumeric controls.
' This file intentionally does NOT execute invalid pointers or subject calls.
#lang "fb"
Dim signed_comparison As LongInt
Dim unsigned_comparison As ULongInt
Dim narrow_value As Byte
Dim small_unsigned As UByte
Dim full_signed As LongInt
Dim full_unsigned As ULongInt
Dim result_value As Integer
result_value = signed_comparison >= CLngInt(narrow_value) + 1ll ' UNIT: >=,1
result_value = -1ll + CLngInt(narrow_value) >= signed_comparison ' UNIT: >=,1
result_value = unsigned_comparison >= CULngInt(small_unsigned) + 1ull ' UNIT: >=,1
result_value = signed_comparison <= CLngInt(CLng(narrow_value)) - 1ll ' UNIT: <=,1
result_value = signed_comparison <= CByte(10) - 1 ' UNIT: <=,1
result_value = signed_comparison >= 9223372036854775806ll + 1ll ' UNIT: >=,1
result_value = -9223372036854775807ll - 1ll >= signed_comparison ' UNIT: >=,1
result_value = unsigned_comparison >= 18446744073709551614ull + 1ull ' UNIT: >=,1
result_value = full_signed + 1ll <= signed_comparison
result_value = signed_comparison <= full_signed - 1ll
result_value = full_unsigned + 1ull <= unsigned_comparison
result_value = unsigned_comparison <= full_unsigned - 1ull
result_value = -1ll + CULngInt(5) >= unsigned_comparison
result_value = unsigned_comparison <= CULngInt(small_unsigned) - 1ull
result_value = unsigned_comparison >= narrow_value + 1ll
Declare Function fetch_reading() As Byte
result_value = fetch_reading() + 1ll <= signed_comparison ' UNIT: <=,1
Type UnitRecord
    value As Long
End Type
Declare Operator +(ByRef left_value As UnitRecord, ByVal right_value As Integer) As UnitRecord
Declare Operator <=(ByRef left_value As UnitRecord, ByRef right_value As UnitRecord) As Integer
Dim first_record As UnitRecord, second_record As UnitRecord
result_value = first_record + 1 <= second_record
Dim first_ptr As Byte Ptr, second_ptr As Byte Ptr
result_value = first_ptr + 1 <= second_ptr
' end of test_unit_comparison_edges.bas
