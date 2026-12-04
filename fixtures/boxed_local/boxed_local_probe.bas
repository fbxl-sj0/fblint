'' Project: fb-linter boxed-local qualification
'' File: boxed_local_probe.bas
'' Purpose: Exercise compiler facts for local scalar New ownership.
'' Responsibilities: Positive stack candidates and semantic refusal controls.
'' This file intentionally does NOT implement the lint rule.

#Lang "fb"

Type PlainRecord
    Value As Long
End Type

Type ManagedRecord
    Value As Long
    Declare Constructor()
    Declare Destructor()
End Type

Constructor ManagedRecord()
    Value = 1
End Constructor

Destructor ManagedRecord()
    Value = 0
End Destructor

Type LargeRecord
    Bytes(0 To 255) As UByte
End Type

Type ExactLimitRecord
    Bytes(0 To 199) As UByte
End Type

Enum SmallState
    StateReady = 1
End Enum

Dim Shared EscapedPointer As Long Ptr

Sub ConsumePointer(ByVal Value As Long Ptr)
    If Value <> 0 Then Print *Value
End Sub

Sub ConsumeValue(ByVal Value As Long)
    Print Value
End Sub

Sub MutateValue(ByRef Value As Long)
    Value += 1
End Sub

Function ReturnPointer() As Long Ptr
    Dim Value As Long Ptr = New Long
    Return Value
End Function

Sub PositiveScalar()
    Dim Value As Long Ptr = New Long '' EXPECT: FBL-PERF-004
    *Value = 10
    Print *Value
    Delete Value
End Sub

Sub PositiveRecord()
    Dim Value As PlainRecord Ptr = New PlainRecord '' EXPECT: FBL-PERF-004
    Value->Value = 20
    Print Value->Value
    Delete Value
End Sub

Sub PositiveDouble()
    Dim Value As Double Ptr = New Double '' EXPECT: FBL-PERF-004
    *Value = 1.5
    Print *Value
    Delete Value
End Sub

Sub PositiveEnum()
    Dim Value As SmallState Ptr = New SmallState '' EXPECT: FBL-PERF-004
    *Value = StateReady
    If *Value = StateReady Then Print "ready"
    Delete Value
End Sub

Sub PositiveExactLimit()
    Dim Value As ExactLimitRecord Ptr = New ExactLimitRecord
    Value->Bytes(0) = 1
    Delete Value
End Sub

Sub PositiveByValUse()
    Dim Value As Long Ptr = New Long '' EXPECT: FBL-PERF-004
    ConsumeValue *Value
    Delete Value
End Sub

Sub PositiveBranchUse(ByVal SelectLeft As Boolean)
    Dim Value As Long Ptr = New Long '' EXPECT: FBL-PERF-004
    If SelectLeft Then
        *Value = 1
    Else
        *Value = 2
    End If
    Delete Value
End Sub

Sub PositiveBranchRelease(ByVal SelectLeft As Boolean)
    Dim Value As Long Ptr = New Long '' EXPECT: FBL-PERF-004
    If SelectLeft Then
        Delete Value
    Else
        Delete Value
    End If
End Sub

Sub NoRelease()
    Dim Value As Long Ptr = New Long
    *Value = 30
End Sub

Sub EscapedGlobal()
    Dim Value As Long Ptr = New Long
    EscapedPointer = Value
End Sub

Sub EscapedCall()
    Dim Value As Long Ptr = New Long
    ConsumePointer Value
    Delete Value
End Sub

Sub AliasPointer()
    Dim Value As Long Ptr = New Long
    Dim AliasValue As Long Ptr = Value
    Print *AliasValue
    Delete Value
End Sub

Sub PointerIdentity()
    Dim Value As Long Ptr = New Long
    If Value <> 0 Then Print *Value
    Delete Value
End Sub

Sub PointerArithmetic()
    Dim Value As Long Ptr = New Long
    Print *(Value + 1)
    Delete Value
End Sub

Sub ArrayAllocation()
    Dim Value As Long Ptr = New Long[2]
    Value[0] = 40
    Delete[] Value
End Sub

Sub ManagedLifetime()
    Dim Value As ManagedRecord Ptr = New ManagedRecord
    Print Value->Value
    Delete Value
End Sub

Sub LargePointee()
    Dim Value As LargeRecord Ptr = New LargeRecord
    Value->Bytes(0) = 1
    Delete Value
End Sub

Sub PointeeByRef()
    Dim Value As Long Ptr = New Long
    MutateValue *Value
    Delete Value
End Sub

Sub PointeeReferenceAlias()
    Dim Value As Long Ptr = New Long
    Dim ByRef AliasValue As Long = *Value
    AliasValue = 1
    Delete Value
End Sub

Sub PointeeAddressEscape()
    Dim Value As Long Ptr = New Long
    EscapedPointer = @(*Value)
    Delete Value
End Sub

Sub ConditionalLeak(ByVal ReleaseValue As Boolean)
    Dim Value As Long Ptr = New Long
    If ReleaseValue Then
        Delete Value
    Else
        *Value = 1
    End If
End Sub

PositiveScalar()
PositiveRecord()
PositiveDouble()
PositiveEnum()
PositiveExactLimit()
PositiveByValUse()
PositiveBranchUse(TRUE)
PositiveBranchRelease(TRUE)
NoRelease()
EscapedGlobal()
EscapedCall()
AliasPointer()
PointerIdentity()
PointerArithmetic()
ArrayAllocation()
ManagedLifetime()
LargePointee()
PointeeByRef()
PointeeReferenceAlias()
PointeeAddressEscape()
ConditionalLeak(FALSE)

'' end of boxed_local_probe.bas
