' Project: fb-linter regression tests
' File: test_enum_semantic.bas
' Purpose: Exercise compiler-defined enum checks and observable FB semantics.
' Responsibilities: Typed casts, default storage and Boolean conversions.
' This file intentionally does NOT infer runtime enum ranges from declared names.

#Lang "fb"
#Include "test_enum_semantic.bi"

Constructor EnumTests.ConstructedHolder()
    This.Current = EnumTests.State.Complete
End Constructor

Const OutsideValue As Integer = 6
Const As EnumTests.State NotAnEnumerator = Cast(EnumTests.State, 9) ' EXPECT: FBL-ENUM-002@Cast

Dim As EnumTests.State HexGap = Cast(EnumTests.State, &H3) ' EXPECT: FBL-ENUM-002@Cast
Dim As EnumTests.State ComputedGap = Cast(EnumTests.State, 2 * 3) ' EXPECT: FBL-ENUM-002@Cast
Dim As EnumTests.State NamedGap = Cast(EnumTests.State, OutsideValue) ' EXPECT: FBL-ENUM-002@Cast
Dim As EnumTests.State AliasGap = Cast(EnumTests.StateAlias, 9) ' EXPECT: FBL-ENUM-002@Cast
Dim As EnumTests.ComputedAlias IncludedGap = Cast(EnumTests.ComputedAlias, 23) ' EXPECT: FBL-ENUM-002@Cast
Dim As EnumTests.State ContinuedGap = Cast( _ ' EXPECT: FBL-ENUM-002@Cast
    EnumTests.State, _
    -1)
Dim As EnumTests.Nested.InnerState NestedGap = Cast(EnumTests.Nested.InnerState, 5) ' EXPECT: FBL-ENUM-002@Cast
Dim As EnumTests.State StoredValue = EnumTests.State.Pending
Dim As Boolean StateTruth = CBool(StoredValue) ' EXPECT: FBL-ENUM-005@CBool
Dim As Boolean CastTruth = Cast(Boolean, StoredValue) ' EXPECT: FBL-ENUM-005@Cast
Dim As Boolean AssignedTruth = StoredValue ' EXPECT: FBL-ENUM-005@StoredValue
Dim As EnumTests.State DefaultScalar ' EXPECT: FBL-ENUM-004@DefaultScalar
Dim As EnumTests.State DefaultArray(0 To 2) ' EXPECT: FBL-ENUM-004@DefaultArray
Dim As EnumTests.State PartialArray(0 To 2) = {EnumTests.State.Complete} ' EXPECT: FBL-ENUM-004@PartialArray
Dim As EnumTests.Holder DefaultHolder
Dim As EnumTests.ConstructedHolder InitializedHolder
Dim As EnumTests.State ExplicitZero = Cast(EnumTests.State, 0) ' EXPECT: FBL-ENUM-002@Cast
Dim As EnumTests.State IntentionallyUninitialized = Any
IntentionallyUninitialized = EnumTests.State.Complete

Sub LocalValues(ByVal Value As EnumTests.State)
    Dim As EnumTests.State LocalDefault ' EXPECT: FBL-ENUM-004@LocalDefault
    Static As EnumTests.State StaticDefault ' EXPECT: FBL-ENUM-004@StaticDefault
    Dim As Boolean LocalTruth = Value ' EXPECT: FBL-ENUM-005@Value
    If Value Then Print "enum-condition=truthy" ' EXPECT: FBL-ENUM-005@Value
    If Value = EnumTests.State.Pending Then Print "enum-comparison=pending"
    Print "local-default="; CLngInt(LocalDefault); ", static-default="; CLngInt(StaticDefault)
End Sub

Dim As TypeOf(EnumTests.AnonymousFirst) AnonymousGap = Cast(TypeOf(EnumTests.AnonymousFirst), 8) ' EXPECT: FBL-ENUM-002@Cast
Dim As EnumTests.WideState WideGap = Cast(EnumTests.WideState, &H100000004LL) ' EXPECT: FBL-ENUM-002@Cast
Dim As EnumTests.ExternalState ExternalGap = Cast(EnumTests.ExternalState, 8) ' EXPECT: FBL-ENUM-002@Cast
Dim As Boolean WrittenAssignment = False
WrittenAssignment = StoredValue ' EXPECT: FBL-ENUM-005@StoredValue
Dim As Boolean BooleanArray(0 To 1) = {False, False}
BooleanArray(1) = StoredValue ' EXPECT: FBL-ENUM-005@StoredValue
Dim As Integer CounterValue = 0
Do While StoredValue ' EXPECT: FBL-ENUM-005@StoredValue
    CounterValue += 1
    If CounterValue = 1 Then Exit Do
Loop
Do
    CounterValue -= 1
Loop Until StoredValue ' EXPECT: FBL-ENUM-005@StoredValue

If StoredValue Then ' EXPECT: FBL-ENUM-005@StoredValue
    CounterValue = 0
End If
If _
    StoredValue _ ' EXPECT: FBL-ENUM-005@StoredValue
    Then
    CounterValue = 0
End If
While StoredValue ' EXPECT: FBL-ENUM-005@StoredValue
    Exit While
Wend
Do Until StoredValue ' EXPECT: FBL-ENUM-005@StoredValue
    Exit Do
Loop

' fblint: disable-next-line FBL-ENUM-002
Dim As EnumTests.State SuppressedCast = Cast(EnumTests.State, 11) ' SUPPRESSED: FBL-ENUM-002@Cast
Dim As EnumTests.State SuppressedDefault ' fblint: disable-line FBL-ENUM-004 REASON: Exercise a documented zero sentinel. SUPPRESSED: FBL-ENUM-004@SuppressedDefault
Dim As Boolean SuppressedTruth = CBool(StoredValue) ' fblint: disable-line FBL-ENUM-005 REASON: Test intentional truth normalization. SUPPRESSED: FBL-ENUM-005@CBool

LocalValues StoredValue
Print "enum-size="; SizeOf(EnumTests.State)
Print "hex-gap="; CLngInt(HexGap); ", computed-gap="; CLngInt(ComputedGap)
Print "default-scalar="; CLngInt(DefaultScalar); ", default-array="; CLngInt(DefaultArray(2))
Print "partial-array="; CLngInt(PartialArray(2)); ", holder-default="; CLngInt(DefaultHolder.Current)
Print "constructed="; CLngInt(InitializedHolder.Current); ", state-truth="; CInt(StateTruth)

' end of test_enum_semantic.bas
