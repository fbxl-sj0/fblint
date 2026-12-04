' Project: fb-linter regression tests
' File: test_enum_declarations.bas
' Purpose: Exercise native enum members, initializer patterns and exact values.
' Responsibilities: Macros, namespaces, aliases, nested types and quiet patterns.
' This file intentionally does NOT infer enum runtime ranges or execute loops.
#Lang "fb"
Const SeedValue As Long = 4
Private Enum MixedState Explicit ' EXPECT: FBL-ENUM-001@Private
    First = SeedValue - 7
    Second
    Third = First ' EXPECT: FBL-ENUM-003@Third
    Fourth ' EXPECT: FBL-ENUM-003@Fourth
End Enum
Const OrdinaryAlias As MixedState = MixedState.First
Type StateAlias As MixedState
Const TypedAlias As StateAlias = Cast(StateAlias, 99)
Enum AllImplicit Explicit
    First
    Second
End Enum
Enum FirstExplicit Explicit
    First = 3
    Second
    Third
End Enum
Public Enum AllExplicit Explicit
    First = 3
    Second = 9
End Enum
Extern "C"
    Enum ExternalState ' EXPECT: FBL-ENUM-001@Enum
        ExternalFirst = 3
        ExternalAlias = 3 ' EXPECT: FBL-ENUM-003@ExternalAlias
        ExternalNext
    End Enum
    Const ExternalConstant As ExternalState = ExternalFirst
End Extern
Enum ' EXPECT: FBL-ENUM-001@Enum
    AnonymousFirst = 6
    AnonymousAlias = 6 ' EXPECT: FBL-ENUM-003@AnonymousAlias
    AnonymousNext
End Enum
Type NestedOwner
    Enum InnerState Explicit ' EXPECT: FBL-ENUM-001@Enum
        First = -8
        Second
        Third = First ' EXPECT: FBL-ENUM-003@Third
    End Enum
    Value As InnerState
End Type
Enum CommaState Explicit ' EXPECT: FBL-ENUM-001@Enum
    First = 3, Second, Third = 4, Fourth ' EXPECT: FBL-ENUM-003@Third
End Enum
#Macro DECLARE_STATES()
Private Enum MacroState Explicit
    First = 3
    Second
    Third = First
End Enum
#EndMacro
DECLARE_STATES() ' EXPECT: FBL-ENUM-001@DECLARE_STATES FBL-ENUM-003@DECLARE_STATES
#Include "test_enum_declarations.bi"
#If 0
Enum InactiveState
    First = 1
    Second
    Third = 1
End Enum
#EndIf
Private Enum SuppressedState Explicit ' fblint: disable-line FBL-ENUM-001 REASON: Preserve a reviewed style. SUPPRESSED: FBL-ENUM-001@Private
    First = 1
    Second
    Third = First ' fblint: disable-line FBL-ENUM-003 REASON: Preserve a reviewed alias. SUPPRESSED: FBL-ENUM-003@Third
End Enum
' end of test_enum_declarations.bas
