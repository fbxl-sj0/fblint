'
' Project: fb-linter semantic regression fixtures
' ----------------------------------------------
'
' File: test_mixed_sign_comparison_semantic.bas
'
' Purpose:
'
'     Verify that FBL-NUM-004 reports only supported compiler-confirmed
'     mixed-sign comparisons between direct variable operands.
'
' Responsibilities:
'
'     - cover target-sized and fixed-width signed/unsigned type pairs
'     - keep promoted small integers, constants, and unrelated expressions quiet
'
' This file intentionally does NOT contain:
'
'     - comparisons involving casts, members, arrays, or user operators
'     - QB dialect cases, which the current check deliberately excludes
'
#lang "fb"

Private Sub CheckMixedSignComparisons()
    ' FB-LINTER: DISABLE-NEXT-LINE FBL423 REASON: Long widths are explicit inputs to the cross-target comparison test.
    Dim As Long SignedLong
    ' FB-LINTER: DISABLE-NEXT-LINE FBL423 REASON: Long widths are explicit inputs to the cross-target comparison test.
    Dim As ULong UnsignedLong
    ' FB-LINTER: DISABLE-NEXT-LINE FBL423 REASON: LongInt widths are explicit inputs to the cross-target comparison test.
    Dim As LongInt SignedLongInt
    ' FB-LINTER: DISABLE-NEXT-LINE FBL423 REASON: LongInt widths are explicit inputs to the cross-target comparison test.
    Dim As ULongInt UnsignedLongInt
    Dim As Integer SignedInteger
    Dim As UInteger UnsignedInteger
    Dim As Byte SmallSigned
    Dim As UByte SmallUnsigned
    ' FB-LINTER: DISABLE-NEXT-LINE FBL423 REASON: LongInt width is explicit input to the cross-target comparison test.
    Dim As LongInt WideSigned
    Dim As UByte NarrowUnsigned
    ' FB-LINTER: DISABLE-NEXT-LINE FBL423 REASON: Long widths are explicit inputs to the cross-target comparison test.
    Dim As Long SameSignedA
    ' FB-LINTER: DISABLE-NEXT-LINE FBL423 REASON: Long widths are explicit inputs to the cross-target comparison test.
    Dim As Long SameSignedB
    Const SignedConstant As Long = 1

    If SignedLong < UnsignedLong Then Print "mixed Long comparison" ' EXPECT: FBL-NUM-004
    If SignedLongInt <> UnsignedLongInt Then Print "mixed LongInt comparison" ' EXPECT: FBL-NUM-004 EXPECT-LINUX: FBL-NUM-004
    If SignedInteger >= UnsignedInteger Then Print "mixed Integer comparison" ' EXPECT: FBL-NUM-004 EXPECT-LINUX: FBL-NUM-004
    If SignedLong < UnsignedInteger Then Print "mixed fixed/native comparison" ' EXPECT: FBL-NUM-004 EXPECT-LINUX: FBL-NUM-004
    If SmallSigned < UnsignedInteger Then Print "promoted signed/native comparison" ' EXPECT: FBL-NUM-004 EXPECT-LINUX: FBL-NUM-004
    If SmallSigned < UnsignedLongInt Then Print "promoted signed/fixed comparison" ' EXPECT: FBL-NUM-004 EXPECT-LINUX: FBL-NUM-004
    If SignedInteger < UnsignedLongInt Then Print "native signed/fixed comparison" ' EXPECT: FBL-NUM-004 EXPECT-LINUX: FBL-NUM-004
    If SmallSigned < UnsignedLong Then Print "target-width-dependent comparison" ' EXPECT: FBL-NUM-004

    If SmallSigned < SmallUnsigned Then Print "small integers promote safely"
    If WideSigned < NarrowUnsigned Then Print "signed type represents UByte"
    If SignedLongInt < UnsignedLong Then Print "signed LongInt represents ULong"
    If SignedLongInt < UnsignedInteger Then Print "target-width-dependent signed comparison" ' EXPECT-LINUX: FBL-NUM-004
    If SameSignedA = SameSignedB Then Print "matching signed types"
    If SignedConstant < UnsignedInteger Then Print "constant is not a variable"
End Sub

CheckMixedSignComparisons()

' end of test_mixed_sign_comparison_semantic.bas
