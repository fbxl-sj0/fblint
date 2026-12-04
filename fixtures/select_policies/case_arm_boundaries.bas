' Project: fb-linter repeated CASE boundary fixtures
' File: case_arm_boundaries.bas
' Purpose: Separate equivalent bodies from order and storage barriers.
' Responsibilities: Ranges, fallback, effects, overloads, strings and lifetimes.
' This file intentionally does NOT execute subject procedures.
#lang "fb"

Dim Shared As Long CallsMade
Function NextPattern() As Long
    CallsMade += 1
    Return CallsMade
End Function

Sub BlockedRanges(ByVal Selector As Long, ByRef ResultValue As Long)
    Select Case Selector
    Case 1 To 3
        ResultValue = 7
    Case 2 To 4
        ResultValue = 9
    Case 3 To 5
        ResultValue = 7
    End Select
End Sub

Sub MoveLaterLabel(ByVal Selector As Long, ByRef ResultValue As Long)
    Select Case Selector
    Case 1
        ResultValue = 7
    Case 1 To 2
        ResultValue = 9
    Case 3 ' SAME: Case
        ResultValue = 7
    End Select
End Sub

Sub FallbackMatch(ByVal Selector As Long, ByRef ResultValue As Long)
    Select Case Selector
    Case 1
        ResultValue = 7
    Case 2
        ResultValue = 9
    Case Else ' SAME: Case
        ResultValue = 7
    End Select
End Sub

Sub BlockedFallback(ByVal Selector As Long, ByRef ResultValue As Long)
    Select Case Selector
    Case 1 To 3
        ResultValue = 7
    Case 2 To 4
        ResultValue = 9
    Case Else
        ResultValue = 7
    End Select
End Sub

Sub DynamicBarrier(ByVal Selector As Long, ByRef ResultValue As Long)
    Select Case Selector
    Case 1
        ResultValue = 7
    Case NextPattern()
        ResultValue = 9
    Case 3
        ResultValue = 7
    End Select
End Sub

Sub StaticState(ByVal Selector As Long, ByRef ResultValue As Long)
    Select Case Selector
    Case 1
        Static As Long StateValue
        StateValue += 1
        ResultValue = StateValue
    Case 2
        Static As Long StateValue
        StateValue += 1
        ResultValue = StateValue
    End Select
End Sub

Sub DifferentLocalUse(ByVal Selector As Long, ByRef ResultValue As Long)
    Select Case Selector
    Case 1
        Dim As Long FirstValue = 7, SecondValue = 9
        ResultValue = FirstValue
    Case 2
        Dim As Long FirstValue = 7, SecondValue = 9
        ResultValue = SecondValue
    End Select
End Sub

Sub TextBodies(ByVal Selector As String, ByRef ResultText As String)
    Select Case Selector
    Case "first"
        ResultText = "same"
    Case "second" ' SAME: Case
        ResultText = "same"
    Case Else
        ResultText = "other"
    End Select
End Sub

Sub TerminatedTexts(ByVal Selector As Long, ByRef ResultText As String)
    Select Case Selector
    Case 1
        ResultText = !"same\0tail"
    Case 2
        ResultText = "same"
    End Select
End Sub

Type GuardValue
    TagValue As Long
    Declare Constructor(ByVal InitialValue As Long)
    Declare Destructor()
End Type
Constructor GuardValue(ByVal InitialValue As Long)
    TagValue = InitialValue
End Constructor
Destructor GuardValue()
    CallsMade += TagValue
End Destructor
Sub LifetimeBodies(ByVal Selector As Long, ByRef ResultValue As Long)
    Select Case Selector
    Case 1
        Dim As GuardValue LocalValue = GuardValue(7)
        ResultValue = LocalValue.TagValue
    Case 2 ' SAME: Case
        Dim As GuardValue LocalValue = GuardValue(7)
        ResultValue = LocalValue.TagValue
    End Select
End Sub

Sub SelectExits(ByVal Selector As Long, ByRef ResultValue As Long)
    Select Case Selector
    Case 1
        ResultValue = 7
        Exit Select
    Case 2 ' SAME: Case
        ResultValue = 7
        Exit Select
    End Select
End Sub

Sub OpaqueBodies(ByVal Selector As Long)
    Select Case Selector
    Case 1
        Asm Nop
    Case 2
        Asm Nop
    End Select
End Sub

Sub TableBodies(ByVal Selector As Long, ByVal InnerSelector As Long, ByRef ResultValue As Long)
    Select Case As Const Selector
    Case 1
        Select Case As Const InnerSelector
        Case 1
            ResultValue = 7
        Case 2
            ResultValue = 9
        End Select
    Case 2 ' SAME: Case
        Select Case As Const InnerSelector
        Case 1
            ResultValue = 7
        Case 2
            ResultValue = 9
        End Select
    End Select
End Sub

#Define FIRST_VALUE() 7
#Define SECOND_VALUE() 7
Sub DifferentMacroBodies(ByVal Selector As Long, ByRef ResultValue As Long)
    Select Case Selector
    Case 1
        ResultValue = FIRST_VALUE()
    Case 2
        ResultValue = SECOND_VALUE()
    End Select
End Sub
Sub SameMacroBodies(ByVal Selector As Long, ByRef ResultValue As Long)
    Select Case Selector
    Case 1
        ResultValue = FIRST_VALUE()
    Case 2 ' SAME: Case
        ResultValue = FIRST_VALUE()
    End Select
End Sub

Declare Function ForeignCheck Alias "fb_NullPtrChk" (ByVal Value As Any Ptr, ByVal LineValue As Long, ByVal FileName As ZString Ptr) As Any Ptr
Sub SourceCheckCalls(ByVal Selector As Long, ByVal Value As Any Ptr)
    Select Case Selector
    Case 1
        ForeignCheck(Value, 1, StrPtr("source.bas"))
    Case 2
        ForeignCheck(Value, 2, StrPtr("source.bas"))
    End Select
End Sub

Dim Shared As Long GlobalResult
Select Case GlobalResult
Case 1
    GlobalResult = 7
Case 2 ' SAME: Case
    GlobalResult = 7
End Select

' The assembler address observes this label outside its arm. Its identity
' cannot be merged with the second arm's otherwise equivalent internal label.
Sub ExternalLabelUse(ByVal Selector As Long, ByRef ResultValue As Long)
    Select Case Selector
    Case 1
    BranchOne:
        ResultValue = 7
    Case 2
    BranchTwo:
        ResultValue = 7
    End Select
    Asm lea eax, [BranchOne]
End Sub

' end of case_arm_boundaries.bas
