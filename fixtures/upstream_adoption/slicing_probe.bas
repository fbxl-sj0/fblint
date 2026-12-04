''
'' Project: fb-linter slicing qualification
'' File: slicing_probe.bas
'' Purpose: Exercise derived-to-base state and override slicing.
'' Responsibilities: Cover value-copy boundaries and safe pointer/ByRef cases.
'' This file intentionally does NOT use the copied values at runtime.
''
#Lang "fb"

Type StateBase
    BaseValue As Integer
End Type

Type StateDerived Extends StateBase
    DerivedValue As Integer
End Type

Type StateLeaf Extends StateDerived
End Type

Private Sub TakeStateValue(ByVal Value As StateBase)
End Sub

Private Sub TakeStateReference(ByRef Value As StateBase)
End Sub

Private Function MakeStateDerived() As StateDerived
    Dim Result As StateDerived
    Return Result
End Function

Private Function SliceStateReturn() As StateBase
    Dim Value As StateDerived
    Return Value
End Function

Dim StateSource As StateDerived
Dim StateLeafSource As StateLeaf
Dim StateInitialized As StateBase = StateSource
Dim StateAssigned As StateBase
StateAssigned = StateSource
TakeStateValue StateSource
TakeStateValue MakeStateDerived()
TakeStateReference StateSource
Dim StatePointer As StateBase Ptr = @StateSource
Dim SameInitialized As StateDerived = StateSource
Dim ImmediateBase As StateDerived = StateLeafSource

Type VirtualBase Extends Object
    Declare Virtual Function ReadValue() As Integer
End Type

Function VirtualBase.ReadValue() As Integer
    Return 1
End Function

Type VirtualOverride Extends VirtualBase
    Declare Function ReadValue() As Integer Override
End Type

Function VirtualOverride.ReadValue() As Integer
    Return 2
End Function

Type VirtualAddition Extends VirtualBase
    Declare Virtual Function ExtraValue() As Integer
End Type

Function VirtualAddition.ExtraValue() As Integer
    Return 3
End Function

Private Sub TakeVirtualValue(ByVal Value As VirtualBase)
End Sub

Private Sub TakeVirtualReference(ByRef Value As VirtualBase)
End Sub

Dim OverrideSource As VirtualOverride
Dim OverrideAssigned As VirtualBase
OverrideAssigned = OverrideSource
TakeVirtualValue OverrideSource
TakeVirtualReference OverrideSource
Dim AdditionSource As VirtualAddition
Dim AdditionAssigned As VirtualBase = AdditionSource

'' end of slicing_probe.bas
