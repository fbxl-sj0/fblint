' Project: fb-linter statement metrics regression tests
' File: test_statement_metrics.bas
' Purpose: Exercise real parser dispatches and resolved routine exits.
' Responsibilities: Selected source, expansions, methods and negative cases.
' This file intentionally does NOT call unreachable fixture bodies.
#Lang "fb"
#Include Once "test_statement_metrics.bi"

Sub ThreeStatements(ByVal Value As Integer) ' EXPECT-METRICS: 1 3
    Dim NextValue As Integer = Value
    NextValue += 1
    Return
End Sub

Function MultipleReturns(ByVal Value As Integer) As Integer ' EXPECT-METRICS: 4 6
    If 0 Then Exit Function
    If Value < 0 Then Return -1
    Return Value
    Return 99
End Function

Sub LoopOnly(ByVal Value As Integer) ' EXPECT-METRICS: 0 11
    For I As Integer = 0 To 2
        If Value < 0 Then Exit For
        Continue For
    Next
    Do
        Exit Do
    Loop
    While Value > 0
        Exit While
    Wend
    Select Case Value
    Case Else
        Exit Select
    End Select
End Sub

Sub InlineColon(ByVal Value As Integer) ' EXPECT-METRICS: 2 8
    Dim Scratch As Integer = Value
    Scratch += 1: Scratch += 2
    If Scratch < 0 Then Return Else If Scratch = 0 Then Exit Sub Else Scratch += 3
End Sub

Function ContinuedStatements(ByVal Value As Integer) As Integer ' EXPECT-METRICS: 2 4
    Dim NextValue As Integer = _
        Value + _
        1
    If _
        NextValue > 0 Then _
        Return _
            NextValue
    Return 0
End Function

#Macro THREE_WRITTEN(Value)
    If Value < 0 Then Return -1
    If Value = 0 Then Exit Function
    Return Value
#EndMacro

Function ExpandedBody(ByVal Value As Integer) As Integer ' EXPECT-METRICS: 3 5
    THREE_WRITTEN(Value)
End Function

#Macro BUILD_METRIC_ROUTINE(ProcName)
    Function ProcName(ByVal Value As Integer) As Integer
        THREE_WRITTEN(Value)
    End Function
#EndMacro
BUILD_METRIC_ROUTINE(ExpandedRoutine) ' EXPECT-METRICS: 3 5

Function SelectedMetrics(ByVal Value As Integer) As Integer
#Ifdef __FB_LINUX__
    If Value < 0 Then Return -1
    If Value = 0 Then Exit Function
    Return Value
#Else
    Return Value
#EndIf
#If 0
    Inactive source is not accepted FreeBASIC. Return: Exit Function
#EndIf
End Function
' EXPECT-SELECTED-METRICS: 1 1 3 5

Sub AssemblyGroup(ByVal Value As Integer) ' EXPECT-METRICS: 2 4
    Asm
        nop
        nop
    End Asm
    If Value < 0 Then Exit Sub
    Return
End Sub

Sub NakedAssembly Naked() ' EXPECT-METRICS: 0 1
    Asm
        nop
        ret
    End Asm
End Sub

Sub EmptyRoutine() ' EXPECT-METRICS: 0 0
End Sub

Sub EndProgram(ByVal Value As Integer) ' EXPECT-METRICS: 0 1
    End Value
End Sub

Sub BranchClauses(ByVal Value As Integer) ' EXPECT-METRICS: 2 6
    If Value < 0 Then
        Return
    ElseIf Value = 0 Then
        Exit Sub
    Else
        Value += 1
    End If
    Value += 2
End Sub

Sub LocalDeclarations() ' EXPECT-METRICS: 0 4
    Type LocalShape
        X As Integer
        Y As Integer
    End Type
    Enum LocalCode
        LocalZero = 0
        LocalOne = 1
    End Enum
    Dim Item As LocalShape
    Item.X = 1
End Sub

Type MetricObject
    Value As Integer
    Declare Constructor(ByVal Initial As Integer)
    Declare Destructor()
    Declare Sub Finish(ByVal NextValue As Integer)
    Declare Property Item() As Integer
    Declare Property Item(ByVal NextValue As Integer)
    Declare Operator Cast() As Integer
End Type

Constructor MetricObject(ByVal Initial As Integer) ' EXPECT-METRICS: 2 5
    Value = Initial
    If Initial < 0 Then Exit Constructor
    If Initial = 0 Then Exit Constructor
End Constructor

Destructor MetricObject() ' EXPECT-METRICS: 2 3
    If Value < 0 Then Exit Destructor
    Exit Destructor
End Destructor

Sub MetricObject.Finish(ByVal NextValue As Integer) ' EXPECT-METRICS: 2 4
    If NextValue < 0 Then Exit Sub
    Value = NextValue
    Return
End Sub

Property MetricObject.Item() As Integer ' EXPECT-METRICS: 2 4
    Property = Value
    If Value < 0 Then Exit Property
    Return Value
End Property

Property MetricObject.Item(ByVal NextValue As Integer) ' EXPECT-METRICS: 2 4
    If NextValue < 0 Then Exit Property
    Value = NextValue
    Return
End Property

Operator MetricObject.Cast() As Integer ' EXPECT-METRICS: 2 4
    If Value < 0 Then Return -1
    Operator = Value
    Exit Operator
End Operator

Namespace StatementSpace
    Function Named(ByVal Value As Integer) As Integer ' EXPECT-METRICS: 2 2
        Return Value: Return Value + 1
    End Function
End Namespace

Sub MultipleClosers(ByVal Value As Integer) ' EXPECT-METRICS: 0 4
    For Outer As Integer = 0 To 1
        For Inner As Integer = 0 To 1
            If Value = 0 Then Exit For, For
        Next Inner, Outer
End Sub

Sub LabelsAndEmptyStatements(ByVal Value As Integer) ' EXPECT-METRICS: 0 2
Marker:
    Value += 1:::
    ' Return and Exit Sub are only comment text here.
    Print $"Return: Exit Sub"
End Sub

Print "statement metrics fixture compiled"
' end of test_statement_metrics.bas
