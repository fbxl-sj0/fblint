' Project: fb-linter native enum portability fixtures
' File: test_enum_portability.bas
' Purpose: Separate actual native enum members from unrelated large constants.
' Responsibilities: Signed boundaries, computed values, aliases and macros.
' This file intentionally does NOT claim a C enum ABI or rewrite public values.
#lang "fb"
Const LargeConstant As LongInt = 4294967296ll
#Define LargeEnumValue 4294967296ll
Enum BoundaryValues Explicit
    LowerLimit = -2147483648ll
    UpperLimit = 2147483647ll
    ZeroValue = 0
    #If Defined(__FB_64BIT__)
        OneAbove = 2147483648ll ' NONPORTABLE: OneAbove
        OneBelow = -2147483649ll ' NONPORTABLE: OneBelow
        HighBits = &H100000000ll ' NONPORTABLE: HighBits
        ComputedValue = (1ll Shl 40) ' NONPORTABLE: ComputedValue
        MacroValue = LargeEnumValue ' NONPORTABLE: MacroValue
        NamedValue = LargeConstant ' NONPORTABLE: NamedValue
        SignedMinimum = -9223372036854775808ll ' NONPORTABLE: SignedMinimum
        SignedMaximum = 9223372036854775807ll ' NONPORTABLE: SignedMaximum
        UnsignedAllBits = &HFFFFFFFFFFFFFFFFull
    #EndIf
End Enum

Enum SequentialValues
    InitialValue = 2147483647ll
    #If Defined(__FB_64BIT__)
        FollowingValue ' NONPORTABLE: FollowingValue
    #EndIf
End Enum

Namespace NestedValues
    Enum OtherValues
        OrdinaryValue = 42
        #If Defined(__FB_64BIT__)
            SeparateValue = -4294967296ll ' NONPORTABLE: SeparateValue
        #EndIf
    End Enum
End Namespace

#If Defined(__FB_64BIT__)
    Const As BoundaryValues TypedAlias = BoundaryValues.HighBits
    Enum
        AnonymousValue = 4294967296ll ' NONPORTABLE: AnonymousValue
    End Enum
    #Macro DefineEnum()
        Enum MacroValues
            ExpandedValue = 4294967296ll
        End Enum
    #EndMacro
    DefineEnum() ' NONPORTABLE: DefineEnum()
#EndIf
' end of test_enum_portability.bas
