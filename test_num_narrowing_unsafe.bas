' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_num_narrowing_unsafe.bas
'
' Purpose:
'
'     Cover compiler-confirmed numeric assignments that can lose values.
'
' Responsibilities:
'
'     - test fixed-width integer and floating-point narrowing
'     - test both assignment spellings
'     - retain the legacy large-literal cases
'
' This file intentionally does NOT contain:
'
'     - target-sized Integer width assumptions
'     - conversions whose type facts are unavailable

#lang "fb"

Sub CheckNarrowing(ByVal wideSigned As LongInt, _
    ByVal wideUnsigned As ULongInt, ByVal wideFloat As Double, _
    ByVal wideInteger As LongInt)

    Dim As Byte narrowByte = wideSigned

    Dim As Long narrowLong
    narrowLong = wideUnsigned

    Dim As LongInt fromFloat
    fromFloat = wideFloat

    Dim As Single fromWideInteger
    fromWideInteger = wideInteger

    Dim As ULongInt unsignedFromSigned => wideSigned
    Dim As LongInt signedFromUnsigned => wideUnsigned
    Dim As Single singleFromDouble => wideFloat

    Dim As Byte literalByte = 1000
    Dim As Short literalShort = 100000

    Print narrowByte, narrowLong, fromFloat, fromWideInteger, _
        unsignedFromSigned, signedFromUnsigned, singleFromDouble, _
        literalByte, literalShort
End Sub

' end of test_num_narrowing_unsafe.bas
