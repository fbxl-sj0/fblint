' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_redundant_step_one.bas
'
' Purpose:
'
'     Exercise the semantic boundaries of two alternative For-step style
'     mappings.
'
' Responsibilities:
'
'     - distinguish omitted and explicit default steps for numeric counters
'     - keep alternate steps and custom iterator operators unreported
'
' This file intentionally does NOT contain:
'
'     - runtime assertions for loop execution
'     - compiler installation or linter invocation logic
'
#lang "fb"

Type StepCounter
    Public:
        Value As Integer
    Private:
        StepAmount As Integer
    Public:
        Declare Constructor(ByVal initialValue As Integer)
        Declare Operator For()
        Declare Operator For(ByRef stepValue As StepCounter)
        Declare Operator Step()
        Declare Operator Step(ByRef stepValue As StepCounter)
        Declare Operator Next(ByRef endValue As StepCounter) As Integer
        Declare Operator Next(ByRef endValue As StepCounter, _
            ByRef stepValue As StepCounter) As Integer
End Type

Constructor StepCounter(ByVal initialValue As Integer)
    This.Value = initialValue
    This.StepAmount = 1
End Constructor

Operator StepCounter.For()
    This.StepAmount = 1
End Operator

Operator StepCounter.For(ByRef stepValue As StepCounter)
    This.StepAmount = stepValue.Value
End Operator

Operator StepCounter.Step()
    This.Value += This.StepAmount
End Operator

Operator StepCounter.Step(ByRef stepValue As StepCounter)
    This.Value += stepValue.Value
End Operator

Operator StepCounter.Next(ByRef endValue As StepCounter) As Integer
    If This.StepAmount >= 0 Then Return This.Value <= endValue.Value
    Return This.Value >= endValue.Value
End Operator

Operator StepCounter.Next(ByRef endValue As StepCounter, _
    ByRef stepValue As StepCounter) As Integer
    If stepValue.Value >= 0 Then Return This.Value <= endValue.Value
    Return This.Value >= endValue.Value
End Operator

Sub CheckStepOne()
    Dim As Integer limitValue = 4
    Dim As Integer index

    For index As Integer = Abs(-2) To limitValue Step 1 ' EXPECT: FBL-LOOP-014
        Print index
    Next

    For omittedStep As Integer = 0 To limitValue ' EXPECT: FBL-LOOP-015
        Print omittedStep
    Next

    For nonAsciiComment As Integer = 0 To limitValue ' café
        Print nonAsciiComment
    Next

    For index = 0 To limitValue + 1 Step 1 ' EXPECT: FBL-LOOP-014
        Print index
    Next

    For index = limitValue To 0 Step -1
        Print index
    Next

    For index = 0 To limitValue Step 1 + 0 ' EXPECT: FBL-LOOP-014
        Print index
    Next

    For index = 0 To limitValue Step (1) ' EXPECT: FBL-LOOP-014
        Print index
    Next

    For index = 0 To limitValue ' EXPECT: FBL-LOOP-015
        Print index
    Next

    For counter As StepCounter = 1 To 2 Step 1
        Print counter.Value
    Next

    For implicitCounter As StepCounter = 1 To 2
        Print implicitCounter.Value
    Next
End Sub

CheckStepOne()

' end of test_redundant_step_one.bas
