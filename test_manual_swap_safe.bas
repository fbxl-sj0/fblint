'
' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_manual_swap_safe.bas
'
' Purpose:
'
'     Exercise copy domains and temporary visibility used by the manual
'     exchange rule, including deliberate positive and quiet controls.
'
' Responsibilities:
'
'     - distinguish mixed numeric types from an exact numeric type match
'     - include built-in string and plain-record exchanges
'     - keep observable or address-escaped temporaries quiet
'
' This file intentionally does NOT contain:
'
'     - same-type numeric swaps whose temporary is dead after the exchange
'

#Lang "fb"

Type SampleRecord
    As Integer value
End Type

Sub ExerciseNonNumericAndMixedSwaps()
    Dim As Byte narrowValue = 1
    Dim As Integer wideValue = 2
    Dim As Byte narrowTemporary = 0

    narrowTemporary = narrowValue
    narrowValue = wideValue
    wideValue = narrowTemporary

    Dim As String firstText = "first"
    Dim As String secondText = "second"
    Dim As String textTemporary

    textTemporary = firstText
    firstText = secondText
    secondText = textTemporary

    Dim As SampleRecord firstRecord
    Dim As SampleRecord secondRecord
    Dim As SampleRecord recordTemporary

    recordTemporary = firstRecord
    firstRecord = secondRecord
    secondRecord = recordTemporary
End Sub

Sub ExerciseObservedSwapTemporary()
    Dim As Integer leftValue = 1
    Dim As Integer rightValue = 2
    Dim As Integer temporaryValue = 9

    temporaryValue = leftValue
    leftValue = rightValue
    rightValue = temporaryValue
    Print temporaryValue
End Sub

Sub ExerciseAddressEscapedSwapTemporary()
    Dim As Integer leftValue = 1
    Dim As Integer rightValue = 2
    Dim As Integer temporaryValue = 0
    Dim As Integer Ptr temporaryPointer = @temporaryValue

    temporaryValue = leftValue
    leftValue = rightValue
    rightValue = temporaryValue
    Print *temporaryPointer
End Sub

' end of test_manual_swap_safe.bas
