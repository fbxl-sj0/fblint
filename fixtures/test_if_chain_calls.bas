' Project: fb-linter regression fixtures
' File: test_if_chain_calls.bas
' Purpose: Review repeated compiler-selected calls in successive IF arms.
' Responsibilities: Original inputs, selected targets and distinct conditions.
' This file intentionally does NOT execute its test procedures.
#lang "fb"

Dim Shared As Long SharedCallInput
Const SameCallValue As Long = 7

Type CallInputRecord
    value As Long
    items(0 To 3) As Long
End Type

Function ChainLong(ByRef value As Long) As Long
    Return value
End Function
Function ChainOther(ByRef value As Long) As Long
    Return value
End Function
Function ChainString(ByRef value As String) As Long
    Return Len(value)
End Function
Function ChainPointer(ByVal value As Long Ptr) As Long
    Return (value <> 0)
End Function
Function ChainFloat(ByVal value As Double) As Long
    Return CLng(value)
End Function
Function ChainDefault(ByVal value As Long = 7) As Long
    Return value
End Function
Function ChainOverload Overload(ByVal value As Long) As Long
    Return value
End Function
Function ChainOverload Overload(ByVal value As Double) As Long
    Return CLng(value)
End Function

#define same_call(value) ChainLong(value)

Sub RepeatedCalls(ByRef value As Long, ByRef otherValue As Long, _
    ByRef textValue As String, ByVal pointerValue As Long Ptr, ByVal floatingValue As Double)
    If ChainLong(value) = 1 Then
        value += 10
    ElseIf ChainLong(value) = 1 Then ' EXPECT: FBL-BOOL-025
        value += 20
    End If
    If (ChainLong(value)) = 7 Then
        Print 1
    ElseIf ChainLong((value)) = SameCallValue Then ' EXPECT: FBL-BOOL-025
        Print 2
    End If
    If ChainString(textValue) = 0 Then
        Print 1
    ElseIf ChainString(textValue) = 0 Then ' EXPECT: FBL-BOOL-025
        Print 2
    End If
    If ChainPointer(pointerValue) <> 0 Then
        Print 1
    ElseIf ChainPointer(pointerValue) <> 0 Then ' EXPECT: FBL-BOOL-025
        Print 2
    End If
    If ChainFloat(floatingValue) = 3 Then
        Print 1
    ElseIf ChainFloat(floatingValue) = 3 Then ' EXPECT: FBL-BOOL-025
        Print 2
    End If
    If ChainDefault() = 7 Then
        Print 1
    ElseIf ChainDefault() = 7 Then ' EXPECT: FBL-BOOL-025
        Print 2
    End If
    If ChainLong(SharedCallInput) = 1 Then
        Print 1
    ElseIf ChainLong(SharedCallInput) = 1 Then ' EXPECT: FBL-BOOL-025
        Print 2
    End If
    If same_call(value) = 1 Then
        Print 1
    ElseIf same_call(value) = 1 Then ' EXPECT: FBL-BOOL-025
        Print 2
    End If
    If ChainLong(value) _
        = 1 Then
        Print 1
    ElseIf ChainLong(value) _ ' EXPECT: FBL-BOOL-025
        = 1 Then
        Print 2
    End If
    If ChainLong(value) = 1 Then
        If otherValue = 1 Then
            Print 1
        ElseIf otherValue = 2 Then
            Print 2
        End If
    ElseIf ChainLong(value) = 1 Then ' EXPECT: FBL-BOOL-025
        Print 3
    End If

    ' Changed inputs, selected procedures and whole predicates are distinct.
    If ChainLong(value) = 1 Then
        Print 1
    ElseIf ChainLong(otherValue) = 1 Then
        Print 2
    End If
    If ChainLong(value) = 1 Then
        Print 1
    ElseIf ChainOther(value) = 1 Then
        Print 2
    End If
    If ChainLong(value) = 1 Then
        Print 1
    ElseIf ChainLong(value) = 2 Then
        Print 2
    End If
    If ChainLong(value) + ChainLong(otherValue) = 1 Then
        Print 1
    ElseIf ChainLong(value) + ChainLong(otherValue) = 1 Then
        Print 2
    End If
    If ChainOverload(CLng(value)) = 1 Then
        Print 1
    ElseIf ChainOverload(CDbl(value)) = 1 Then
        Print 2
    End If
