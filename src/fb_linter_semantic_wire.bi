' Project: fb-linter semantic model reader
' File: fb_linter_semantic_wire.bi
' Purpose: Read TSV fields and byte escapes without inferring source semantics.
' Responsibilities: Field boundaries, bounded integers and percent decoding.
' This file intentionally does NOT validate schema-specific record layouts.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.

#Ifndef FB_LINTER_SEMANTIC_WIRE_BI
#Define FB_LINTER_SEMANTIC_WIRE_BI

#Include Once "fbc-semantic-binary.bi"
#Include Once "fb_linter_semantic_cursor.bi"

' Only the small descriptive header is read here. The schema validator owns
' the binary payload and checks its capabilities before exposing any facts.
Function FblintReadBoundedHeaderLine(ByVal FileNumber As Integer, _
    ByRef LineText As String, ByRef BytesRead As Integer) As Integer
    Dim As String BufferText = Space(FBCSEM_BINARY_MAX_HEADER)
    Dim As Integer Used
    Do While BytesRead < FBCSEM_BINARY_MAX_HEADER AndAlso Eof(FileNumber) = 0
        Dim As String ByteText = Input(1, FileNumber)
        If Len(ByteText) <> 1 Then Return 0
        BytesRead += 1
        Dim As Integer ByteValue = ByteText[0]
        If ByteValue = 10 Then
            If Used > 0 AndAlso BufferText[Used - 1] = 13 Then Used -= 1
            LineText = Left(BufferText, Used)
            Return -1
        End If
        If (ByteValue < 32 AndAlso ByteValue <> 9 AndAlso ByteValue <> 13) OrElse ByteValue > 126 Then Return 0
        BufferText[Used] = ByteValue
        Used += 1
    Loop
    Return 0
End Function

Function FblintReadModelHeader(ByVal FileNumber As Integer, _
    ByRef HeaderText As String) As Integer
    If Eof(FileNumber) Then Return 0
    Dim As Integer BytesRead
    If FblintReadBoundedHeaderLine(FileNumber, HeaderText, BytesRead) = 0 Then Return 0
    If HeaderText <> "FBCSEMB1" Then Return -1
    Dim As String SchemaText, ProducerText, LineText
    Do While Eof(FileNumber) = 0 AndAlso BytesRead < FBCSEM_BINARY_MAX_HEADER
        If FblintReadBoundedHeaderLine(FileNumber, LineText, BytesRead) = 0 Then Return 0
        Select Case FbcSemPart(LineText, 0)
        Case "schema": SchemaText = FbcSemPart(LineText, 1)
        Case "producer": ProducerText = FbcSemPart(LineText, 1)
        Case "DATA"
            If SchemaText <> "27" OrElse Len(ProducerText) = 0 Then Return 0
            HeaderText = "FBCSEM" + Chr(9) + SchemaText + Chr(9) + ProducerText
            Return -1
        End Select
    Loop
    Return 0
End Function

Function FblintTsvFieldCount(ByRef LineText As String) As Integer
    Dim As Integer I
    Dim As Integer FieldCount
    Dim As UByte Ptr LineBytes

    FieldCount = 1

    ' Keep the buffer borrowed only during this length-bounded scan. Embedded
    ' NULs are data; they do not terminate a compiler wire record.
    If Len(LineText) = 0 Then Return FieldCount
    LineBytes = StrPtr(LineText)
    For I = 0 To Len(LineText) - 1
        If LineBytes[I] = 9 Then FieldCount += 1
    Next I

    Return FieldCount
End Function

Function FblintTsvField(ByRef LineText As String, _
    ByVal FieldIndex As Integer) As String

    Dim As Integer I
    Dim As Integer StartPosition
    Dim As Integer TabPosition

    If FieldIndex < 0 Then Return ""
    StartPosition = 1

    For I = 0 To FieldIndex
        TabPosition = InStr(StartPosition, LineText, Chr(9))

        If I = FieldIndex Then
            If TabPosition = 0 Then Return Mid(LineText, StartPosition)
            Return Mid(LineText, StartPosition, TabPosition - StartPosition)
        End If

        If TabPosition = 0 Then Return ""
        StartPosition = TabPosition + 1
    Next I

    Return ""
End Function

