' Project: fb-linter regression tests
' File: test_call_argument_order.bas
' Purpose: Exercise compiler-resolved positional permutations and safe controls.
' Responsibilities: Cover calls, overloads, methods, prototypes and continuations.
' This file intentionally does NOT execute the suspicious calls.

#lang "fb"

Sub TestEarlierArray()
    Dim As Long firstValue = 0, secondValue = 1
    Dim As Long FuturePair(0 To 1, 0 To 1)
    Print FuturePair(secondValue, firstValue)
End Sub

Sub FuturePair(ByVal firstValue As Long, ByVal secondValue As Long)
    Print firstValue, secondValue
End Sub

Sub StorePair(ByVal firstValue As Long, ByVal secondValue As Long)
    Print firstValue, secondValue
End Sub

Function CombineTriple(ByVal firstValue As Long, ByVal secondValue As Long, _
    ByVal thirdValue As Long) As Long
    Return firstValue + secondValue + thirdValue
End Function

Type PairConsumer
    lastFirstValue As Long
    Declare Sub StorePair(ByVal firstValue As Long, ByVal secondValue As Long)
End Type

Sub PairConsumer.StorePair(ByVal firstValue As Long, ByVal secondValue As Long)
    lastFirstValue = firstValue
    Print firstValue, secondValue
End Sub

Namespace OtherCalls
    Sub StorePair(ByVal secondValue As Long, ByVal firstValue As Long)
        Print secondValue, firstValue
    End Sub
End Namespace

Declare Function ExternalPair CDecl Alias "atan2"( _
    ByVal firstValue As Double, ByVal secondValue As Double) As Double

Sub TypedPair Overload(ByVal firstValue As Long, ByVal secondValue As Long)
    Print firstValue, secondValue
End Sub

Sub TypedPair Overload(ByRef secondValue As String, ByRef firstValue As String)
    Print firstValue, secondValue
End Sub

Type OrderedFields
    firstValue As Long
    secondValue As Long
End Type

Sub TestArgumentOrder()
    Dim As Long firstValue = 1, secondValue = 2, thirdValue = 3
    Dim As Long unrelatedValue = 4
    Dim As PairConsumer consumer
    Dim As OrderedFields values = (1, 2)
    Dim As OrderedFields Ptr valuesPointer = @values
    Dim As Long resultValue
    Dim As Double firstDouble = 1, secondDouble = 2

    StorePair(secondValue, firstValue) ' EXPECT: FBL-API-011
    StorePair secondValue, firstValue  ' EXPECT: FBL-API-011
    StorePair(SECONDVALUE, FIRSTVALUE) ' EXPECT: FBL-API-011
    ' EXPECT-NEXT: FBL-API-011
    StorePair( _
        secondValue, _
        firstValue)
    resultValue = CombineTriple(thirdValue, firstValue, secondValue) ' EXPECT: FBL-API-011
    resultValue = CombineTriple(firstValue, thirdValue, secondValue) ' EXPECT: FBL-API-011
    consumer.StorePair(secondValue, firstValue) ' EXPECT: FBL-API-011
    OtherCalls.StorePair(firstValue, secondValue) ' EXPECT: FBL-API-011
    StorePair((secondValue), (firstValue)) ' EXPECT: FBL-API-011
    StorePair(secondValue, /' separator '/ firstValue) ' EXPECT: FBL-API-011
    TypedPair(secondValue, firstValue) ' EXPECT: FBL-API-011
    StorePair(values.secondValue, values.firstValue) ' EXPECT: FBL-API-011
    StorePair(valuesPointer->secondValue, valuesPointer->firstValue) ' EXPECT: FBL-API-011
    Print ExternalPair(secondValue, firstValue) ' EXPECT: FBL-API-011
    StorePair(secondValue, firstValue): StorePair(secondValue, firstValue) ' EXPECT-TWICE: FBL-API-011
    StorePair(firstValue, secondValue)
    StorePair firstValue, secondValue
    OtherCalls.StorePair(secondValue, firstValue)
    consumer.StorePair(firstValue, secondValue)
    StorePair(unrelatedValue, firstValue)
    StorePair(secondValue, secondValue)
    StorePair(secondValue + 1, firstValue)
    StorePair(1, 2)
    StorePair(secondValue, firstValue) ' fblint: disable-line FBL-API-011
    Print "StorePair(secondValue, firstValue)"
    ' StorePair(secondValue, firstValue)
    resultValue = CombineTriple(firstValue, secondValue, thirdValue)
    Print resultValue, ExternalPair(firstDouble, secondDouble)
    Scope
        Dim As String firstValue = "first", secondValue = "second"
        TypedPair(firstValue, secondValue) ' EXPECT: FBL-API-011
        TypedPair(secondValue, firstValue)
    End Scope
End Sub

#define EXCHANGE_CALL(a, b) StorePair(b, a)
Sub TestMacroArgumentOrder()
    Dim As Long firstValue = 1, secondValue = 2
    EXCHANGE_CALL(firstValue, secondValue) ' EXPECT: FBL-API-011
End Sub

#if 0
    StorePair(secondValue, firstValue)
#endif

#if 1
Sub TestActiveArgumentOrder()
    Dim As Long firstValue = 1, secondValue = 2
    StorePair(secondValue, firstValue) ' EXPECT: FBL-API-011
End Sub
#endif

' end of test_call_argument_order.bas