End Sub

Sub RepeatedStorageInputs(ByRef first As CallInputRecord, ByRef second As CallInputRecord, _
    ByVal index As Long, ByVal pointerValue As Long Ptr)
    If ChainLong(first.value) = 1 Then
        Print 1
    ElseIf ChainLong(first.value) = 1 Then ' EXPECT: FBL-BOOL-025
        Print 2
    End If
    If ChainLong(first.items(index)) = 1 Then
        Print 1
    ElseIf ChainLong(first.items(index)) = 1 Then ' EXPECT: FBL-BOOL-025
        Print 2
    End If
    If ChainLong(*pointerValue) = 1 Then
        Print 1
    ElseIf ChainLong(*pointerValue) = 1 Then ' EXPECT: FBL-BOOL-025
        Print 2
    End If
    If ChainLong(first.value) = 1 Then
        Print 1
    ElseIf ChainLong(second.value) = 1 Then
        Print 2
    End If
    If ChainLong(first.items(index)) = 1 Then
        Print 1
    ElseIf ChainLong(first.items(index + 1)) = 1 Then
        Print 2
    End If
End Sub

Sub RepeatedLiteralInputs()
    If ChainString("Case") = 4 Then
        Print 1
    ElseIf ChainString("Case") = 4 Then ' EXPECT: FBL-BOOL-025
        Print 2
    End If
    If ChainString("Case") = 4 Then
        Print 1
    ElseIf ChainString("case") = 4 Then
        Print 2
    End If
End Sub

Type CallMethodRecord
    value As Long
    Declare Function Probe(ByVal stepValue As Long = 1) As Long
End Type
Function CallMethodRecord.Probe(ByVal stepValue As Long) As Long
    Return value + stepValue
End Function

Type CallVirtualRecord Extends Object
    value As Long
    Declare Virtual Function Probe(ByVal stepValue As Long = 1) As Long
End Type
Function CallVirtualRecord.Probe(ByVal stepValue As Long) As Long
    Return value + stepValue
End Function

Sub RepeatedMethods(ByRef first As CallMethodRecord, ByRef second As CallMethodRecord, _
    ByRef virtualFirst As CallVirtualRecord, ByRef virtualSecond As CallVirtualRecord)
    If first.Probe(1) = 1 Then
        Print 1
    ElseIf first.Probe(1) = 1 Then ' EXPECT: FBL-BOOL-025
        Print 2
    End If
    If first.Probe(1) = 1 Then
        Print 1
    ElseIf second.Probe(1) = 1 Then
        Print 2
    End If
    If virtualFirst.Probe(1) = 1 Then
        Print 1
    ElseIf virtualFirst.Probe(1) = 1 Then ' EXPECT: FBL-BOOL-025
        Print 2
    End If
    If virtualFirst.Probe(1) = 1 Then
        Print 1
    ElseIf virtualSecond.Probe(1) = 1 Then
        Print 2
    End If
End Sub

Sub SkipNestedCalls(ByRef value As Long)
    If ChainOverload(ChainLong(value)) = 1 Then
        Print 1
    ElseIf ChainOverload(ChainLong(value)) = 1 Then
        Print 2
    End If
End Sub
Function ChainReferenceResult(ByRef value As Boolean) ByRef As Boolean
    Return value
End Function
Function ChainStringResult() As String
    Return "value"
End Function
Function ChainBooleanResult(ByVal value As Boolean) As Boolean
    Return value
End Function
Sub RepeatedResultKinds()
    Dim As Boolean value = True
    If ChainReferenceResult(value) Then
        Print 1
    ElseIf ChainReferenceResult(value) Then ' EXPECT: FBL-BOOL-025
        Print 2
    End If
    If ChainStringResult() = "value" Then
        Print 1
    ElseIf ChainStringResult() = "value" Then ' EXPECT: FBL-BOOL-025
        Print 2
    End If
    If ChainBooleanResult(True) Then
        Print 1
    ElseIf ChainBooleanResult(True) Then ' EXPECT: FBL-BOOL-025
        Print 2
    End If
End Sub
' end of test_if_chain_calls.bas