Function FblintParseSemanticInteger(ByRef TextIn As String, _
    ByRef ValueOut As LongInt) As Integer

    Dim As Integer I
    Dim As Integer Digit
    Dim As Integer CharacterCode
    Dim As UByte Ptr TextBytes

    If Len(TextIn) = 0 Then Return 0
    ValueOut = 0
    TextBytes = StrPtr(TextIn)

    For I = 0 To Len(TextIn) - 1
        CharacterCode = TextBytes[I]
        If CharacterCode < Asc("0") OrElse CharacterCode > Asc("9") Then Return 0

        Digit = CharacterCode - Asc("0")
        If ValueOut > _
           ((FBLINT_SEMANTIC_MAX_INTEGER - Digit) \ DECIMAL_RADIX) Then
            Return 0
        End If
        ValueOut = (ValueOut * DECIMAL_RADIX) + Digit
    Next I

    Return -1
End Function

Function FblintParseSemanticSignedInteger(ByRef TextIn As String, _
    ByRef ValueOut As LongInt) As Integer

    Dim As LongInt Magnitude
    Dim As String DigitsText

    ValueOut = 0
    If Len(TextIn) = 0 Then Return 0
    If Left(TextIn, 1) = "-" Then
        DigitsText = Mid(TextIn, 2)
        If FblintParseSemanticInteger(DigitsText, Magnitude) = 0 Then
            Return 0
        End If
        ValueOut = -Magnitude
        Return -1
    End If

    If Left(TextIn, 1) = "+" Then
        DigitsText = Mid(TextIn, 2)
        Return FblintParseSemanticInteger(DigitsText, ValueOut)
    End If

    Return FblintParseSemanticInteger(TextIn, ValueOut)
End Function

Private Function FblintSemanticHexByte(ByVal ByteValue As Integer) As Integer
    ' Percent escapes carry ASCII digits, regardless of the payload encoding.
    ' Read those bytes directly instead of allocating two one-byte strings.
    Select Case ByteValue
    Case Asc("0") To Asc("9"): Return ByteValue - Asc("0")
    Case Asc("A") To Asc("F"): Return ByteValue - Asc("A") + 10
    Case Asc("a") To Asc("f"): Return ByteValue - Asc("a") + 10
    End Select
    Return -1
End Function

Function FblintSemanticHexNibble(ByRef DigitText As String) As Integer
    If Len(DigitText) <> 1 Then Return -1
    Return FblintSemanticHexByte(Asc(DigitText))
End Function

Function FblintSemanticDecodeField(ByRef FieldText As String, _
    ByRef DecodedText As String) As Integer

    Dim As Integer I
    Dim As Integer OutputIndex
    Dim As Integer HighNibble
    Dim As Integer LowNibble
    Dim As Integer DecodedValue
    Dim As UByte Ptr FieldBytes
    Dim As UByte Ptr DecodedBytes

    ' Most compiler fields are plain bytes. Assignment preserves their length,
    ' including embedded NULs, without scanning each byte a second time.
    If InStr(FieldText, "%") = 0 Then
        DecodedText = FieldText
        Return -1
    End If

    DecodedText = Space(Len(FieldText))
    If Len(FieldText) = 0 Then Return -1

    FieldBytes = Cast(UByte Ptr, StrPtr(FieldText))
    DecodedBytes = Cast(UByte Ptr, StrPtr(DecodedText))
    I = 0
    OutputIndex = 0

    Do While I < Len(FieldText)
        If FieldBytes[I] = Asc("%") Then
            If I > Len(FieldText) - 3 Then Return 0

            HighNibble = FblintSemanticHexByte(FieldBytes[I + 1])
            LowNibble = FblintSemanticHexByte(FieldBytes[I + 2])
            If HighNibble < 0 OrElse LowNibble < 0 Then Return 0

            DecodedValue = (HighNibble * 16) + LowNibble
            ' This is a byte-preserving wire decoder, not a Unicode decoder.
            ' Schema 20 also escapes non-ASCII bytes and other control values.
            DecodedBytes[OutputIndex] = DecodedValue

            OutputIndex += 1
            I += 3
        Else
            DecodedBytes[OutputIndex] = FieldBytes[I]
            OutputIndex += 1
            I += 1
        End If
    Loop

    If OutputIndex < Len(FieldText) Then
        DecodedText = Left(DecodedText, OutputIndex)
    End If

    Return -1
End Function

#EndIf
' end of fb_linter_semantic_wire.bi
