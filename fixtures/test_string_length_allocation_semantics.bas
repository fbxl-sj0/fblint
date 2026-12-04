' Project: fb-linter regression fixtures
' File: test_string_length_allocation_semantics.bas
' Purpose: Exercise selected character-length contributions to allocation sizes.
' Responsibilities: Aliased APIs, original grouping and pointer-size controls.
' Ownership: No fixture procedure runs; this module acquires no runtime resources.
' This file intentionally does NOT execute allocations or pointer dereferences.
#lang "fb"
#include once "crt/string.bi"
Declare Function AliasedLength CDecl Alias "strlen" (ByVal textValue As Const ZString Ptr) As UInteger
Declare Function WideLength CDecl Alias "wcslen" (ByVal textValue As Const WString Ptr) As UInteger
Const FirstCharacter As Long = 2 - 1
#define ShiftedLength(textValue) StrLen(textValue + FirstCharacter)

Namespace ApplicationNames
    Function StrLen(ByVal textValue As ZString Ptr) As UInteger
        Return 12
    End Function
End Namespace
Function ApplicationAllocate(ByVal byteCount As UInteger) As Any Ptr
    Return 0
End Function

Sub ReviewLengths(ByVal source As ZString Ptr, ByVal wideSource As WString Ptr, ByVal previous As Any Ptr)
    Dim As Any Ptr buffer
    buffer = Allocate(StrLen(source + FirstCharacter) + 1) ' EXPECT: FBL-STR-014
    buffer = CAllocate(1, AliasedLength(source + 1)) ' EXPECT: FBL-STR-014
    buffer = ReAllocate(previous, StrLen(1 + source) + 1) ' EXPECT: FBL-STR-014
    buffer = Allocate(ShiftedLength(source)) ' EXPECT: FBL-STR-014
    buffer = Allocate(WideLength(wideSource + 1) * SizeOf(WString)) ' EXPECT: FBL-STR-014
    buffer = Allocate(StrLen(source) + 1)
    buffer = Allocate(StrLen((source + 1)) + 1)
    buffer = Allocate(StrLen(source + 2) + 1)
    buffer = Allocate(Len(source + 1))
    buffer = Allocate(StrLen(source + 1) * 0)
    buffer = ApplicationAllocate(StrLen(source + 1))
    buffer = Allocate(ApplicationNames.StrLen(source + 1))
    Print StrLen(source + 1)
    Print SizeOf(Allocate(StrLen(source + 1)))
End Sub
' end of test_string_length_allocation_semantics.bas
