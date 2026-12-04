' Project: fb-linter regression fixtures
' ---------------------------------------
'
' File: test_field_reassign_with_default.bas
'
' Purpose:
'
'     Verify the compiler-backed FreeBASIC analogue of Clippy's immediate
'     field reassignment check for trivial local UDTs.
'
' Responsibilities:
'
'     - accept complete, ordered literal assignments to a trivial UDT
'     - reject partial, reordered, interrupted, and unsupported UDT cases
'     - keep compiler-less analysis quiet
'
' This file intentionally does NOT contain:
'
'     - an automatic source rewrite
'     - class, array, pointer, or user-constructor semantics
'
#lang "fb"

Type PlainRecord
    FirstValue As Long
    SecondValue As Long
End Type

Type InitializedRecord
    FirstValue As Long = 3
    SecondValue As Long
End Type

Type ConstructedRecord
    Declare Constructor()
    FirstValue As Long
    SecondValue As Long
End Type

Constructor ConstructedRecord()
    FirstValue = 0
    SecondValue = 0
End Constructor

Type ArrayRecord
    Values(0 To 1) As Long
    LastValue As Long
End Type

Sub CheckFieldInitializationPatterns()
    Dim complete As PlainRecord ' EXPECT: FBL-DECL-024
    complete.FirstValue = 10
    complete.SecondValue = 20

    ' FB-LINTER: DISABLE-NEXT-LINE FBL-BOOL-013 -- Type<UDT> angle brackets are generic initializer syntax.
    Dim aggregate As PlainRecord = Type<PlainRecord>(30, 40)
    Print aggregate.FirstValue, aggregate.SecondValue

    Dim partial As PlainRecord
    partial.FirstValue = 1
    Print "intervening statement"
    partial.SecondValue = 2

    Dim reversed As PlainRecord ' EXPECT: FBL-DECL-024
    reversed.SecondValue = 4
    reversed.FirstValue = 3

    Dim initialized As InitializedRecord
    initialized.FirstValue = 5
    initialized.SecondValue = 6

    Dim constructed As ConstructedRecord
    constructed.FirstValue = 7
    constructed.SecondValue = 8

    Dim arrayValue As ArrayRecord
    arrayValue.Values(0) = 9
    arrayValue.LastValue = 10
End Sub

CheckFieldInitializationPatterns()

' end of test_field_reassign_with_default.bas
