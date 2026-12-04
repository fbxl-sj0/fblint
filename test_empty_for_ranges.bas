' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_empty_for_ranges.bas
'
' Purpose:
'
'     Exercise compiler-backed detection of integer For ranges whose step
'     direction cannot reach the inclusive To bound.
'
' Responsibilities:
'
'     - cover both empty direction mismatches and executable loop ranges
'     - include computed bounds while excluding equal endpoints and unknown values
'
' This file intentionally does NOT contain:
'
'     - runtime assertions for loop execution
'     - compiler installation or linter invocation logic
'
#lang "fb"

Sub CheckEmptyForRanges(ByVal sourceValue As Integer, _
    ByVal targetValue As Integer, ByVal stepValue As Integer)

    Dim As Integer defaultStep
    Dim As Integer wrongWay
    Dim As Integer negativeBounds
    Dim As Integer equalDefault
    Dim As Integer equalNegative
    Dim As Integer negativeValid
    Dim As Integer reverseValid
    Dim As Integer computedBounds
    Dim As Integer dynamicBounds
    Dim As Integer dynamicStep
    Dim As Single floatingCounter ' FB-LINTER: DISABLE-LINE FBL434 -- floating counter is a negative FBL-LOOP-003 case.
    Dim As Integer observedValue

    For descending As Integer = 10 To 1 Step 1 ' EXPECT: FBL-LOOP-003
        observedValue += descending
    Next

    For defaultStep = 5 To 1 ' EXPECT: FBL-LOOP-003
        observedValue += defaultStep
    Next

    For wrongWay = 1 To 10 Step -1 ' EXPECT: FBL-LOOP-003
        observedValue += wrongWay
    Next

    For negativeBounds = -1 To -10 Step 1 ' EXPECT: FBL-LOOP-003
        observedValue += negativeBounds
    Next

    For radixBounds As Integer = &H10 To &H1 Step &H1 ' EXPECT: FBL-LOOP-003
        observedValue += radixBounds
    Next

    For equalDefault = 5 To 5
        observedValue += equalDefault
    Next

    For equalNegative = 5 To 5 Step -1
        observedValue += equalNegative
    Next

    For negativeValid = -10 To -1 Step 1
        observedValue += negativeValid
    Next

    For reverseValid = 10 To 1 Step -1
        observedValue += reverseValid
    Next

    For computedBounds = 10 - 0 To 1 Step 1 ' EXPECT: FBL-LOOP-003
        observedValue += computedBounds
    Next

    For dynamicBounds = sourceValue To targetValue Step 1
        observedValue += dynamicBounds
    Next

    For dynamicStep = 10 To 1 Step stepValue
        observedValue += dynamicStep
    Next

    For floatingCounter = 10 To 1 Step 1 ' FB-LINTER: DISABLE-LINE FBL-LOOP-010 -- this only verifies that FBL-LOOP-003 excludes floating counters.
        observedValue += CInt(floatingCounter)
    Next

    If observedValue < 0 Then Print observedValue
End Sub

' end of test_empty_for_ranges.bas
