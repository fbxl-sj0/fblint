' Project: fb-linter regression tests
' File: test_enum_truth_inputs.bas
' Purpose: Exercise enum values in actual native Boolean and predicate roles.
' Responsibilities: Exact sites, quiet controls, includes and observed execution.
' This file intentionally does NOT assume that declared enum states exhaust values.
#Lang "fb"
#Include "test_enum_truth_inputs.bi"

Dim As TruthInputs.State StateValue = TruthInputs.State.Ready
Dim As TruthInputs.StateAlias AliasValue = TruthInputs.State.Busy
Dim As TruthInputs.ZeroState ZeroValue = TruthInputs.ZeroState.Active
Dim As TruthInputs.Flags FlagValue = TruthInputs.Flags.FirstFlag
Dim As Boolean Normalized = StateValue ' EXPECT: StateValue
Dim As Boolean ExplicitTruth = CBool(StateValue) ' EXPECT: CBool
Dim As Boolean GeneralTruth = Cast(Boolean, StateValue) ' EXPECT: Cast
Dim As Boolean AliasTruth = AliasValue ' EXPECT: AliasValue
Dim As Boolean FlagTruth = FlagValue ' EXPECT: FlagValue
Dim As Boolean GroupTruth = ((StateValue)) ' EXPECT: StateValue -2
Dim As Boolean MixedOne = StateValue, MixedTwo = ZeroValue ' EXPECT: StateValue
Dim As Boolean InitialArray(0 To 1) = {StateValue, False} ' EXPECT: StateValue
Dim As Boolean AssignedTruth
AssignedTruth = StateValue ' EXPECT: StateValue
Dim As Boolean BooleanArray(0 To 1)
BooleanArray(1) = StateValue ' EXPECT: StateValue
Dim As Boolean DynamicFlags(Any)
ReDim DynamicFlags(0 To 1)
DynamicFlags(1) = StateValue ' EXPECT: StateValue
Dim As TruthInputs.Holder HolderValue
HolderValue.Flag = StateValue ' EXPECT: StateValue
Dim As Boolean Ptr BooleanPointer = @AssignedTruth
*BooleanPointer = StateValue ' EXPECT: StateValue

Dim As Integer Sink
If StateValue Then Sink += 1 ' EXPECT: StateValue
If ZeroValue Then
    Sink += 1
ElseIf StateValue Then ' EXPECT: StateValue
    Sink += 2
End If
If True Then If StateValue Then Sink += 1 ' EXPECT: StateValue
If ((StateValue)) Then Sink += 1 ' EXPECT: StateValue -2
If _
    StateValue _ ' EXPECT: StateValue
    Then Sink += 1
While StateValue ' EXPECT: StateValue
    Exit While
Wend
Do While StateValue ' EXPECT: StateValue
    Exit Do
Loop
Do Until StateValue ' EXPECT: StateValue
    Exit Do
Loop
Do
    Exit Do
Loop While StateValue ' EXPECT: StateValue
Do
    Sink += 1
Loop Until StateValue ' EXPECT: StateValue
Dim As Integer Chosen = IIf(StateValue, 11, 12) ' EXPECT: StateValue
Dim As Integer GroupChosen = IIf((StateValue), 13, 14) ' EXPECT: StateValue -1

Sub SetFlag(ByRef OutputFlag As Boolean, ByVal InputState As TruthInputs.State)
    OutputFlag = InputState ' EXPECT: InputState
End Sub
Function EnumResult(ByVal InputState As TruthInputs.State) As TruthInputs.State
    Return InputState
End Function
Function BooleanResult(ByVal InputState As TruthInputs.State) As Boolean
    Return InputState ' EXPECT: InputState
End Function
If EnumResult(StateValue) Then Sink += 1 ' EXPECT: EnumResult

' A zero member keeps truth testing meaningful for that enum's declared states.
Dim As Boolean ZeroTruth = ZeroValue
Dim As Boolean ConstantTruth = CBool(TruthInputs.State.Ready)
Dim As Boolean FoldedTruth = CBool(Cast(TruthInputs.State, 33))
Dim As Boolean ComparisonTruth = (StateValue = TruthInputs.State.Ready)
If StateValue = TruthInputs.State.Ready Then Sink += 1
If (StateValue And 3) Then Sink += 1
Dim As Integer IntegerTruth = StateValue
Dim As TruthInputs.State Ptr EnumPointer = @StateValue
If EnumPointer Then Sink += 1
Dim As Boolean PointerTruth = CBool(CUInt(EnumPointer))
Dim As Integer QueryTruth = SizeOf(CBool(StateValue))
Dim As Integer QueryIif = SizeOf(IIf(StateValue, CBool(StateValue), False))
Dim As Integer QueryFoldedIif = SizeOf(IIf(True, CBool(StateValue), CBool(AliasValue)))
Dim As TypeOf(IIf(StateValue, CBool(StateValue), False)) QueryType

Type CustomTruth
    Value As Integer
    Declare Operator Cast() As Boolean
End Type
Operator CustomTruth.Cast() As Boolean
    Return False
End Operator
Dim As CustomTruth CustomValue
If CustomValue Then Sink += 1
Dim As Boolean CustomConversion = CBool(CustomValue)

#Macro GENERATED_TRUTH()
    CBool(StateValue)
#EndMacro
Dim As Boolean GeneratedTruth = GENERATED_TRUTH()
#Macro GENERATED_CONDITION()
    If StateValue Then Sink += 1
#EndMacro
GENERATED_CONDITION()
' fblint: disable-next-line FBL-ENUM-005
Dim As Boolean SuppressedTruth = CBool(StateValue) ' SUPPRESSED: CBool
#Line 900 "logical-enum-truth.bas"
Dim As Boolean RemappedTruth = CBool(StateValue)
If StateValue Then Sink += 1
Dim As Boolean RemappedMacroTruth = GENERATED_TRUTH()
GENERATED_CONDITION()
#If 0
Dim As Boolean InactiveTruth = CBool(StateValue)
#EndIf

SetFlag AssignedTruth, StateValue
Print "enum-truth="; CInt(Normalized); ", declared="; CLngInt(StateValue); ", query="; QueryTruth
Print "enum-iif="; Chosen; ", custom="; CInt(CustomConversion)
' end of test_enum_truth_inputs.bas
