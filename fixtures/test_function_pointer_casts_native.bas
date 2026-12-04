' Project: fb-linter native callback conversion tests
' File: test_function_pointer_casts_native.bas
' Purpose: Establish independently marked callback-to-integer propositions.
' Responsibilities: Original types, nested expressions and physical/macro anchors.
' This file intentionally does NOT execute address arithmetic or callbacks.
#Lang "fb"
Type TestCallback As Function(ByVal InputValue As Long) As Long
Type AliasCallback As TestCallback
Type NativeAddress As UInteger
Type SignedAddress As Integer
Type SubCallback As Sub(ByVal InputValue As Long)
Type CallbackContainer
    Slot As TestCallback
End Type
' Stable storage is needed to exercise a returned BYREF callback value.
Dim Shared GlobalCallback As TestCallback
Function IdentityCallback(ByVal InputValue As Long) As Long
    Function = InputValue
End Function
Sub EmptyCallback(ByVal InputValue As Long)
End Sub
Function CallbackResult() As TestCallback
    Function = ProcPtr(IdentityCallback)
End Function
Function CallbackReference() ByRef As TestCallback
    Function = GlobalCallback
End Function
Sub ConsumeAddress(ByVal AddressValue As Integer)
End Sub
Sub CheckCasts(ByVal CallbackValue As AliasCallback, ByRef ReferenceValue As TestCallback, _
    ByRef ContainerValue As CallbackContainer, ByVal ContainerPointer As CallbackContainer Ptr)
    Dim As TestCallback Slots(0 To 1)
    Dim As TestCallback Ptr SlotPointer = @ReferenceValue
    Dim As Any Ptr DataPointer = @Slots(0)
    Dim As SubCallback SubValue = ProcPtr(EmptyCallback)
    Dim As Integer Initialized = CInt(CallbackValue) ' EXPECT-PTR:3:CInt:1
    Print CInt(ProcPtr(IdentityCallback)) ' EXPECT-PTR:3:CInt:1
    Print CInt(@IdentityCallback) ' EXPECT-PTR:3:CInt:1
    Print Cast(SignedAddress, CallbackValue) ' EXPECT-PTR:3:Cast:1
    Print CInt(ReferenceValue) ' EXPECT-PTR:3:CInt:1
    Print CInt(CallbackResult()) ' EXPECT-PTR:3:CInt:1
    Print CInt(CallbackReference()) ' EXPECT-PTR:3:CInt:1
    Print CInt(ContainerValue.Slot) ' EXPECT-PTR:3:CInt:1
    Print CInt(ContainerPointer->Slot) ' EXPECT-PTR:3:CInt:1
    Print CInt(Slots(0)) ' EXPECT-PTR:3:CInt:1
    Print CInt(*SlotPointer) ' EXPECT-PTR:3:CInt:1
    Print CInt(SubValue) ' EXPECT-PTR:3:CInt:1
    ConsumeAddress(CInt(CallbackValue)) ' EXPECT-PTR:3:CInt:1
    Print CInt( _ ' EXPECT-PTR:3:CInt:1
        CallbackValue)
    Print CInt(CUInt(CallbackValue)) ' EXPECT-PTR:1:CUInt:1
    Print Cast(Integer, Cast(TestCallback, 0)) ' EXPECT-PTR:3:Cast:1
    Print SizeOf(CInt(CallbackValue)) ' EXPECT-PTR:3:CInt:1
    Print Cast(NativeAddress, CallbackValue) ' EXPECT-PTR:1:Cast:1
    Print CUInt(CallbackValue) ' EXPECT-PTR:1:CUInt:1
    Print CInt<SizeOf(TestCallback) * 8>(CallbackValue) ' EXPECT-PTR:3:CInt:1
    Print CUInt<SizeOf(TestCallback) * 8>(CallbackValue) ' EXPECT-PTR:3:CUInt:1
    Print CInt(CallbackValue): Print CUInt(CallbackValue) ' EXPECT-PTR:3:CInt:1 EXPECT-PTR:1:CUInt:1
    Print CInt(@Slots(0)), CInt(SlotPointer), CInt(DataPointer)
    Print CInt(Cast(Any Ptr, CallbackValue)), CInt(IdentityCallback(0))
    Print CInt(0), CUInt(Initialized)
#If 0
    Print CInt(CallbackValue)
#EndIf
#Define CallbackAddress(Value) CInt(Value)
    Print CallbackAddress(CallbackValue) ' EXPECT-PTR:3:CallbackAddress:1
    Print CallbackAddress(CallbackValue), CallbackAddress(CallbackValue) ' EXPECT-PTR:3:CallbackAddress:1 EXPECT-PTR:3:CallbackAddress:2
    ' Repeated generated casts share one physical invocation anchor.
#Define DoubleAddress(Value) (CInt(Value) + CInt(Value))
    Print DoubleAddress(CallbackValue) ' EXPECT-PTR:3:DoubleAddress:1
    ' fblint: disable-next-line FBL-PTR-029,FBL-PTR-030
    Print CInt(CallbackValue) ' EXPECT-PTR-SUPPRESSED:3:CInt:1
End Sub
Function AddressResult(ByVal CallbackValue As TestCallback) As Integer
    Function = CInt(CallbackValue) ' EXPECT-PTR:3:CInt:1
End Function
' end of test_function_pointer_casts_native.bas
