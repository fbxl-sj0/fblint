' Project: fb-linter native byte policy tests
' File: host_endian.bas
' Purpose: Independently mark native binary conversion choices.
' Responsibilities: Runtime/folded integers, floats, explicit and native widths.
' This file intentionally does NOT implement a portable serialization format.
#lang "fb"
Dim As String BytesText = "12345678"
Dim As Integer NativeValue = 123
Print Mkd(1.25) ' ENDIAN: Mkd
Print Mks(1.25) ' ENDIAN: Mks
Print Mki(NativeValue) ' ENDIAN: Mki
Print Mkl(NativeValue) ' ENDIAN: Mkl
Print Mkshort(NativeValue) ' ENDIAN: Mkshort
Print Mklongint(NativeValue) ' ENDIAN: Mklongint
Print Cvd(BytesText) ' ENDIAN: Cvd
Print Cvs(BytesText) ' ENDIAN: Cvs
Print Cvi(BytesText) ' ENDIAN: Cvi
Print Cvl(BytesText) ' ENDIAN: Cvl
Print Cvshort(BytesText) ' ENDIAN: Cvshort
Print Cvlongint(BytesText) ' ENDIAN: Cvlongint
Print Cvi("12345678") ' ENDIAN: Cvi
Print Cvl("1234") ' ENDIAN: Cvl
Print Cvshort("12") ' ENDIAN: Cvshort
Print Cvlongint("12345678") ' ENDIAN: Cvlongint
Print Mki<16>(1) ' ENDIAN: Mki
Print Mki<32>(1) ' ENDIAN: Mki
Print Mki<64>(1) ' ENDIAN: Mki
Print Cvi<16>("12") ' ENDIAN: Cvi
Print Cvi<32>("1234") ' ENDIAN: Cvi
Print Cvi<64>("12345678") ' ENDIAN: Cvi
' These overloads reinterpret numeric bits without serializing any bytes.
Print Cvl(Csng(1)), Cvs(Clng(1)), Cvd(Clngint(1)), Cvlongint(Cdbl(1))
Print Str(NativeValue), Val(BytesText), Chr(1, 2, 3, 4)
#If 0
Print Mkl(99)
#EndIf
' end of host_endian.bas
