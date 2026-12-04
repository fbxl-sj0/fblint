' Project: fb-linter original pointer-cast tests
' File: test_pointer_cast_implicit.bas
' Purpose: Exercise compiler-inserted integer address conversions.
' Responsibilities: Returns, assignments, arguments, folded inputs and quiet strides.
' This file intentionally does NOT execute fabricated addresses or dereferences.
#Lang "fb"

Const FixedDefault As UInteger = &H1000
Private Sub ConsumePointer(ByVal InputPointer As Long Ptr)
End Sub
Private Sub OptionalPointer(ByVal InputPointer As Long Ptr = FixedDefault) ' EXPECT-INT:FixedDefault:1
End Sub
Private Function ReturnPointer(ByVal AddressValue As UInteger) As Long Ptr
    Return AddressValue ' EXPECT-INT:AddressValue:1
End Function
Private Sub ImplicitCasts(ByVal AddressValue As UInteger, ByVal InputPointer As Long Ptr)
    Dim As Long Ptr Initialized = AddressValue ' EXPECT-INT:AddressValue:1
    Dim As Long Ptr Assigned
    Assigned = AddressValue ' EXPECT-INT:AddressValue:1
    ConsumePointer(AddressValue) ' EXPECT-INT:AddressValue:1
    Dim As Long Ptr NullValue = 0
    Const FixedAddress As UInteger = &H1000
    Dim As Long Ptr Named = FixedAddress ' EXPECT-INT:FixedAddress:1
    Dim As Long Ptr Folded = 1024 + 1024 ' EXPECT-INT:1024:1
    Dim As Long Ptr Hardware = &H1000
    ConsumePointer(FixedAddress) ' EXPECT-INT:FixedAddress:1
    Dim As Long Ptr Grouped = (AddressValue) ' EXPECT-INT:AddressValue:1
    Dim As Long Ptr Stride = InputPointer + 1
    Dim As Long Ptr NoStride = InputPointer + 0
    #Define ADDRESS_ID(x) (x)
    Dim As Long Ptr MacroAddress = ADDRESS_ID(AddressValue) ' EXPECT-INT:ADDRESS_ID:1
End Sub

' end of test_pointer_cast_implicit.bas
