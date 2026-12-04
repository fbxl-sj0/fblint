/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_enum_cast_out_of_range_safe.bas

    Purpose:

        Keep safe, ambiguous, and likely bit-flag enum conversions outside
        the opt-in direct-literal warning subset.

    Responsibilities:

        - accept direct casts to declared values
        - avoid warnings for probable bit-flag enum combinations
        - skip enums whose member expressions are not directly resolved
        - ignore casts to non-enum and computed integer source expressions

    This file intentionally does NOT contain:

        - direct out-of-range casts to ordinary enums
'/

#lang "fb"

Enum SequentialResult
    FirstResult
    SecondResult
    ThirdResult
End Enum

Enum NegativeSequentialResult
    FirstNegative = -3
    SecondNegative
    ThirdNegative
End Enum

Enum ResultFlags
    NoFlags = 0
    ReadFlag = 1
    WriteFlag = 2
    ExecuteFlag = 4
End Enum

Enum ComputedResult
    FirstComputed = 10 + 1
    SecondComputed
End Enum

Dim As SequentialResult ValidSequential = Cast(SequentialResult, 2)
Dim As NegativeSequentialResult ValidNegativeImplicit = _
    Cast(NegativeSequentialResult, -2)
Dim As ResultFlags CombinedFlags = Cast(ResultFlags, 3)
Dim As ComputedResult UnresolvedMemberSet = Cast(ComputedResult, 12)
Dim As Integer NotAnEnum = Cast(Integer, 999)
Dim As SequentialResult ComputedSource = _
    Cast(SequentialResult, 1 + 1)

/' end of test_enum_cast_out_of_range_safe.bas '/
