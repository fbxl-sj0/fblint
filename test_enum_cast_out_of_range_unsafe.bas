/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_enum_cast_out_of_range_unsafe.bas

    Purpose:

        Verify that opt-in enum cast analysis reports direct integer values
        that do not correspond to compiler-resolved enumerators.

    Responsibilities:

        - check values below, between, and above sparse enumerators
        - keep each declared negative and positive enumerator value safe

    This file intentionally does NOT contain:

        - flag enums
        - computed enumerator values
'/

#lang "fb"

Enum SparseResult
    Failure = -3
    Pending = -2
    Complete = 4
End Enum

Dim As SparseResult InvalidLow = Cast(SparseResult, -4) ' EXPECT: FBL-ENUM-002
Dim As SparseResult InvalidGap = Cast(SparseResult, 0) ' EXPECT: FBL-ENUM-002
Dim As SparseResult InvalidHigh = Cast(SparseResult, 5) ' EXPECT: FBL-ENUM-002

Dim As SparseResult ValidFailure = Cast(SparseResult, -3)
Dim As SparseResult ValidPending = Cast(SparseResult, -2)
Dim As SparseResult ValidComplete = Cast(SparseResult, 4)

/' end of test_enum_cast_out_of_range_unsafe.bas '/
