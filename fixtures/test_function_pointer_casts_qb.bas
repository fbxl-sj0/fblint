' Project: fb-linter native QB callback conversion tests
' File: test_function_pointer_casts_qb.bas
' Purpose: Check callback representations without assuming QB INTEGER width.
' Responsibilities: Extended pointer types, signed fixed widths and native unsigned types.
' This file intentionally does NOT execute address arithmetic or callbacks.
#Lang "qb"
Type TestCallback As Function(ByVal InputValue As Long) As Long
Declare Function IdentityCallback(ByVal InputValue As Long) As Long
Function IdentityCallback(ByVal InputValue As Long) As Long
    IdentityCallback = InputValue
End Function
Dim CallbackValue As TestCallback
Dim Slots(0 To 1) As TestCallback
Dim DataPointer As Any __Ptr
Print __CUInt(CallbackValue) ' EXPECT-PTR:1:__CUInt:1
Print __Cast(__UInteger, CallbackValue) ' EXPECT-PTR:1:__Cast:1
Print CInt<__SizeOf(TestCallback) * 8>(CallbackValue) ' EXPECT-PTR:3:CInt:1
Print __CUInt<__SizeOf(TestCallback) * 8>(CallbackValue) ' EXPECT-PTR:3:__CUInt:1
Print CInt<__SizeOf(TestCallback) * 8>(__ProcPtr(IdentityCallback)) ' EXPECT-PTR:3:CInt:1
Print CInt<__SizeOf(TestCallback) * 8>(Slots(0)) ' EXPECT-PTR:3:CInt:1
Print CInt<__SizeOf(TestCallback) * 8>(DataPointer)
Print CInt<__SizeOf(TestCallback) * 8>(@Slots(0))
Print CInt<__SizeOf(TestCallback) * 8>(IdentityCallback(0))
' end of test_function_pointer_casts_qb.bas
