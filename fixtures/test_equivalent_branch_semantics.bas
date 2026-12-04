' Project: fb-linter regression fixtures
' File: test_equivalent_branch_semantics.bas
' Purpose: Exercise selected atomic statements in accepted inline IF arms.
' Responsibilities: Exact positives and different bindings, values and effects.
' This file intentionally does NOT establish equivalence from source spelling.
#lang "fb"
#define SET_RESULT result = 9
#define TWO_ARMS If flag Then result = 8 Else result = 8
Sub Emit(ByVal value As Integer = 7)
    Print value
End Sub
Function Condition() As Integer
    Return 1
End Function
Type Pair
    value As Integer
End Type
Sub Check(ByVal flag As Integer)
    Dim As Integer result, other, datum = 3
    Dim As Pair leftObject, rightObject
    Dim As Integer values(0 To 1)
    If flag Then result = 1 Else RESULT=1 ' EXPECT
    If flag Then result = 1 + 1 Else result = 2 ' EXPECT
    If flag Then result = datum Else result = datum ' EXPECT
    If flag Then Print "Else:then" Else Print "Else:then" ' EXPECT
    If flag Then Emit(7) Else Emit(7) ' EXPECT
    If flag Then Emit() Else Emit() ' EXPECT
    If Condition() Then result = 4 Else result = 4 ' EXPECT
    If flag Then SET_RESULT Else result = 9 ' EXPECT
    TWO_ARMS ' EXPECT: invocation
    If flag Then result = 3 _
        Else result=3 ' EXPECT
    If flag Then leftObject.value = datum Else leftObject.value = datum ' EXPECT
    If flag Then values(0) = 5 Else values(0) = 5 ' EXPECT
    If flag Then result = CByte(datum) Else result = CByte(datum) ' EXPECT

    If flag Then result = 1 Else other = 1
    If flag Then result = 1 Else result = 2
    If flag Then result = datum Else result = other
    If flag Then Print "then" Else Print "else"
    If flag Then Print "A" Else Print "a"
    If flag Then Print "a:b" Else Print "a"; "b"
    If flag Then Emit(7) Else Emit(8)
    If flag Then leftObject.value = datum Else rightObject.value = datum
    If flag Then values(0) = 5 Else values(1) = 5
    If flag Then result = 1 : result += 1 Else result = 1 : result += 1
    If flag Then If datum Then result = 1 Else result = 2
    If flag Then
        result = 1
    Else
        result = 1
    End If
    #if 0
        If flag Then result = 1 Else result = 1
    #endif
End Sub
' end of test_equivalent_branch_semantics.bas
