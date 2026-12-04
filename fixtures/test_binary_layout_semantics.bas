' Project: fb-linter semantic fixtures
' File: test_binary_layout_semantics.bas
' Purpose: Review actual record storage transferred through GET/PUT.
' Responsibilities: Nested fields, aliases, fixed buffers and unevaluated calls.
' This file intentionally does NOT execute file operations.
#lang "fb"

Type NativeCount As UInteger
Type RecordValue
    countValue As NativeCount
    textValue As String
    addressValue As Any Ptr
    flags As Short
End Type
Type NestedValue
    child As RecordValue
End Type
Type FixedValue
    idValue As Long
    flags As UShort
    textValue As ZString * 8
End Type
Type PacketNameOnly
    textValue As String
    addressValue As Any Ptr
End Type
Type UnevaluatedValue
    textValue As String
    addressValue As Any Ptr
End Type

Sub Transfers()
    Dim As RecordValue item, items(0 To 1)
    Dim As NestedValue nestedItem
    Dim As FixedValue fixedItem
    Dim As PacketNameOnly unusedItem
    Dim As UnevaluatedValue unusedCall
    Dim As String textValue
    Dim As Any Ptr addressValue
    Put #1, , item
    Get #1, , item
    Put #1, , items()
    Put #1, , nestedItem
    Dim As Integer resultValue = Put(1, , item)
    resultValue = Get(1, , item)
    Dim As Integer recordBytes = Len(RecordValue)
    Dim As Integer nestedBytes = Len(NestedValue)
    Put #1, , addressValue
    Put #1, , fixedItem
    Put #1, , textValue
    Dim As Integer fixedBytes = Len(FixedValue)
    Print SizeOf(Put(1, , unusedCall))
    Print Len(UnevaluatedValue)
    Print unusedItem.textValue
End Sub
#If 0
    Put #1, , missingValue
#EndIf
' end of test_binary_layout_semantics.bas
