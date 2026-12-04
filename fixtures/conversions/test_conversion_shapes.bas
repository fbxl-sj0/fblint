' Project: fb-linter regression tests
' File: test_conversion_shapes.bas
' Purpose: Cover explicit conversions beyond a bare variable operand.
' Responsibilities: Source contexts, exact spans and side-effect preservation.
' This file intentionally does NOT execute narrowing or dereference fixtures.

#lang "fb"

Type NumericRecord
    Wide As LongInt
    Declare Property Number() As LongInt
End Type

Property NumericRecord.Number() As LongInt
    Return This.Wide
End Property

Function WideValue() As LongInt
    Return 42
End Function

Sub CastShapes(ByVal Wide As LongInt, ByVal UnsignedWide As ULongInt, _
    ByVal Native As Integer, ByVal FloatValue As Double, ByVal Small As Byte, _
    ByRef Item As NumericRecord, Values() As LongInt, ByVal Address As LongInt Ptr)
    Print CByte(Wide)
    Print CByte(Wide + 1)
    Print CByte(WideValue())
    Print CByte(Item.Wide)
    Print CByte(Item.Number)
    Print CByte(Values(0))
    Print CByte(*Address)
    Print CInt<8>(Wide)
    Print CInt<SizeOf(Long) * 8>(Wide)
    Print CInt<Asc(">") - 54>(Wide)
    Print Cast(TypeOf(Small), Wide)
    Print CSign(UnsignedWide)
    Print CUnsg(Wide)
    Print CSng(UnsignedWide)
    Print CInt(FloatValue)
    Print CInt(Native)
    Print CByte(1), CByte(1000)
    Print CLngInt(Wide + 1)
    Print CLngInt(WideValue())
    Print CByte( _
        Wide + 1)
    Print CByte(Wide) + CByte(Wide)
    Print "CByte(Wide)": Print CByte(Wide) ' live cast after string
    Print CByte(Native) + 0.0
    Print CLng(Small) + UnsignedWide
    If Wide > 0 Then Print CByte(Wide) Else Print CByte(Wide + 1)
    Print !"CByte(Wide)\" )", CByte(Wide)
    Print $"CByte(Wide)\", CByte(Wide)
    Print CByte( /' nested /' CByte(Wide) '/ text '/ Wide)
    With Item
        Print CByte(.Wide)
        Print CByte(.Number)
    End With
    Print CByte(CLngInt(Wide))
    Print CByte((Wide + 1))
    Print CByte(IIf(Wide > 0, Wide, WideValue()))
End Sub

' end of test_conversion_shapes.bas
