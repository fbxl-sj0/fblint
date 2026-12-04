' Project: fb-linter regression fixtures
' File: test_call_message_records.bas
' Purpose: Exercise field-sensitive record argument initializedness.
' Responsibilities: Nested fields, joins, copies, aliases and const inputs.
' This file intentionally does NOT execute its deliberately unsafe calls.

#Lang "fb"
#Include Once "crt/mem.bi"

Type InnerRecord
    FirstValue As Integer
    SecondValue As Integer
End Type

Type OuterRecord
    InnerValue As InnerRecord
    TailValue As Integer
End Type

Private Sub ConsumeInner(ByVal Value As InnerRecord)
    If Value.FirstValue = -1 Then Print Value.SecondValue
End Sub

Private Sub ConsumeOuter(ByVal Value As OuterRecord)
    If Value.InnerValue.FirstValue = -1 Then Print Value.TailValue
End Sub

Private Sub MutateInner(ByRef Value As InnerRecord)
    Value.FirstValue = 1
    Value.SecondValue = 2
End Sub

Private Sub ObserveInner(ByRef Value As Const InnerRecord)
    If Value.FirstValue = -1 Then Print Value.SecondValue
End Sub

Private Sub ObserveInnerPointer(ByVal Value As Const InnerRecord Ptr)
    If Value <> 0 AndAlso Value->FirstValue = -1 Then Print Value->SecondValue
End Sub

Private Sub FlatCases(ByVal ChooseWrite As Integer)
    Dim EmptyValue As InnerRecord = Any
    ConsumeInner EmptyValue ' EXPECT: FBL-INIT-003 FirstValue

    Dim PartialValue As InnerRecord = Any
    PartialValue.FirstValue = 1
    ConsumeInner PartialValue ' EXPECT: FBL-INIT-003 SecondValue

    Dim CompleteValue As InnerRecord = Any
    CompleteValue.FirstValue = 1
    CompleteValue.SecondValue = 2
    ConsumeInner CompleteValue

    Dim JoinedValue As InnerRecord = Any
    If ChooseWrite Then JoinedValue.FirstValue = 1
    JoinedValue.SecondValue = 2
    ConsumeInner JoinedValue ' EXPECT: FBL-INIT-003 FirstValue

    Dim SafeJoin As InnerRecord = Any
    If ChooseWrite Then
        SafeJoin.FirstValue = 1
    Else
        SafeJoin.FirstValue = 2
    End If
    SafeJoin.SecondValue = 3
    ConsumeInner SafeJoin
End Sub

Private Sub NestedCases()
    Dim PartialValue As OuterRecord = Any
    PartialValue.InnerValue.FirstValue = 1
    PartialValue.InnerValue.SecondValue = 2
    ConsumeOuter PartialValue ' EXPECT: FBL-INIT-003 TailValue

    Dim CompleteValue As OuterRecord = Any
    CompleteValue.InnerValue.FirstValue = 1
    CompleteValue.InnerValue.SecondValue = 2
    CompleteValue.TailValue = 3
    ConsumeOuter CompleteValue

    Dim WholeMember As OuterRecord = Any
    Dim InitializedInner As InnerRecord
    WholeMember.InnerValue = InitializedInner
    ConsumeOuter WholeMember ' EXPECT: FBL-INIT-003 TailValue
End Sub

Private Sub CopyCases()
    Dim InitializedValue As InnerRecord
    Dim FromInitialized As InnerRecord = Any
    FromInitialized = InitializedValue
    ConsumeInner FromInitialized

    Dim UnknownSource As InnerRecord = Any
    Dim FromUnknown As InnerRecord = Any
    FromUnknown = UnknownSource
    ConsumeInner FromUnknown
End Sub

Private Sub AliasCase()
    Dim Value As InnerRecord = Any
    MutateInner Value
    ConsumeInner Value
End Sub

Private Sub InputModeCases()
    Dim ConstReference As InnerRecord = Any
    ObserveInner ConstReference ' EXPECT: FBL-INIT-003 FirstValue

    Dim ConstPointer As InnerRecord = Any
    ObserveInnerPointer @ConstPointer ' EXPECT: FBL-INIT-003 FirstValue

    Dim MutableReference As InnerRecord = Any
    MutateInner MutableReference
    ConsumeInner MutableReference
End Sub

Private Sub AssignedAnyScalar()
    Dim SourceValue As Integer = Any
    Dim Value As InnerRecord = Any
    Value.FirstValue = SourceValue
    Value.SecondValue = 2
    ConsumeInner Value ' EXPECT: FBL-INIT-003 FirstValue
End Sub

Private Sub ConditionalField(ByVal ChooseAny As Integer)
    Dim SourceValue As Integer = Any
    Dim Value As InnerRecord = Any
    Value.FirstValue = IIf(ChooseAny, SourceValue, 1)
    Value.SecondValue = 2
    ConsumeInner Value ' EXPECT: FBL-INIT-003 FirstValue
End Sub

Private Sub RawMemoryCases()
    Dim InitializedValue As InnerRecord
    Dim ClearedValue As InnerRecord = Any
    Clear ClearedValue, 0, SizeOf(ClearedValue)
    ConsumeInner ClearedValue

    Dim CopiedValue As InnerRecord = Any
    MemCpy(@CopiedValue, @InitializedValue, SizeOf(CopiedValue))
    ConsumeInner CopiedValue

    Dim PartialClear As InnerRecord = Any
    Clear PartialClear, 0, SizeOf(Integer)
    ConsumeInner PartialClear ' EXPECT: FBL-INIT-003 SecondValue
End Sub

' These procedures are compile-only. The unsafe calls must never execute.
If Command(0) = "__fb_linter_never_execute__" Then
    FlatCases 0
    NestedCases
    CopyCases
    AliasCase
    InputModeCases
    AssignedAnyScalar
    ConditionalField 0
    RawMemoryCases
End If

' end of test_call_message_records.bas
