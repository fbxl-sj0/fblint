' Project: fb-linter regression tests
' File: test_conversion_policy.bas
' Purpose: Check numeric value-loss policy under native runtime checks.
' Responsibilities: Independent type matrix, integer bounds and IEEE values.
' This file intentionally does NOT use semantic exports as its expected oracle.

#lang "fb"
#Include Once "../../src/fb_linter_conversion_policy.bi"

' The test driver is single-threaded. Its counter owns test accounting only.
Dim Shared As Integer CaseCount

Sub CheckResult(ByRef CaseName As Const String, ByVal Actual As Integer, ByVal Expected As Integer)
    CaseCount += 1
    If Actual = Expected Then Exit Sub
    Print "FAIL "; CaseName; ": got "; Actual; " expected "; Expected
    End 1
End Sub

Sub CheckValue(ByRef ValueKind As Const String, ByRef ValueText As Const String, _
    ByRef TargetType As Const ConversionNumericType, ByVal Expected As Integer)
    CheckResult ValueKind + ":" + ValueText + ":" + Str(TargetType.BitWidth), _
        ConversionValueFits(ValueKind, ValueText, TargetType), Expected
End Sub

' Hexadecimal flags are independently tabulated for Byte, UByte, Short,
' UShort, Long, ULong, LongInt, ULongInt, Single and Double, in that order.
' 1=range, 2=sign, 4=precision, 8=fractional value. These rows are not
' calculated by the policy function under test.
Dim As Const String ExpectedRows(0 To 9) = { _
    "0202020200", "1000000000", "1302020200", "1110000000", _
    "1313020240", "1111100040", "1313130244", "1111111044", _
    "9B9B9B9B00", "9B9B9B9B50" }
Dim NumericTypes(0 To 9) As ConversionNumericType
For TypeIndex As Integer = 0 To 7
    NumericTypes(TypeIndex).BitWidth = 8 Shl (TypeIndex \ 2)
    NumericTypes(TypeIndex).IsSigned = ((TypeIndex Mod 2) = 0)
Next TypeIndex
NumericTypes(8).IsFloating = -1
NumericTypes(8).BitWidth = 32
NumericTypes(9).IsFloating = -1
NumericTypes(9).BitWidth = 64
For SourceIndex As Integer = 0 To 9
    For TargetIndex As Integer = 0 To 9
        Dim As String CaseName = "type " + Str(SourceIndex) + " to " + Str(TargetIndex)
        Dim As Integer ExpectedFlags = InStr("0123456789ABCDEF", Mid(ExpectedRows(SourceIndex), TargetIndex + 1, 1)) - 1
        CheckResult CaseName, ConversionTypeLoss(NumericTypes(SourceIndex), NumericTypes(TargetIndex)), ExpectedFlags
    Next TargetIndex
Next SourceIndex

Dim BooleanType As ConversionNumericType = (-1, -1, -1, 8)
BooleanType.IsFloating = 0
For TargetIndex As Integer = 0 To 9
    Dim As Integer ExpectedFlags
    If TargetIndex < 8 AndAlso (TargetIndex Mod 2) <> 0 Then ExpectedFlags = CONVERSION_LOSS_SIGN
    CheckResult "Boolean source", ConversionTypeLoss(BooleanType, NumericTypes(TargetIndex)), ExpectedFlags
    CheckResult "Boolean target", ConversionTypeLoss(NumericTypes(TargetIndex), BooleanType), 0
Next TargetIndex

Dim UnknownType As ConversionNumericType
CheckResult "missing type width", ConversionTypeLoss(UnknownType, NumericTypes(0)), 0
UnknownType.BitWidth = 256
CheckResult "unsupported width", ConversionTypeLoss(NumericTypes(0), UnknownType), 0
UnknownType.BitWidth = 8
UnknownType.IsFloating = -1
CheckResult "unsupported float width", ConversionTypeLoss(UnknownType, NumericTypes(0)), 0

CheckValue "signed", "-128", NumericTypes(0), -1
CheckValue "signed", "-129", NumericTypes(0), 0
CheckValue "signed", "127", NumericTypes(0), -1
CheckValue "signed", "128", NumericTypes(0), 0
CheckValue "signed", "-1", NumericTypes(1), 0
CheckValue "unsigned", "255", NumericTypes(1), -1
CheckValue "unsigned", "256", NumericTypes(1), 0
CheckValue "signed", "-32768", NumericTypes(2), -1
CheckValue "signed", "-32769", NumericTypes(2), 0
CheckValue "signed", "2147483647", NumericTypes(4), -1
CheckValue "unsigned", "2147483648", NumericTypes(4), 0
CheckValue "unsigned", "4294967295", NumericTypes(5), -1
CheckValue "unsigned", "4294967296", NumericTypes(5), 0
CheckValue "signed", "-9223372036854775808", NumericTypes(6), -1
CheckValue "unsigned", "9223372036854775808", NumericTypes(6), 0
CheckValue "unsigned", "18446744073709551615", NumericTypes(7), -1
CheckValue "unsigned", "18446744073709551616", NumericTypes(7), 0
CheckValue "signed", "9223372036854775808", NumericTypes(7), 0
CheckValue "unsigned", "-0", NumericTypes(7), 0
CheckValue "signed", "-9223372036854775809", NumericTypes(6), 0
CheckValue "signed", "", NumericTypes(7), 0
CheckValue "signed", "+1", NumericTypes(7), 0
CheckValue "signed", "1x", NumericTypes(7), 0
CheckValue "signed", " 1", NumericTypes(7), 0
CheckValue "other", "1", NumericTypes(7), 0
CheckValue "unsigned", "16777216", NumericTypes(8), -1
CheckValue "unsigned", "16777217", NumericTypes(8), 0
CheckValue "unsigned", "16777218", NumericTypes(8), -1
CheckValue "unsigned", "9007199254740992", NumericTypes(9), -1
CheckValue "unsigned", "9007199254740993", NumericTypes(9), 0
CheckValue "unsigned", "9007199254740994", NumericTypes(9), -1
CheckValue "signed", "-9223372036854775808", NumericTypes(8), -1
CheckValue "unsigned", "18446744073709551615", NumericTypes(9), 0

