' Project: fb-linter regression tests
' File: test_semantic_wire_reference.bi
' Purpose: Retain the previous wire decoder as an independent byte oracle.
' Responsibilities: Hexadecimal case handling and partial output on failure.
' This file intentionally does NOT call the production decoder or field cache.
#Ifndef FBLINT_TEST_SEMANTIC_WIRE_REFERENCE_BI
#Define FBLINT_TEST_SEMANTIC_WIRE_REFERENCE_BI

Function ReferenceWireHexNibble(ByRef DigitText As String) As Integer
    If Len(DigitText) <> 1 Then Return -1
    Dim As String UpperText = UCase(DigitText)
    If UpperText >= "0" AndAlso UpperText <= "9" Then Return Asc(UpperText) - Asc("0")
    If UpperText >= "A" AndAlso UpperText <= "F" Then Return Asc(UpperText) - Asc("A") + 10
    Return -1
End Function

Function ReferenceWireDecode(ByRef FieldText As String, ByRef DecodedText As String) As Integer
    If InStr(FieldText, "%") = 0 Then DecodedText = FieldText: Return -1
    DecodedText = Space(Len(FieldText))
    If Len(FieldText) = 0 Then Return -1
    Dim As UByte Ptr FieldBytes = StrPtr(FieldText), DecodedBytes = StrPtr(DecodedText)
    Dim As Integer Position, OutputIndex
    Do While Position < Len(FieldText)
        If FieldBytes[Position] = Asc("%") Then
            If Position > Len(FieldText) - 3 Then Return 0
            Dim As Integer HighNibble = ReferenceWireHexNibble(Chr(FieldBytes[Position + 1]))
            Dim As Integer LowNibble = ReferenceWireHexNibble(Chr(FieldBytes[Position + 2]))
            If HighNibble < 0 OrElse LowNibble < 0 Then Return 0
            DecodedBytes[OutputIndex] = HighNibble * 16 + LowNibble
            Position += 3
        Else
            DecodedBytes[OutputIndex] = FieldBytes[Position]
            Position += 1
        End If
        OutputIndex += 1
    Loop
    If OutputIndex < Len(FieldText) Then DecodedText = Left(DecodedText, OutputIndex)
    Return -1
End Function

#EndIf
' end of test_semantic_wire_reference.bi
