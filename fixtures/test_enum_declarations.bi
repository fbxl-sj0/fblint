' Project: fb-linter regression tests
' File: test_enum_declarations.bi
' Purpose: Retain included enum initializer and duplicate-value policies.
' Responsibilities: Exact included member sites and ordinary CONST controls.
' This file intentionally does NOT contain executable initialization.
#Pragma Once
Private Enum IncludedState Explicit ' EXPECT: FBL-ENUM-001@Private
    Initial = 9
    Following
    AliasValue = Initial ' EXPECT: FBL-ENUM-003@AliasValue
End Enum
Const OrdinaryIncludedAlias As IncludedState = IncludedState.Initial
' end of test_enum_declarations.bi
