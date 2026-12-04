' Project: fb-linter native byte policy tests
' File: endian_boundaries.bas
' Purpose: Exercise native conversion context and conservative attribution.
' Responsibilities: Nesting, query/default/constant contexts and macro boundaries.
' This file intentionally does NOT execute the sampled byte values.
#lang "fb"
#Define NativePack(Value) Mkl(Value)
#Define IdentityValue(Value) (Value)
Function DecodeText(ByRef BytesText As String) As Long
    Return Cvl(BytesText) ' ENDIAN: Cvl
End Function
Declare Sub ConsumeNumber(ByVal NumberValue As Long = Cvl("1234")) ' ENDIAN: Cvl
Const FoldedValue = Cvi<16>("12") ' ENDIAN: Cvi
Dim As Long ValueOne = 5
Dim As String BytesText = Mkl(ValueOne) ' ENDIAN: Mkl
Print Cvl(Mkl(ValueOne)) ' ENDIAN: Cvl|Mkl
Print Cvl(BytesText) : Print Cvl(BytesText) ' ENDIAN: Cvl|Cvl
' Generated operations report the checked invocation; no expansion bytes are rewritten.
Print IdentityValue(Mkl(ValueOne)) ' ENDIAN: IdentityValue
Print NativePack(ValueOne) ' ENDIAN: NativePack
Print Len(Mkl(ValueOne)) ' ENDIAN: Mkl
Print Sizeof(Cvl(BytesText)) ' ENDIAN: Cvl
Print Cvl("x") ' ENDIAN: Cvl
Print Cvl(Wstr("1234")) ' ENDIAN: Cvl
Print Mkl(Cvl(BytesText)) ' ENDIAN: Mkl|Cvl
If 0 Then Print Mkl(ValueOne) ' ENDIAN: Mkl
' A field/member call must not be confused with a native operation.
Type Converter
    UnusedField As Long
    Declare Function Pack(ByVal NumberValue As Long) As String
End Type
Function Converter.Pack(ByVal NumberValue As Long) As String
    Return Str(NumberValue)
End Function
Dim As Converter LocalConverter
Print LocalConverter.Pack(ValueOne)
' end of endian_boundaries.bas
