' Project: fb-linter regression fixtures
' File: test_literal_buffer_writes_semantics.bas
' Purpose: Distinguish observed writes from writable signatures and API names.
' Responsibilities: Literal storage, selected C routines and direct callee writes.
' This file intentionally does NOT execute writes into immutable storage.
#lang "fb"
#include once "crt/string.bi"
Sub ChangeFirstByte(ByVal Destination As ZString Ptr)
    *Cast(UByte Ptr, Destination) = 65
End Sub
Sub WriteNamedReader(ByVal Buffer As ZString Ptr)
    Print *Buffer
End Sub
Sub ReplaceLocalPointer(ByVal Destination As ZString Ptr)
    Dim As UByte LocalByte
    Destination = Cast(ZString Ptr, @LocalByte)
    *Cast(UByte Ptr, Destination) = 65
End Sub
Declare Sub RebaseLocalPointer(ByVal Destination As ZString Ptr)
Declare Sub ExposeLocalPointer(ByVal Destination As ZString Ptr)
Sub ReviewLiteralArguments()
    memset(StrPtr("text"), 65, 1)
    ChangeFirstByte(StrPtr("text"))
    WriteNamedReader(StrPtr("text"))
    ReplaceLocalPointer(StrPtr("text"))
    Dim As ZString * 8 WritableText
    memset(StrPtr(WritableText), 65, 1)
    ChangeFirstByte(StrPtr(WritableText))
    Dim As ZString * 8 CopyTarget
    memcpy(StrPtr(CopyTarget), StrPtr("text"), 4)
    Print SizeOf(memset(StrPtr("text"), 65, 1))
    memset(StrPtr("text"), 65, 0)
    RebaseLocalPointer(StrPtr("text"))
    ExposeLocalPointer(StrPtr("text"))
End Sub
Sub RebaseLocalPointer(ByVal Destination As ZString Ptr)
    Destination += 1
    *Cast(UByte Ptr, Destination) = 65
End Sub
Sub ReplaceAddress(ByRef Destination As ZString Ptr)
    Destination = 0
End Sub
Sub ExposeLocalPointer(ByVal Destination As ZString Ptr)
    ReplaceAddress(Destination)
    *Cast(UByte Ptr, Destination) = 65
End Sub
' end of test_literal_buffer_writes_semantics.bas
