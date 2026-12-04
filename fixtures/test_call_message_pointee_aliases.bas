' Project: fb-linter regression fixtures
' File: test_call_message_pointee_aliases.bas
' Purpose: Exercise exact local pointer aliases passed to const call inputs.
' Responsibilities: Scalar and record findings plus conservative alias controls.
' This file intentionally does NOT infer copied, reassigned or escaping aliases.

#Lang "fb"

Type AliasRecord
    FirstValue As Integer
    SecondValue As Integer
End Type

Private Sub ObserveScalar(ByVal Value As Const Integer Ptr)
    If Value <> 0 AndAlso *Value = -1 Then Print *Value
End Sub

Private Sub ObserveRecord(ByVal Value As Const AliasRecord Ptr)
    If Value <> 0 AndAlso Value->FirstValue = -1 Then Print Value->SecondValue
End Sub

Private Sub MutateScalar(ByVal Value As Integer Ptr)
    If Value <> 0 Then *Value = 1
End Sub

Private Sub RebindPointer(ByRef Value As Integer Ptr)
    Value = 0
End Sub

Private Sub ScalarAlias()
    Dim Value As Integer = Any
    Dim AliasValue As Integer Ptr = @Value
    ObserveScalar AliasValue ' EXPECT: FBL-INIT-001 exact local alias
End Sub

Private Sub RecordAlias()
    Dim Value As AliasRecord = Any
    Value.FirstValue = 1
    Dim AliasValue As AliasRecord Ptr = @Value
    ObserveRecord AliasValue ' EXPECT: FBL-INIT-003 SECONDVALUE
End Sub

Private Sub PartialWriteAlias(ByVal ChooseWrite As Integer)
    Dim Value As Integer = Any
    Dim AliasValue As Integer Ptr = @Value
    If ChooseWrite Then Value = 1
    ObserveScalar AliasValue ' EXPECT: FBL-INIT-001 partial write
End Sub

Private Sub CompleteWriteControl()
    Dim Value As Integer = Any
    Dim AliasValue As Integer Ptr = @Value
    Value = 1
    ObserveScalar AliasValue
End Sub

Private Sub InitializedControl()
    Dim Value As Integer = 1
    Dim AliasValue As Integer Ptr = @Value
    ObserveScalar AliasValue
End Sub

Private Sub MutableEscapeControl()
    Dim Value As Integer = Any
    Dim AliasValue As Integer Ptr = @Value
    MutateScalar AliasValue
    ObserveScalar AliasValue
End Sub

Private Sub ReassignedAliasControl(ByVal SourceValue As Integer Ptr)
    Dim Value As Integer = Any
    Dim AliasValue As Integer Ptr = @Value
    AliasValue = SourceValue
    ObserveScalar AliasValue
End Sub

Private Sub CopiedAliasControl()
    Dim Value As Integer = Any
    Dim AliasValue As Integer Ptr = @Value
    Dim CopiedValue As Integer Ptr = AliasValue
    ObserveScalar AliasValue
    If CopiedValue = 0 Then Print "unreachable fixture control"
End Sub

Private Sub ComparedAliasControl()
    Dim Value As Integer = Any
    Dim AliasValue As Integer Ptr = @Value
    If AliasValue <> 0 Then ObserveScalar AliasValue
End Sub

Private Sub RepeatedAliasControl()
    Dim Value As Integer = Any
    Dim AliasValue As Integer Ptr = @Value
    ObserveScalar AliasValue
    ObserveScalar AliasValue
End Sub

Private Sub ByRefAliasControl()
    Dim Value As Integer = Any
    Dim AliasValue As Integer Ptr = @Value
    RebindPointer AliasValue
    ObserveScalar AliasValue
End Sub

' These procedures are compile-only. The unsafe operations must never execute.
If Command(0) = "__fb_linter_never_execute__" Then
    ScalarAlias
    RecordAlias
    PartialWriteAlias 0
    CompleteWriteControl
    InitializedControl
    MutableEscapeControl
    ReassignedAliasControl 0
    CopiedAliasControl
    ComparedAliasControl
    RepeatedAliasControl
    ByRefAliasControl
End If

' end of test_call_message_pointee_aliases.bas
