' Project: fb-linter regression fixtures
' File: test_character_pointer_semantics.bas
' Purpose: Distinguish character-code arithmetic and wide buffer reinterpretation.
' Responsibilities: Typed dereferences, selected STRPTR and quiet controls.
' This file intentionally does NOT execute pointer operations.
#lang "fb"
Sub ReviewCharacterPointers(ByVal TextPointer As ZString Ptr, ByVal BytePointer As UByte Ptr)
    Dim As Integer FirstCode = *TextPointer + 1
    Dim As Integer SecondCode = 1 + *TextPointer
    Dim As Integer ThirdCode = (*TextPointer) * 2
    Dim As Integer ExplicitCode = CUByte(*TextPointer) + 1
    Dim As Integer OrdinaryByte = *BytePointer + 1
    Dim As String TextValue = *TextPointer + "suffix"
    Dim As WString * 8 WideText
    Dim As WString Ptr WidePointer = StrPtr(WideText)
    Dim As ZString Ptr Reinterpreted = Cast(ZString Ptr, StrPtr(WideText))
    Dim As ZString Ptr Grouped = Cast(ZString Ptr, (StrPtr(WideText)))
    Dim As Any Ptr OpaquePointer = StrPtr(WideText)
    Dim As String NarrowText
    Dim As ZString Ptr NarrowPointer = StrPtr(NarrowText)
    Dim As WString Ptr ExplicitWide = Cast(WString Ptr, StrPtr(WideText))
    Dim As Integer QueryOnly = SizeOf(*TextPointer + 1)
End Sub
' end of test_character_pointer_semantics.bas
