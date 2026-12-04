' Project: fb-linter small reference boundaries
' File: byref_boundaries.bas
' Purpose: Exercise known result origins, field borrows and static storage.
' Responsibilities: Exact lifetime controls and target-dependent copy inputs.
' This file intentionally does NOT execute dangling or persistent references.
Type SmallValue
    FieldValue As Long
End Type
Dim Shared GlobalValue As Long
Dim Shared GlobalValues(0 To 7) As Long
Private Function StaticBorrow(ByRef Value As Const Long) ByRef As Const Long ' SMALL: Value
    Return GlobalValue
End Function
Private Function ForwardGlobal(ByRef Value As Const Long) ByRef As Const Long ' SMALL: Value
    Return StaticBorrow(Value)
End Function
Private Function AliasGlobal(ByRef Value As Const Long) ByRef As Const Long ' SMALL: Value
    Dim ByRef Other As Const Long = GlobalValue
    Return Other
End Function
Private Function ForwardAliasGlobal(ByRef Value As Const Long) ByRef As Const Long ' SMALL: Value
    Return AliasGlobal(Value)
End Function
Private Function GlobalIndex(ByRef Value As Const Long) ByRef As Const Long ' SMALL: Value
    Return GlobalValues(Value)
End Function
Private Function FieldBorrow(ByRef Value As Const SmallValue) ByRef As Const Long
    Return Value.FieldValue
End Function
Private Function CastAddress(ByRef Value As Const Long) As Long
    Return CInt(CUInt(@Value))
End Function
Private Function DescriptorValue(Value() As Const SmallValue) As Long
    Return Value(0).FieldValue
End Function
Type ManagedValue
    FieldValue As Long
    Declare Destructor()
End Type
Destructor ManagedValue()
    FieldValue = 0
End Destructor
Private Function NoncopyReference(ByRef Value As Const ManagedValue) As Long
    Return Value.FieldValue
End Function
Type Worker
    StateValue As Long
    Declare Function ReadValue(ByRef Value As Const SmallValue) As Long
End Type
Function Worker.ReadValue(ByRef Value As Const SmallValue) As Long
    Return Value.FieldValue
End Function
Declare Function GetPointer() As Any Ptr
Private Function RawCall(ByRef Value As Const Long) As Long
    If GetPointer() = 0 Then Return Value
    Return 1
End Function
' end of byref_boundaries.bas
