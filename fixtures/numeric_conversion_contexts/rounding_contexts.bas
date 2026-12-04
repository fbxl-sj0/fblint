' Project: fb-linter rounding qualification
' File: rounding_contexts.bas
' Purpose: Exercise floating half additions at integer conversion boundaries.
' Responsibilities: Integer widths, stores, results, parentheses and quiet cases.
' This file intentionally does NOT execute any rounded or overflowing value.
#lang "fb"

Declare Sub TakeInteger(ByVal value As Long)
Type Storage
    value As Short
End Type

Function RoundedResult(ByVal value As Double) As Long
    Return value + 0.5 ' ROUND: value
End Function

Sub Review(ByVal value As Double, ByVal single_value As Single)
    Dim b As Byte = value + 0.5 ' ROUND: value
    Dim ub As UByte = value + 0.5 ' ROUND: value
    Dim s As Short = value + 0.5 ' ROUND: value
    Dim us As UShort = value + 0.5 ' ROUND: value
    Dim l As Long = value + 0.5 ' ROUND: value
    Dim ul As ULong = value + 0.5 ' ROUND: value
    Dim li As LongInt = value + 0.5 ' ROUND: value
    Dim uli As ULongInt = value + 0.5 ' ROUND: value
    Dim native As Integer = value + 0.5 ' ROUND: value
    Dim unative As UInteger = value + 0.5 ' ROUND: value
    Dim floating As Double = value + 0.5
    Dim holder As Storage
    holder.value = value + 0.5 ' ROUND: value@2
    Dim items(0 To 1) As Short
    items(0) = value + 0.5 ' ROUND: value
    Dim storage_pointer As Short Ptr = @s
    *storage_pointer = value + 0.5 ' ROUND: value
    l = ((value + 0.5)) ' ROUND: ((
    l = CLng((value + 0.5)) ' ROUND: CLng
    l = CLng(0.5 + value) ' ROUND: CLng
    l = CLng(single_value + 0.5!) ' ROUND: CLng
    l = CLng(value + 0.5!) ' ROUND: CLng
    l = single_value + 0.5! ' ROUND: single_value
    l = 0.5 + value ' ROUND: 0.5
    l = CLng(value + 0.4999)
    l = CLng(value + 0.5001)
    l = CLng(value - 0.5)
    l = CLng(value + -0.5)
    l = CLng(value)
    l = CLng(value) + 1
    TakeInteger(CLng(value + 0.5)) ' ROUND: CLng
    TakeInteger((value + 0.5)) ' ROUND: ((value
    l = Cast(Long, value + 0.5) ' ROUND: Cast
End Sub

' end of rounding_contexts.bas
