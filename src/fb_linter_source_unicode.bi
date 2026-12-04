' Project: fb-linter Unicode source views
' File: fb_linter_source_unicode.bi
' Purpose: Decode declared wide source encodings and identify raw controls.
' Responsibilities: Bounded scalar decoding, byte order and visible messages.
' This file intentionally does NOT parse expressions, resolve symbols or fix files.
'
' The ordinary source cache remains byte-oriented for existing semantic ranges.
' Its owner may retain a separate UTF-8 view for source-security checks. These
' routines do not substitute that view for compiler token coordinates.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.

#Ifndef FB_LINTER_SOURCE_UNICODE_BI
#Define FB_LINTER_SOURCE_UNICODE_BI

' Generated sources can be large, but one Unicode view must remain practical
' on a 32-bit host. Exceeding these analysis limits is an operational failure.
Const SOURCE_UNICODE_MAX_BYTES As Integer = 67108864
Const SOURCE_UNICODE_MAX_LINES As Integer = 250000
Const SOURCE_UNICODE_CACHE_BYTES As LongInt = 134217728
Const SOURCE_UNICODE_CACHE_LINES As Integer = 1048576

' -------------------------------------------------------------------------
' Unicode scalar and byte-order helpers
' -------------------------------------------------------------------------

Function SourceUnicodeUnit(ByRef RawText As String, ByVal Position As Integer, _
    ByVal UnitBytes As Integer, ByVal BigEndian As Integer) As ULong
    Dim As ULong ResultValue
    ' The decoder proves that the complete unit fits before calling this helper.
    If BigEndian Then
        For ByteIndex As Integer = 0 To UnitBytes - 1
            ResultValue = (ResultValue Shl 8) Or CULng(Asc(RawText, Position + ByteIndex))
        Next ByteIndex
    Else
        For ByteIndex As Integer = UnitBytes - 1 To 0 Step -1
            ResultValue = (ResultValue Shl 8) Or CULng(Asc(RawText, Position + ByteIndex))
        Next ByteIndex
    End If
    Return ResultValue
End Function

Function SourceUnicodeWriteScalar(ByRef BufferText As String, ByVal Position As Integer, _
    ByVal CodePoint As ULong) As Integer
    Dim As Integer ByteCount
    If CodePoint > &H10FFFFUL OrElse (CodePoint >= &HD800UL AndAlso CodePoint <= &HDFFFUL) Then Return 0
    Select Case CodePoint
    Case Is < &H80UL: ByteCount = 1
    Case Is < &H800UL: ByteCount = 2
    Case Is < &H10000UL: ByteCount = 3
    Case Else: ByteCount = 4
    End Select
    If Position < 0 OrElse Position > Len(BufferText) OrElse ByteCount > Len(BufferText) - Position Then Return 0
    Select Case ByteCount
    Case 1
        BufferText[Position] = CUByte(CodePoint)
    Case 2
        BufferText[Position] = CUByte(&HC0UL Or (CodePoint Shr 6))
        BufferText[Position + 1] = CUByte(&H80UL Or (CodePoint And &H3FUL))
    Case 3
        BufferText[Position] = CUByte(&HE0UL Or (CodePoint Shr 12))
        BufferText[Position + 1] = CUByte(&H80UL Or ((CodePoint Shr 6) And &H3FUL))
        BufferText[Position + 2] = CUByte(&H80UL Or (CodePoint And &H3FUL))
    Case 4
        BufferText[Position] = CUByte(&HF0UL Or (CodePoint Shr 18))
        BufferText[Position + 1] = CUByte(&H80UL Or ((CodePoint Shr 12) And &H3FUL))
        BufferText[Position + 2] = CUByte(&H80UL Or ((CodePoint Shr 6) And &H3FUL))
        BufferText[Position + 3] = CUByte(&H80UL Or (CodePoint And &H3FUL))
    End Select
    Return ByteCount
End Function

Function SourceUnicodeScalarText(ByVal CodePoint As ULong) As String
    Dim As String BufferText = Space(4)
    Dim As Integer ByteCount = SourceUnicodeWriteScalar(BufferText, 0, CodePoint)
    If ByteCount = 0 Then Return ""
    Return Left(BufferText, ByteCount)
