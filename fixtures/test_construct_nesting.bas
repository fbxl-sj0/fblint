' Project: fb-linter regression tests
' File: test_construct_nesting.bas
' Purpose: Exercise compiler-selected structured nesting across source forms.
' Responsibilities: Macro, conditional, continued, inline and method boundaries.
' This file intentionally does NOT run its deliberately deeply nested bodies.
#Lang "fb"
#Include Once "test_construct_nesting.bi"

Type NestingValue
    Value As Integer
End Type

Sub SevenLevels(ByVal Value As Integer)
    Dim As NestingValue Item
    Dim As Integer Counter
    If Value > 0 Then
        For Counter = 1 To 2
            Do While Value > 0 ' EXPECT-NESTING-2: 7
                While Value > 0
                    With Item
                        Scope
                            Select Case Value
                            Case 1
                                Value -= 1
                            Case Else
                                Value = 0
                            End Select
                        End Scope
                    End With
                Wend
            Loop
        Next
    End If
End Sub

#Macro NESTED_CONTROL(Value)
    If Value > 0 Then
        While Value > 0
            For Counter As Integer = 1 To Value
                Print Counter
            Next
            Value -= 1
        Wend
    End If
#EndMacro

Sub ExpandedBody(ByVal Value As Integer)
    NESTED_CONTROL(Value) ' EXPECT-NESTING-2: 3
End Sub

#Macro BUILD_NESTED_ROUTINE()
    Sub ExpandedRoutine()
        If 1 Then
            Scope
                If 1 Then Print "expanded"
            End Scope
        End If
    End Sub
#EndMacro
BUILD_NESTED_ROUTINE() ' EXPECT-NESTING-2: 3

Sub ContinuedAndInline(ByVal Value As Integer)
    If Value > _
        0 Then
        While Value > 0
            For Counter As Integer = 1 To Value ' EXPECT-NESTING-2: 4
                If Counter = 1 Then Print "nested"
            Next
            Value -= 1
        Wend
    End If
End Sub

Type NestedObject
    Value As Integer
    Declare Constructor()
    Declare Function Check(ByVal Value As Integer) As Integer
End Type

Constructor NestedObject()
    If 1 Then
        Scope
            If 1 Then Print "constructor" ' EXPECT-NESTING-2: 3
        End Scope
    End If
End Constructor

Function NestedObject.Check(ByVal Value As Integer) As Integer
    If Value > 0 Then If Value < 2 Then Return 1
    Return 0
End Function

Operator +(ByRef LeftValue As NestedObject, ByVal RightValue As Integer) As Integer
    If RightValue > 0 Then
        If RightValue > 1 Then Return LeftValue.Value + RightValue
    End If
    Return 0
End Operator

Sub SelectedConfiguration(ByVal Value As Integer)
#Ifdef __FB_LINUX__
    While Value > 0
        Scope
            If Value > 1 Then Print Value ' EXPECT-LINUX-NESTING-2: 3
        End Scope
        Value -= 1
    Wend
#Else
    If Value > 0 Then Print Value
#EndIf
#If 0
    This inactive text is not FreeBASIC
    If While For Do Scope Select
#EndIf
End Sub

Sub SiblingBranches(ByVal Value As Integer)
    If Value = 1 Then
        If Value > 0 Then Print Value
    ElseIf Value = 2 Then
        If Value > 0 Then Print Value
    ElseIf Value = 3 Then
        If Value > 0 Then Print Value
    Else
        If Value > 0 Then Print Value
    End If
End Sub

Sub MultipleNextAndSiblingScope()
    For OuterCounter As Integer = 1 To 2
        For InnerCounter As Integer = 1 To 2
            Print OuterCounter, InnerCounter
    Next InnerCounter, OuterCounter
    Scope
        If 1 Then Print "separate sibling"
    End Scope
End Sub

Sub AssemblyDoesNotChangeDepth(ByVal Value As Integer)
    If Value > 0 Then
        Scope
            Asm nop
            If Value = 1 Then Print Value ' EXPECT-NESTING-2: 3
        End Scope
    End If
End Sub

Namespace NestingTests
    Sub NamespacedRoutine(ByVal Value As Integer)
        If Value > 0 Then
            While Value > 0
                If Value = 1 Then Print Value ' EXPECT-NESTING-2: 3
                Value -= 1
            Wend
        End If
    End Sub
End Namespace

Print "nesting fixture compiled"
' end of test_construct_nesting.bas
