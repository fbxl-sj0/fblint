' Project: fb-linter upstream qualification
' File: bitwise_shift_include.bi
' Purpose: Verify physical include attribution for dynamic shift findings.
' Responsibilities: One negative and one oversized guarded count.
' This file intentionally does NOT execute the reviewed procedure.

Sub IncludedShiftCounts(ByVal count As Integer)
    Dim As ULongInt value = 1
    If count < 0 Then Print value Shl count ' EXPECT: FBL-NUM-006
    If count >= 64 Then Print value Shr count ' EXPECT: FBL-NUM-006
End Sub

' end of bitwise_shift_include.bi