End Function

' -------------------------------------------------------------------------
' Declared UTF-16 and UTF-32 source decoding
' -------------------------------------------------------------------------

Function SourceUnicodeDecodeWide(ByRef RawText As String, ByRef DecodedText As String, _
    ByRef ErrorText As String) As Integer
    Dim As Integer Position, UnitBytes, BigEndian, Capacity, WrittenBytes, ByteCount
    Dim As Integer LineNumber = 1
    Dim As Integer ColumnNumber = 1
    Dim As Integer PreviousCarriageReturn
    Dim As ULong CodePoint, LowSurrogate
    DecodedText = "": ErrorText = ""

    ' BOM layout, longest signatures first:
    ' FF FE 00 00 / 00 00 FE FF: UTF-32 LE / BE; FF FE / FE FF: UTF-16 LE / BE.
    ' A UTF-32 LE marker must not become UTF-16 followed by a false source NUL.
    If Left(RawText, 4) = Chr(255, 254, 0, 0) Then
        Position = 5: UnitBytes = 4
    ElseIf Left(RawText, 4) = Chr(0, 0, 254, 255) Then
        Position = 5: UnitBytes = 4: BigEndian = -1
    ElseIf Left(RawText, 2) = Chr(255, 254) Then
        Position = 3: UnitBytes = 2
    ElseIf Left(RawText, 2) = Chr(254, 255) Then
        Position = 3: UnitBytes = 2: BigEndian = -1
    Else
        ErrorText = "source has no supported wide-encoding marker"
        Return 0
    End If
    If Len(RawText) > SOURCE_UNICODE_MAX_BYTES Then
        ErrorText = "source exceeds the Unicode analysis byte limit"
        Return 0
    End If
    Capacity = Len(RawText) - Position + 1
    If Capacity = 0 Then Return -1
    ' One UTF-16 unit can require three UTF-8 bytes. A surrogate pair requires
    ' four bytes rather than six. UTF-32 needs at most its original byte count.
    If UnitBytes = 2 Then Capacity = (Capacity \ 2) * 3
    If Capacity > SOURCE_UNICODE_MAX_BYTES Then Capacity = SOURCE_UNICODE_MAX_BYTES
    DecodedText = Space(Capacity)
    If Len(DecodedText) <> Capacity Then
        ErrorText = "could not allocate the Unicode source view"
        Return 0
    End If

    Do While Position <= Len(RawText)
        If UnitBytes > Len(RawText) - Position + 1 Then
            ErrorText = "truncated Unicode code unit": Exit Do
        End If
        CodePoint = SourceUnicodeUnit(RawText, Position, UnitBytes, BigEndian)
        Position += UnitBytes
        If UnitBytes = 2 AndAlso CodePoint >= &HD800UL AndAlso CodePoint <= &HDBFFUL Then
            If UnitBytes > Len(RawText) - Position + 1 Then
                ErrorText = "truncated UTF-16 surrogate pair": Exit Do
            End If
            LowSurrogate = SourceUnicodeUnit(RawText, Position, UnitBytes, BigEndian)
            If LowSurrogate < &HDC00UL OrElse LowSurrogate > &HDFFFUL Then
                ErrorText = "invalid UTF-16 surrogate pair": Exit Do
            End If
            Position += UnitBytes
            CodePoint = ((CodePoint - &HD800UL) Shl 10) + (LowSurrogate - &HDC00UL) + &H10000UL
        ElseIf CodePoint >= &HD800UL AndAlso CodePoint <= &HDFFFUL Then
            ErrorText = "unpaired Unicode surrogate": Exit Do
        End If
        If CodePoint > &H10FFFFUL Then
            ErrorText = "Unicode code point exceeds U+10FFFF": Exit Do
        End If
        ' A terminal CRLF completes one physical line, not a second empty line.
        ' Permit its LF after the last allowed line, but no further source.
        If LineNumber > SOURCE_UNICODE_MAX_LINES AndAlso _
           (PreviousCarriageReturn = 0 OrElse CodePoint <> 10) Then
            ErrorText = "source exceeds the Unicode analysis line limit": Exit Do
        End If
        ByteCount = SourceUnicodeWriteScalar(DecodedText, WrittenBytes, CodePoint)
        If ByteCount = 0 Then
            ErrorText = "decoded source exceeds the Unicode analysis byte limit": Exit Do
        End If
        WrittenBytes += ByteCount
        Select Case CodePoint
        Case 13
            LineNumber += 1: ColumnNumber = 1: PreviousCarriageReturn = -1
        Case 10
            If PreviousCarriageReturn = 0 Then LineNumber += 1
            ColumnNumber = 1: PreviousCarriageReturn = 0
        Case Else
            ColumnNumber += 1: PreviousCarriageReturn = 0
        End Select
    Loop
    If Len(ErrorText) > 0 Then
        ErrorText += " at line " + LTrim(Str(LineNumber)) + ", column " + LTrim(Str(ColumnNumber))
        DecodedText = ""
        Return 0
    End If
    DecodedText = Left(DecodedText, WrittenBytes)
    Return -1
