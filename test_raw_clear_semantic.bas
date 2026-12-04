' Project: fb-linter regression fixtures
' ------------------------------------
'
' File: test_raw_clear_semantic.bas
'
' Purpose:
'
'     Verify that FBL-PTR-024 uses compiler lifetime facts instead of a
'     fixture-specific variable name.
'
' Responsibilities:
'
'     - cover dynamic String and non-trivial UDT targets
'     - keep trivial and fixed-string targets quiet
'     - keep the former STRINGRECORD name heuristic from returning
'
' This file intentionally does NOT contain:
'
'     - runtime memory manipulation
'     - compiler semantic-model implementation

#lang "fb"

#include once "crt/mem.bi"

Type DynamicTextRecord
    Text As String
End Type

Type TrivialRecord
    Value As Integer
End Type

Type DestructorRecord
    Value As Integer
    Declare Destructor()
End Type

Destructor DestructorRecord()
    This.Value = 0
End Destructor

Sub TestRawClear()
    Dim dynamicText As String = "owned text"
    Dim As DynamicTextRecord payload
    Dim As TrivialRecord StringRecord
    Dim As TrivialRecord plainRecord
    Dim As DestructorRecord managedRecord
    Dim fixedText As String * 12

    payload.Text = "record text"
    StringRecord.Value = 1
    plainRecord.Value = 2
    managedRecord.Value = 3

    Clear dynamicText, 0, SizeOf(dynamicText) ' EXPECT: FBL-PTR-024
    Clear payload, 0, SizeOf(payload) ' EXPECT: FBL-PTR-024
    Clear managedRecord, 0, SizeOf(managedRecord) ' EXPECT: FBL-PTR-024
    Clear StringRecord, 0, SizeOf(StringRecord)
    Clear plainRecord, 0, SizeOf(plainRecord)
    Clear fixedText, 0, SizeOf(fixedText)

    MemSet(@dynamicText, 0, SizeOf(dynamicText)) ' EXPECT: FBL-PTR-024
    MemSet(@payload, 0, SizeOf(payload)) ' EXPECT: FBL-PTR-024
    MemSet(@managedRecord, 0, SizeOf(managedRecord)) ' EXPECT: FBL-PTR-024
    MemSet(@StringRecord, 0, SizeOf(StringRecord))
    MemSet(@plainRecord, 0, SizeOf(plainRecord))
    MemSet(@fixedText, 0, SizeOf(fixedText))
End Sub

TestRawClear()

' end of test_raw_clear_semantic.bas
