' Project: fb-linter regression tests
' File: test_enum_default_inputs.bas
' Purpose: Exercise exact enum default storage without declaration parsing.
' Responsibilities: Local/static/global storage, omitted elements and intent.
' This file intentionally does NOT treat explicit unnamed zero values as defaults.

#Lang "fb"
#Include "test_enum_default_inputs.bi"

Constructor DefaultInputs.Handmade()
    This.Current = DefaultInputs.State.Ready
End Constructor

Namespace DefaultInputs
    Dim Shared As State DeferredGlobal ' EXPECT: DeferredGlobal
End Namespace

Dim As DefaultInputs.State GlobalDefault ' EXPECT: GlobalDefault
Dim Shared As DefaultInputs.State SharedDefault ' EXPECT: SharedDefault
Static As DefaultInputs.State StaticDefault ' EXPECT: StaticDefault
Dim As DefaultInputs.StateAlias AliasDefault ' EXPECT: AliasDefault
Dim As DefaultInputs.State FixedDefault(0 To 2) ' EXPECT: FixedDefault
Dim As DefaultInputs.State PartialArray(0 To 2) = {DefaultInputs.State.Ready} ' EXPECT: PartialArray
Dim As DefaultInputs.State MixedDefault, MixedExplicit = 0 ' EXPECT: MixedDefault
Dim As DefaultInputs.State Continued _
    = Any
Dim As DefaultInputs.State ContinuedDefault _ ' EXPECT: ContinuedDefault
    (0 To 1)
Dim As DefaultInputs.State ExplicitZero = 0
Dim As DefaultInputs.State ExplicitCast = Cast(DefaultInputs.State, 0)
Dim As DefaultInputs.State FullArray(0 To 1) = {DefaultInputs.State.Started, DefaultInputs.State.Ready}
Dim As DefaultInputs.State FullZeroArray(0 To 1) = {0, 0}
Dim As DefaultInputs.State IntentionalAny = Any
Dim As DefaultInputs.State DynamicArray()
Dim As DefaultInputs.State Ptr PointerValue = 0
Dim As DefaultInputs.ZeroState NamedZero
Dim As DefaultInputs.Plain PlainDefault ' EXPECT: PlainDefault
Dim As DefaultInputs.Nested NestedDefault ' EXPECT: NestedDefault
Dim As DefaultInputs.Variant UnionDefault
Dim As DefaultInputs.Automatic AutomaticDefault
Dim As DefaultInputs.ExplicitField ExplicitDefault
Dim As DefaultInputs.Handmade HandmadeDefault
Var InferredExplicit = DefaultInputs.State.Ready

Sub LocalStorage(ByVal ParameterValue As DefaultInputs.State)
    Dim As DefaultInputs.State LocalDefault ' EXPECT: LocalDefault
    Static As DefaultInputs.State LocalStatic ' EXPECT: LocalStatic
    Dim As DefaultInputs.State LocalPartial(0 To 2) = {DefaultInputs.State.Ready} ' EXPECT: LocalPartial
    Dim As DefaultInputs.State LocalZeroArray(0 To 1) = {0, 0}
    Dim As DefaultInputs.State LocalFullArray(0 To 1) = {DefaultInputs.State.Started, DefaultInputs.State.Ready}
    Dim As DefaultInputs.State LocalExplicit = 0
    Static As DefaultInputs.State StaticExplicit = 0
    Dim As DefaultInputs.State LocalAny = Any
    Dim As DefaultInputs.Plain LocalPlain ' EXPECT: LocalPlain
    Dim As DefaultInputs.Variant LocalUnion
    LocalAny = DefaultInputs.State.Ready
    Print "enum-local-defaults="; CLngInt(LocalDefault); ","; CLngInt(LocalStatic); ","; CLngInt(LocalPartial(2))
    Print "enum-local-explicit="; CLngInt(LocalZeroArray(1)); ","; CLngInt(LocalFullArray(1)); ","; _
        CLngInt(LocalExplicit); ","; CLngInt(StaticExplicit); ","; CLngInt(LocalAny)
End Sub

#define GeneratedStorage Dim As DefaultInputs.State GeneratedDefault
GeneratedStorage
#define ZeroInitializer = 0
Dim As DefaultInputs.State MacroExplicit ZeroInitializer

' fblint: disable-next-line FBL-ENUM-004
Dim As DefaultInputs.State SuppressedDefault ' SUPPRESSED: SuppressedDefault

LocalStorage DefaultInputs.State.Ready
Print "enum-global-defaults="; CLngInt(GlobalDefault); ","; CLngInt(FixedDefault(2)); ","; CLngInt(PartialArray(2))
Print "enum-explicit-values="; CLngInt(ExplicitZero); ","; CLngInt(FullZeroArray(1)); ","; CLngInt(HandmadeDefault.Current)

#line 2000 "generated-defaults.bas"
Dim As DefaultInputs.State RemappedDefault
Dim As DefaultInputs.State RemappedArray(0 To 1)

' end of test_enum_default_inputs.bas
