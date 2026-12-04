' Project: fb-linter qualification
' File: test_float_decimal.bas
' Purpose: Exercise exact decimal proofs independently of semantic-model loading.
' Responsibilities: Controlled IEEE inputs and native proof output.
' This file intentionally does NOT evaluate or rewrite source literals.
#Lang "fb"
#Include Once "fb_linter_float_decimal.bi"

If Len(Command(1)) = 0 Then End 2
Dim As Integer InputHandle = FreeFile
If Open(Command(1) For Input As #InputHandle) <> 0 Then End 2
While Not Eof(InputHandle)
    Dim As String InputText
    Line Input #InputHandle, InputText
    Dim As Integer Separator = InStr(InputText, " ")
    If Separator < 2 Then End 2
    Dim As Integer BitWidth = ValInt(Left(InputText, Separator - 1))
    Dim As ULongInt Bits = ValULng("&H" + Mid(InputText, Separator + 1))
    Dim As FloatDecimalValue Value
    If FloatDecimalDecode(Bits, BitWidth, Value) = 0 Then End 3
    If Value.Finite = 0 Then Print "special": Continue While
    Dim As LongInt WorkLeft = 32000000
    Dim As Integer DigitCount = FloatDecimalShortestDigits(Value, WorkLeft)
    If DigitCount < 0 Then End 4
    Dim As String WholeText = "-"
    If Value.Whole Then
        If FloatDecimalWhole(Value, WholeText, WorkLeft) = 0 Then End 5
    End If
    Print DigitCount; " "; IIf(Value.Whole, 1, 0); " "; WholeText
Wend
Close #InputHandle
' end of test_float_decimal.bas
