' Project: fb-linter regression tests
' File: test_enum_semantic.bi
' Purpose: Define compiler-resolved enum values and aliases for enum checks.
' Responsibilities: Computed values, duplicates, flags and qualified types.
' This file intentionally does NOT contain executable code or guessed values.

#Pragma Once

Namespace EnumTests
    Const SeedValue As Integer = 10
    #define EnumSeed (SeedValue * 2)

    Enum State Explicit
        Failed = -3
        Pending = -2
        Complete = &H4
    End Enum

    Enum ComputedState Explicit
        Initial = EnumSeed + 1
        Following
        FinalValue = (SeedValue Shl 2) + 1
    End Enum

    Enum DuplicateState Explicit
        FirstValue = &H10
        SecondValue = 2 * 8 ' EXPECT: FBL-ENUM-003@SecondValue
        ThirdValue = FirstValue ' EXPECT: FBL-ENUM-003@ThirdValue
        NextValue
        FourthValue = NextValue ' EXPECT: FBL-ENUM-003@FourthValue
    End Enum

    Enum Mask Explicit
        EmptyMask = 0
        ReadMask = 1
        WriteMask = 2
        ExecuteMask = 4
    End Enum

    Enum ZeroState Explicit
        IdleState = 0
        BusyState = 3
    End Enum

    Type StateAlias As State
    Type ComputedAlias As ComputedState

    Type Holder
        Current As State ' EXPECT: FBL-ENUM-004@Current
        Stable As State = State.Complete
    End Type

    Type ConstructedHolder
        Current As State
        Declare Constructor()
    End Type

    Type Nested
        Enum InnerState Explicit
            LowState = -10
            HighState = 10
        End Enum
        Value As InnerState
    End Type

    Enum
        AnonymousFirst = 6
        AnonymousAlias = 3 * 2 ' EXPECT: FBL-ENUM-003@AnonymousAlias
        AnonymousFollowing
    End Enum

    Enum WideState Explicit
        WideFirst = &H100000002LL
        WideNext
        WideFinal = &H100000008LL
    End Enum

    Enum SuppressedDuplicate Explicit
        OriginalValue = 6
        AliasValue = OriginalValue ' fblint: disable-line FBL-ENUM-003 REASON: Preserve the public alias. SUPPRESSED: FBL-ENUM-003@AliasValue
    End Enum

    ' Non-EXPLICIT enums in EXTERN place members in the surrounding namespace.
    ' The compiler's subtype, not lexical ownership, identifies these members.
    Extern "C"
        Enum ExternalState
            ExternalFirst = 6
            ExternalAlias = 2 * 3 ' EXPECT: FBL-ENUM-003@ExternalAlias
            ExternalNext
        End Enum
    End Extern
    Const As ExternalState ExternalConstant = Cast(ExternalState, 8) ' EXPECT: FBL-ENUM-002@Cast
End Namespace

' end of test_enum_semantic.bi
