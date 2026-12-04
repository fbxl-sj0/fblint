' Project: fb-linter regression tests
' File: test_enum_semantic_legacy.bas
' Purpose: Keep compiler-backed enum checks valid in a compatible dialect.
' Responsibilities: Computed member values, defaults and implicit truth values.
' This file intentionally does NOT modernize the source dialect.

#Lang "deprecated"
Const SeedValue As Integer = 3
Enum LegacyState
    LegacyFirst = SeedValue * 2
    LegacyNext
    LegacyLast = LegacyFirst ' EXPECT: FBL-ENUM-003@LegacyLast
End Enum
Dim LegacyGap As LegacyState = Cast(LegacyState, 8) ' EXPECT: FBL-ENUM-002@Cast
Dim LegacyDefault As LegacyState ' EXPECT: FBL-ENUM-004@LegacyDefault
Dim LegacyCurrent As LegacyState = LegacyNext
Dim LegacyTruth As Boolean = LegacyCurrent ' EXPECT: FBL-ENUM-005@LegacyCurrent

' end of test_enum_semantic_legacy.bas