End Function

' -------------------------------------------------------------------------
' Retained-view accounting
' -------------------------------------------------------------------------

Function SourceUnicodeRetentionError(ByVal ViewBytes As Integer, ByVal ViewLines As Integer, _
    ByVal RetainedBytes As LongInt, ByVal RetainedLines As Integer) As String
    ' Validate accounting before subtraction. Line slots use an append-only
    ' high-water mark; invalidation frees strings but does not recycle indexes.
    If ViewBytes < 0 OrElse ViewLines < 0 OrElse RetainedBytes < 0 OrElse _
       RetainedBytes > SOURCE_UNICODE_CACHE_BYTES OrElse RetainedLines < 0 OrElse _
       RetainedLines > SOURCE_UNICODE_CACHE_LINES Then
        Return "invalid Unicode source-view accounting"
    End If
    If ViewBytes > SOURCE_UNICODE_CACHE_BYTES - RetainedBytes Then
        Return "Unicode source views exceed the retained byte limit"
    End If
    If ViewLines > SOURCE_UNICODE_CACHE_LINES - RetainedLines Then
        Return "Unicode source views exceed the retained line limit"
    End If
    Return ""
End Function

' -------------------------------------------------------------------------
' Raw source controls, never evaluated string values
' -------------------------------------------------------------------------

Function SourceUnicodeControlText(ByRef SourceLine As String) As String
    Dim As String ResultText, CodePointText, KindText, ScalarText
    ' Shared raw-source policy: Pylint's controls, Ruff's additional Arabic
    ' letter mark, and Clippy's soft hyphen and word joiner. Report every kind
    ' present on a physical line without echoing the hidden characters.
    Dim As ULong CodePoints(0 To 17) = {0, 8, 26, 27, &HAD, &H61C, &H200B, &H200F, _
        &H202A, &H202B, &H202C, &H202D, &H202E, &H2060, &H2066, &H2067, &H2068, &H2069}
    For CodeIndex As Integer = 0 To UBound(CodePoints)
        ScalarText = SourceUnicodeScalarText(CodePoints(CodeIndex))
        If InStr(SourceLine, ScalarText) = 0 Then Continue For
        Select Case CodePoints(CodeIndex)
        Case 0: KindText = "raw NUL"
        Case 8: KindText = "raw backspace"
        Case 26: KindText = "raw SUB"
        Case 27: KindText = "raw escape"
        Case &HAD: KindText = "soft hyphen"
        Case &H200B: KindText = "zero-width space"
        Case &H2060: KindText = "word joiner"
        Case Else: KindText = "bidirectional Unicode control"
        End Select
        CodePointText = "U+" + Hex(CodePoints(CodeIndex), 4)
        If Len(ResultText) > 0 Then ResultText += "; "
        ResultText += KindText + " " + CodePointText
    Next CodeIndex
    If Len(ResultText) > 0 Then ResultText += " in source; use a visible representation if intended."
    Return ResultText
End Function

#EndIf
' end of fb_linter_source_unicode.bi