CheckValue "float64-bits", "0x3FF0000000000000", NumericTypes(0), -1
CheckValue "float64-bits", "0x4004000000000000", NumericTypes(0), 0
CheckValue "float64-bits", "0xC060000000000000", NumericTypes(0), -1
CheckValue "float64-bits", "0x4060000000000000", NumericTypes(0), 0
CheckValue "float64-bits", "0x8000000000000000", NumericTypes(1), -1
CheckValue "float64-bits", "0xC3E0000000000000", NumericTypes(6), -1
CheckValue "float64-bits", "0x43E0000000000000", NumericTypes(6), 0
CheckValue "float64-bits", "0x43DFFFFFFFFFFFFF", NumericTypes(6), -1
CheckValue "float64-bits", "0x43EFFFFFFFFFFFFF", NumericTypes(7), -1
CheckValue "float64-bits", "0x43F0000000000000", NumericTypes(7), 0
CheckValue "float64-bits", "0x3FB999999999999A", NumericTypes(8), 0
CheckValue "float64-bits", "0x3FB99999A0000000", NumericTypes(8), -1
CheckValue "float64-bits", "0x36A0000000000000", NumericTypes(8), -1
CheckValue "float64-bits", "0x3690000000000000", NumericTypes(8), 0
CheckValue "float64-bits", "0x47EFFFFFE0000000", NumericTypes(8), -1
CheckValue "float64-bits", "0x47F0000000000000", NumericTypes(8), 0
CheckValue "float64-bits", "0x7FF0000000000000", NumericTypes(8), -1
CheckValue "float64-bits", "0xFFF0000000000000", NumericTypes(8), -1
CheckValue "float64-bits", "0x7FF8000000000000", NumericTypes(8), 0
CheckValue "float64-bits", "0x7FF0000000000000", NumericTypes(6), 0
CheckValue "float64-bits", "0x7FF8000000000000", NumericTypes(6), 0
CheckValue "float64-bits", "0x0", NumericTypes(8), 0
CheckValue "float64-bits", "0xGG00000000000000", NumericTypes(8), 0

' Wide storage does not make the helper's magnitude decoder wider. These
' controls distinguish target capacity, source-domain loss and decoder limits.
Dim WideSigned As ConversionNumericType, WideUnsigned As ConversionNumericType
WideSigned.BitWidth = 128: WideSigned.IsSigned = -1
WideUnsigned.BitWidth = 128
CheckResult "wide signed requires opt-in", ConversionTypeValid(WideSigned), 0
CheckResult "wide signed allowed", ConversionTypeValid(WideSigned, -1), -1
CheckResult "wide unsigned requires opt-in", ConversionTypeValid(WideUnsigned), 0
CheckResult "wide unsigned allowed", ConversionTypeValid(WideUnsigned, -1), -1
CheckResult "signed byte to signed wide", ConversionTypeLoss(NumericTypes(0), WideSigned), 0
CheckResult "signed byte to unsigned wide", ConversionTypeLoss(NumericTypes(0), WideUnsigned), 2
CheckResult "unsigned byte to signed wide", ConversionTypeLoss(NumericTypes(1), WideSigned), 0
CheckResult "unsigned wide to signed wide", ConversionTypeLoss(WideUnsigned, WideSigned), 1
CheckResult "signed wide to signed 64", ConversionTypeLoss(WideSigned, NumericTypes(6)), 1
CheckResult "signed wide to Double", ConversionTypeLoss(WideSigned, NumericTypes(9)), 4
CheckValue "signed", "-9223372036854775808", WideSigned, -1
CheckValue "unsigned", "18446744073709551615", WideSigned, -1
CheckValue "signed", "-1", WideUnsigned, 0
' Exact powers of two: the signs and exclusive upper bounds are independent
' IEEE binary64 encodings of 2^127 and 2^128, respectively.
CheckValue "float64-bits", "0x47E0000000000000", WideSigned, 0
CheckValue "float64-bits", "0xC7E0000000000000", WideSigned, -1
CheckValue "float64-bits", "0x47F0000000000000", WideUnsigned, 0
CheckValue "float64-bits", "0x47E0000000000000", WideUnsigned, -1
CheckValue "unsigned", "18446744073709551616", WideUnsigned, 0

Print "Conversion policy checks passed: "; LTrim(Str(CaseCount)); " cases."
End 0
' end of test_conversion_policy.bas
