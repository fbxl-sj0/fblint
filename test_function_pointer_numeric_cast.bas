' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_function_pointer_numeric_cast.bas
'
' Purpose:
'
'     Establish compiler semantics for converting procedure addresses to
'     numeric values before implementing procedure-pointer cast checks.
'
' Responsibilities:
'
'     - distinguish a procedure address from a procedure result or data pointer
'     - exercise procedure-pointer variables, ProcPtr, and the address operator
'     - verify native-width and non-native integer destinations
'
' This file intentionally does NOT contain:
'
'     - direct narrowing casts rejected by the compiler
'     - any target-specific address-width assumptions

#lang "fb"

Type NumericCastCallback As Function() As Integer

Declare Function NumericCastTarget() As Integer

Function NumericCastTarget() As Integer
    Return 7
End Function

Dim As Any Ptr addressAsPointer = ProcPtr(NumericCastTarget)
Dim As Integer callResult = NumericCastTarget()
Dim As NumericCastCallback callbackAddress = ProcPtr(NumericCastTarget)
Dim As UInteger addressAsUInteger = Cast(UInteger, ProcPtr(NumericCastTarget))
Dim As UInteger addressFromCuint = CUInt(ProcPtr(NumericCastTarget))
Dim As Integer nativeSignedAddress = Cast(Integer, ProcPtr(NumericCastTarget)) ' EXPECT: FBL-PTR-030
#Ifdef __FB_64BIT__
Dim As ULongInt addressAsWideInteger = _
    Cast(ULongInt, ProcPtr(NumericCastTarget)) ' EXPECT64: FBL-PTR-030
Dim As LongInt signedAddress = Cast(LongInt, ProcPtr(NumericCastTarget)) ' EXPECT64: FBL-PTR-030
Dim As LongInt addressFromCLong = _
    CLngInt(ProcPtr(NumericCastTarget)) ' EXPECT64: FBL-PTR-030
#Else
Dim As ULong addressAsWideInteger = _
    Cast(ULong, ProcPtr(NumericCastTarget)) ' EXPECT32: FBL-PTR-030
Dim As Long signedAddress = Cast(Long, ProcPtr(NumericCastTarget)) ' EXPECT32: FBL-PTR-030
Dim As Long addressFromCLong = _
    CLng(ProcPtr(NumericCastTarget)) ' EXPECT32: FBL-PTR-030
#Endif
Dim As UInteger addressFromCallbackVariable = Cast(UInteger, callbackAddress)
Dim As UInteger addressFromDataPointer = Cast(UInteger, addressAsPointer)
Dim As UInteger convertedCallResult = CUInt(NumericCastTarget())
Dim As ULongInt nestedCast = _
    Cast(ULongInt, Cast(UInteger, ProcPtr(NumericCastTarget)))
Dim As Integer addressFromAt = Cast(Integer, @NumericCastTarget) ' EXPECT: FBL-PTR-030

Print addressAsWideInteger
Print signedAddress
Print addressAsUInteger
Print addressFromCuint, addressFromCLong, nativeSignedAddress
Print addressFromCallbackVariable, addressFromDataPointer, convertedCallResult
Print nestedCast, addressFromAt
If addressAsPointer = 0 OrElse callbackAddress = 0 OrElse _
   callResult <> 7 Then End 1

' end of test_function_pointer_numeric_cast.bas
