' Project: fb-linter cognitive complexity qualification
' File: cognitive_complexity_boundaries.bas
' Purpose: Exercise independent cognitive complexity increments and nesting.
' Responsibilities: Exact routine totals, macro behavior and include routing.
' This file intentionally does NOT provide production behavior.

#Lang "fb"

#Macro COMPLEX_MACRO(FirstValue, SecondValue, ResultValue)
    If FirstValue AndAlso SecondValue Then
        ResultValue += IIf(FirstValue, 1, 2)
        GoTo MacroFinished
    End If
#EndMacro

Private Function Predicate(ByVal ValueNumber As LongInt) As Integer
    Return ValueNumber <> 0
End Function

Private Function StraightLine(ByVal ValueNumber As LongInt) As LongInt
    Return ValueNumber + 1
End Function

Private Function SingleIf(ByVal ValueNumber As LongInt) As LongInt
    If ValueNumber <> 0 Then Return 1
    Return 0
End Function

Private Function IfElse(ByVal ValueNumber As LongInt) As LongInt
    If ValueNumber <> 0 Then
        Return 1
    Else
        Return 0
    End If
End Function

Private Function ElseIfChain(ByVal ValueNumber As LongInt) As LongInt
    If ValueNumber > 0 Then
        Return 1
    ElseIf ValueNumber < 0 Then
        Return -1
    Else
        Return 0
    End If
End Function

Private Function NestedControls(ByVal ValueNumber As LongInt) As LongInt
    If ValueNumber > 0 Then
        Select Case ValueNumber
        Case 1
            For IndexValue As LongInt = 0 To 1
                While ValueNumber < 3
                    Do
                        ValueNumber += 1
                    Loop While ValueNumber < 2
                    Exit While
                Wend
            Next IndexValue
        End Select
    End If
    Return ValueNumber
End Function

Private Function NestedIif(ByVal FirstValue As LongInt, _
    ByVal SecondValue As LongInt) As LongInt
    Return IIf(FirstValue <> 0, IIf(SecondValue <> 0, 1, 2), 3)
End Function

Private Function LogicalGroups(ByVal FirstValue As LongInt, _
    ByVal SecondValue As LongInt, ByVal ThirdValue As LongInt) As LongInt
    If (FirstValue AndAlso SecondValue) OrElse _
       (SecondValue AndAlso ThirdValue) Then Return 1
    Return 0
End Function

Private Function CallResetsLogicalSequence(ByVal FirstValue As LongInt, _
    ByVal SecondValue As LongInt, ByVal ThirdValue As LongInt) As LongInt
    If Predicate(FirstValue AndAlso SecondValue) OrElse _
       Predicate(SecondValue OrElse ThirdValue) Then Return 1
    Return 0
End Function

Private Function WrittenJumps(ByVal TargetNumber As LongInt) As LongInt
    GoTo Dispatch
Dispatch:
    On TargetNumber GoTo FirstTarget, SecondTarget
    Return 0
FirstTarget:
    Return 1
SecondTarget:
    Return 2
End Function

Private Function ExitAndContinue(ByVal ValueNumber As LongInt) As LongInt
    For IndexValue As LongInt = 0 To ValueNumber
        If IndexValue = 0 Then Continue For
        Exit For
    Next IndexValue
    Return ValueNumber
End Function

Private Function MacroTree(ByVal FirstValue As LongInt, _
    ByVal SecondValue As LongInt) As LongInt
    Dim As LongInt ResultValue
    COMPLEX_MACRO(FirstValue, SecondValue, ResultValue)
MacroFinished:
    Return ResultValue
End Function

#Include Once "cognitive_complexity_include.bi"

' end of cognitive_complexity_boundaries.bas
