' Project: fb-linter regression fixtures
' ---------------------------------------
'
' File: test_too_many_instance_fields.bas
'
' Purpose:
'
'     Verify compiler-backed counting of direct UDT instance fields.
'
' Responsibilities:
'
'     - report a type above the configured field threshold
'     - exclude methods/static storage and count declared union alternatives
'
' This file intentionally does NOT contain:
'
'     - a claim that large types are always poorly designed
'     - inherited-field or byte-layout counting
'
#lang "fb"

Type TooManyFields ' EXPECT: FBL-DESIGN-004
    Identifier As Integer
    Width As Integer
    Height As Integer
    Depth As Integer
    Flags As UInteger
    Values(0 To 3) As Integer
    IsVisible As Boolean
    IsEnabled As Boolean
    Declare Sub Reset()
End Type

Sub TooManyFields.Reset()
    Identifier = 0
End Sub

Type SevenFieldsAndStatic ' CUSTOM: FBL-DESIGN-004
    FirstValue As Integer
    SecondValue As Integer
    ThirdValue As Integer
    FourthValue As Integer
    FifthValue As Integer
    SixthValue As Integer
    SeventhValue As Integer
    Static As Integer SharedCount
    Declare Sub Reset()
End Type

Dim As Integer SevenFieldsAndStatic.SharedCount = 0

Sub SevenFieldsAndStatic.Reset()
    FirstValue = 0
End Sub

Type ContainsAnonymousUnion ' EXPECT: FBL-DESIGN-004; OVER-EIGHT: FBL-DESIGN-004
    BeforeUnion As Integer
    Union
        FirstChoice As Integer
        SecondChoice As Integer
    End Union
    FirstAfterUnion As Integer
    SecondAfterUnion As Integer
    ThirdAfterUnion As Integer
    FourthAfterUnion As Integer
    FifthAfterUnion As Integer
    SixthAfterUnion As Integer
End Type

Union OverlaidChoices ' EXPECT: FBL-DESIGN-004
    FirstChoice As Integer
    SecondChoice As Integer
    ThirdChoice As Integer
    FourthChoice As Integer
    FifthChoice As Integer
    SixthChoice As Integer
    SeventhChoice As Integer
    EighthChoice As Integer
End Union

' end of test_too_many_instance_fields.bas
