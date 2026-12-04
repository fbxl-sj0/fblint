' Project: fb-linter regression tests
' File: test_enum_semantic_safe.bas
' Purpose: Keep valid enum values and unrelated truth/storage uses quiet.
' Responsibilities: Runtime unknowns, flags, explicit states and ANY controls.
' This file intentionally does NOT use unsafe or unnamed explicit enum casts.

#Lang "fb"

Namespace SafeEnumTests
    Const InitialSeed As Integer = 10
    #define ValueSeed (InitialSeed * 2)
    Enum State Explicit
        NegativeState = -3
        PendingState = -2
        CompleteState = &H4
        TruthyState = -1
    End Enum
    Enum ComputedState Explicit
        InitialState = ValueSeed + 1
        FollowingState
        FinalState = (InitialSeed Shl 2) + 1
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
    Type AliasState As State
    Type Holder
        Current As State = State.CompleteState
    End Type
    Type ConstructedHolder
        Current As State
        Declare Constructor()
    End Type
End Namespace

Constructor SafeEnumTests.ConstructedHolder()
    This.Current = SafeEnumTests.State.CompleteState
End Constructor

Dim As SafeEnumTests.State ValidComputed = Cast(SafeEnumTests.State, 2 * 2)
Dim As SafeEnumTests.State ValidAlias = Cast(SafeEnumTests.AliasState, -3)
Dim As SafeEnumTests.ComputedState ValidImplicit = Cast(SafeEnumTests.ComputedState, 22)
Dim As SafeEnumTests.ComputedState ValidIncludedMacroValue = Cast(SafeEnumTests.ComputedState, 21)
Dim As SafeEnumTests.Mask CombinedMask = Cast(SafeEnumTests.Mask, 3)
Dim As SafeEnumTests.State FullyInitialized(0 To 2) = _
    {SafeEnumTests.State.NegativeState, SafeEnumTests.State.PendingState, SafeEnumTests.State.CompleteState}
Dim As SafeEnumTests.State DeliberateAny = Any
Dim As SafeEnumTests.State DeliberateUnnamedZero = 0
Dim As SafeEnumTests.ZeroState DefaultZeroState
Dim As SafeEnumTests.Holder DefaultHolder
Dim As SafeEnumTests.ConstructedHolder DefaultConstructed
Dim As SafeEnumTests.State PTR UnallocatedPointer = 0
Dim As SafeEnumTests.ZeroState DynamicStates()
Dim Shared KnownDynamicStates(Any) As SafeEnumTests.State
Dim As Integer RawRuntimeValue = 4
Dim As SafeEnumTests.State RuntimeCast = Cast(SafeEnumTests.State, RawRuntimeValue)
Dim As Boolean NamedConstantTruth = CBool(SafeEnumTests.State.TruthyState)
Dim As Boolean ExplicitComparison = CBool(RuntimeCast = SafeEnumTests.State.CompleteState)
Dim As Boolean ZeroEnumTruth = CBool(DefaultZeroState)
Dim As Boolean MaskTruth = CBool(CombinedMask And SafeEnumTests.Mask.ReadMask)
Dim As Integer OrdinaryNumber = 0
Dim As Boolean OrdinaryFlag = False
OrdinaryNumber = IIf(OrdinaryFlag, 1, 0)
OrdinaryFlag = (RuntimeCast = SafeEnumTests.State.CompleteState)
If RuntimeCast = SafeEnumTests.State.CompleteState Then Print "named-state=complete"
If (CombinedMask And SafeEnumTests.Mask.ReadMask) <> 0 Then Print "flag=read"
DeliberateAny = SafeEnumTests.State.PendingState
Print "initialized-array="; CLngInt(FullyInitialized(2)); ", initialized-holder="; CLngInt(DefaultHolder.Current)

' end of test_enum_semantic_safe.bas
