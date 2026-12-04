' Project: fb-linter regression tests
' File: test_binary_length_semantics.bas
' Purpose: Distinguish character counts from native byte-count arguments.
' Responsibilities: Wide units, UTF-8 scalars, ABI sizes and call identities.
' This file intentionally does NOT execute raw memory operations.
#lang "fb"
#include once "crt/string.bi"

Namespace ApplicationMemory
    Function memcpy(ByVal destination As Any Ptr, ByVal source As Any Ptr, ByVal count As UInteger) As Any Ptr
        Return destination
    End Function
End Namespace

Sub CheckLengths(ByVal destination As Any Ptr, ByVal source As Any Ptr)
    Dim As WString * 20 wideValue = "wide"
    Dim As UString unicodeValue = "text"
    Dim As String ansiValue = "bytes"
    Dim As ZString * 20 narrowValue = "bytes"
    Dim As Integer elements(0 To 3)
    memcpy(destination, source, Len(wideValue)) ' EXPECT: FBL429
    memmove(destination, source, Len(unicodeValue)) ' EXPECT: FBL429
    memset(destination, 0, Len(wideValue) + 1) ' EXPECT: FBL429
    memcpy(destination, source, Len(wideValue) * SizeOf(wideValue[0]))
    memcpy(destination, source, SizeOf(wideValue[0]) * Len(wideValue))
    memcpy(destination, source, Len(wideValue) * SizeOf(wideValue[0]) + Len(ansiValue))
    memcpy(destination, source, Len(wideValue) * 0)
    memcpy(destination, source, Len(ansiValue))
    memcpy(destination, source, Len(narrowValue))
    memcpy(destination, source, Len(elements))
    memcpy(destination, source, Len(Integer))
    memcpy(destination, source, Len(unicodeValue) * 4) ' EXPECT: FBL429
    ApplicationMemory.memcpy(destination, source, Len(wideValue))
    Dim As Function(ByVal As Any Ptr, ByVal As Const Any Ptr, ByVal As UInteger) As Any Ptr indirectCopy = @memcpy
    indirectCopy(destination, source, Len(wideValue))
    Print SizeOf(memcpy(destination, source, Len(wideValue)))
#if 0
    memcpy(destination, source, Len(wideValue))
#endif
End Sub

' end of test_binary_length_semantics.bas
