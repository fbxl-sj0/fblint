' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_float_loop_counter_unsafe.bas
'
' Purpose:
'
'     Exercise compiler-resolved floating-point loop counters.
'
' Responsibilities:
'
'     - cover inline Single counters
'     - cover predeclared Double counters
'     - cover typedef counters and explicitly continued headers
'
' This file intentionally does NOT contain:
'
'     - floating-point accumulation outside a For loop
'     - integer loop counters

#lang "fb"

Type SingleAlias As Single

Dim Shared As Double sharedCounter ' FB-LINTER: DISABLE-LINE FBL301 -- verifies the module-level counter type fact.

Sub ExerciseFloatingCounters()
    Dim As Double localCounter
    Dim As SingleAlias aliasCounter ' FB-LINTER: DISABLE-LINE FBL434 -- intentionally exercises a floating loop counter.
    Dim As Double continuedCounter

    For inlineCounter As Single = 0 To 1 Step 0.1 ' EXPECT: FBL-LOOP-010
        Print inlineCounter
    Next

    For localCounter = 0 To 1 Step 0.1 ' EXPECT: FBL-LOOP-010
        Print localCounter
    Next

    For sharedCounter = 0 To 1 Step 0.1 ' EXPECT: FBL-LOOP-010
        Print sharedCounter
    Next

    For aliasCounter = 0 To 1 Step 0.1 ' EXPECT: FBL-LOOP-010
        Print aliasCounter
    Next

    For continuedCounter = _ ' EXPECT: FBL-LOOP-010
        0 To 1 Step 0.1
        Print continuedCounter
    Next

    For continuedInline As Single = _ ' EXPECT: FBL-LOOP-010
        0 To 1 Step 0.1
        Print continuedInline
    Next
End Sub

' end of test_float_loop_counter_unsafe.bas
