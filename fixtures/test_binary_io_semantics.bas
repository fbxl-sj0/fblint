' Project: fb-linter semantic fixtures
' File: test_binary_io_semantics.bas
' Purpose: Review raw transfer inputs independently of their spelling.
' Responsibilities: Record state, pointers, aliases and character encodings.
' This file intentionally does NOT execute file operations.
#lang "fb"
Type NativeValue As Integer
Type DataValue
    textValue As String
    pointerValue As Any Ptr
End Type
Type NativeRecord
    value As NativeValue
End Type
Type FixedRecord
    textValue As String * 8
End Type
Type NestedRecord
    value As FixedRecord
End Type
Type QuietRecord
    value As Long
    textValue As ZString * 8
End Type
Type UnusedRecord
    textValue As String * 8
End Type
Type EncodingRecord
    value As Boolean
    textValue As WString * 8
End Type

Sub Transfers()
    Dim As DataValue item, items(0 To 1)
    Dim As NativeRecord nativeItem
    Dim As NestedRecord nestedItem
    Dim As QuietRecord quietItem
    Dim As UnusedRecord unusedItem
    Dim As EncodingRecord encodingItem
    Dim As Any Ptr pointerValue
    Dim As NativeValue nativeScalar
    Dim As Long fixedScalar
    Dim As Boolean booleanValue
    Dim As String textValue
    Put #1, , item
    Get #1, , items()
    Put #1, , nativeItem
    Put #1, , nestedItem
    Put #1, , quietItem
    Put #1, , encodingItem
    Put #1, , pointerValue
    Put #1, , nativeScalar
    Put #1, , fixedScalar
    Put #1, , booleanValue
    Put #1, , textValue
    Print SizeOf(Put(1, , unusedItem))
    Print unusedItem.textValue
    Dim As WString * 8 wideValue
    Put #1, , wideValue
    Dim wideArray(0 To 1) As WString * 8
    Get #1, , wideArray()
    Dim As WString Ptr widePointer
    Put #1, , widePointer
    Dim As Integer NetworkCharacterSize = SizeOf(WString)
End Sub
#If 0
    Get #1, , missingRecord
#EndIf
' end of test_binary_io_semantics.bas
