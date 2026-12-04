' Project: fb-linter Select Case fixtures
' File: test_case_widths.bas
' Purpose: Preserve exact 64-bit bounds and per-comparison signedness.
' Responsibilities: Adjacent large integers, signed minima and unsigned wrapping.
' This file intentionally does NOT approximate integral values as Double.
#Lang "fb"
Const As LongInt SignedMinimum = (-9223372036854775807LL - 1LL)
Const As ULongInt UnsignedMaximum = &HFFFFFFFFFFFFFFFFULL
Dim As LongInt SignedSelector
Dim As ULongInt UnsignedSelector
Dim As Byte ByteSelector
Select Case SignedSelector
Case 9007199254740993LL
Case 9007199254740992LL
Case UnsignedMaximum
Case -1LL                           ' EXPECT: FBL-CASE-003@6
Case SignedMinimum To -1LL          ' EXPECT: FBL-CASE-004@6
Case SignedMinimum To SignedMinimum + 5LL ' EXPECT: FBL-CASE-004@6 FBL-CASE-006@6
Case 0ULL To -1LL                   ' EXPECT: FBL-CASE-004@6 FBL-CASE-006@6
Case 0
End Select
Select Case UnsignedSelector
Case UnsignedMaximum
Case -1LL                           ' EXPECT: FBL-CASE-003@6
Case 0ULL To 65535ULL
Case 65536ULL To 65535ULL            ' EXPECT: FBL-CASE-005@6
Case Is < 0                         ' EXPECT: FBL-CASE-006@11
End Select
Select Case ByteSelector
Case -128 To -1
Case 0 To 127
Case Else                           ' EXPECT: FBL-CASE-006@1
End Select
' end of test_case_widths.bas
