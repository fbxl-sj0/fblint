' Project: fb-linter regression tests
' File: test_enum_cast_inputs.bas
' Purpose: Exercise native enum cast membership independently of source parsing.
' Responsibilities: Folded values, aliases, nested casts and quiet controls.
' This file intentionally does NOT claim unnamed enum values are invalid FB.

#Lang "fb"
#Include "test_enum_cast_inputs.bi"

Type StateAlias As CastInputs.State
Const NamedGap As LongInt = 9
Const As CastInputs.State AlreadyUnnamed = 8
Dim As CastInputs.State FromConstant = AlreadyUnnamed
Dim As CastInputs.State RawValue = 7
Dim As CastInputs.State Folded = Cast(CastInputs.State, 2 * 3) ' EXPECT: 1
Dim As CastInputs.State Named = Cast(CastInputs.State, NamedGap) ' EXPECT: 1
Dim As StateAlias AliasValue = Cast(StateAlias, &H9) ' EXPECT: 1
Dim As TypeOf(CastInputs.State.Failed) QueryType = Cast(TypeOf(CastInputs.State.Failed), 7) ' EXPECT: 1
Dim As CastInputs.State Negative = Cast(CastInputs.State, -9) ' EXPECT: 1
Dim As CastInputs.State ZeroValue = Cast(CastInputs.State, 0) ' EXPECT: 1
Dim As CastInputs.State Nested = Cast(CastInputs.State, Cast(CastInputs.State, 7)) ' EXPECT: 1,2
Dim As LongInt Widened = CLngInt(Cast(CastInputs.State, 12)) ' EXPECT: 1
Dim As CastInputs.State Grouped = (Cast(CastInputs.State, 11)) ' EXPECT: 1
Dim As CastInputs.State Continued = Cast( _ ' EXPECT: 1
    CastInputs.State, _
    13)
Dim As CastInputs.State Narrowed = Cast(CastInputs.State, &H100000005LL) ' EXPECT: 1
Dim As CastInputs.State WrappedMember = Cast(CastInputs.State, CLng(&H100000004LL))
Dim As CastInputs.State ConstQualified = Cast(Const CastInputs.State, 17) ' EXPECT: 1
Dim As CastInputs.State FirstOnLine = Cast(CastInputs.State, 15), SecondOnLine = Cast(CastInputs.State, 16) ' EXPECT: 1,2
Dim As Integer Ordinary = Cast(Integer, 9)
Dim As LongInt UnknownValue = 7
Dim As CastInputs.State Unknown = Cast(CastInputs.State, UnknownValue)
Dim As CastInputs.State KnownMember = Cast(CastInputs.State, 4)
Dim As CastInputs.Mask Combined = Cast(CastInputs.Mask, 3)
Dim As CastInputs.State Ptr PointerCast = CPtr(CastInputs.State Ptr, 0)
#define Generated Cast(CastInputs.State, 19)
Dim As CastInputs.State GeneratedValue = Generated
Dim As CastInputs.State MacroArgument = Cast(CastInputs.State, GapMacro)
#if 0
Dim As CastInputs.State Inactive = Cast(CastInputs.State, 20)
#endif
' fblint: disable-next-line FBL-ENUM-002
Dim As CastInputs.State Suppressed = Cast(CastInputs.State, 21) ' SUPPRESSED: 1

Print "enum-cast-values="; CLngInt(Folded); ","; CLngInt(Nested); ","; CLngInt(ZeroValue)

' end of test_enum_cast_inputs.bas
