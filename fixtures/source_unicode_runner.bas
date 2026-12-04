' Project: fb-linter regression tests
' File: source_unicode_runner.bas
' Purpose: Exercise the production Unicode decoder with runtime checks.
' Responsibilities: Exact byte comparisons, damaged input and scalar bounds.
' This file intentionally does NOT implement its own Unicode decoder.

#Lang "fb"
#Include Once "fb_linter_source_unicode.bi"

Sub RequireUnicode(ByVal Condition As Integer, ByRef Detail As String)
    If Condition Then Exit Sub
    Print "Unicode regression failed: "; Detail
    End 1
End Sub

Function ReadUnicodeFixture(ByRef FilePath As String) As String
    Dim As Integer FileHandle = FreeFile
    Dim As String RawText
    Dim As LongInt FileBytes
    Dim As UInteger ReadBytes
    RequireUnicode Open(FilePath For Binary Access Read As #FileHandle) = 0, "fixture open"
    FileBytes = Lof(FileHandle)
    ' Limit test input to twice the production view bound, including markers.
    RequireUnicode FileBytes <= 2 * CLngInt(SOURCE_UNICODE_MAX_BYTES), "fixture size"
    RawText = Space(CInt(FileBytes))
    If FileBytes > 0 Then
        RequireUnicode Get(#FileHandle, , RawText, , ReadBytes) = 0, "fixture read"
        RequireUnicode ReadBytes = FileBytes, "complete fixture read"
    End If
    RequireUnicode Close(FileHandle) = 0, "fixture close"
    Return RawText
End Function

Sub CheckScalarBounds()
    Dim As String BufferText = "ABCD"
    Dim As Integer WrittenBytes
    RequireUnicode SourceUnicodeWriteScalar(BufferText, -1, 65) = 0, "negative position"
    RequireUnicode SourceUnicodeWriteScalar(BufferText, 5, 65) = 0, "past end"
    RequireUnicode SourceUnicodeWriteScalar(BufferText, 4, 65) = 0, "no remaining byte"
    RequireUnicode SourceUnicodeWriteScalar(BufferText, 3, &H80) = 0, "short scalar buffer"
    RequireUnicode SourceUnicodeWriteScalar(BufferText, 0, &HD800) = 0, "surrogate scalar"
    RequireUnicode SourceUnicodeWriteScalar(BufferText, 0, &H110000) = 0, "out-of-range scalar"
    RequireUnicode BufferText = "ABCD", "rejection leaves buffer unchanged"
    WrittenBytes = SourceUnicodeWriteScalar(BufferText, 0, &H10FFFF)
    RequireUnicode WrittenBytes = 4, "maximum scalar width"
    RequireUnicode BufferText = Chr(&HF4, &H8F, &HBF, &HBF), "maximum scalar bytes"
    BufferText = "ABC"
    RequireUnicode SourceUnicodeWriteScalar(BufferText, 2, 0) = 1, "final byte fits"
    RequireUnicode BufferText = "AB" + Chr(0), "dynamic string preserves NUL"
    RequireUnicode SourceUnicodeScalarText(&HDFFF) = "", "invalid scalar string"
    RequireUnicode SourceUnicodeScalarText(&H1F600) = Chr(&HF0, &H9F, &H98, &H80), "supplementary scalar"
    RequireUnicode SourceUnicodeRetentionError(0, 0, SOURCE_UNICODE_CACHE_BYTES, SOURCE_UNICODE_CACHE_LINES) = "", "empty view at retained bound"
    RequireUnicode SourceUnicodeRetentionError(10, 20, SOURCE_UNICODE_CACHE_BYTES - 10, SOURCE_UNICODE_CACHE_LINES - 20) = "", "exact retained bounds"
    RequireUnicode SourceUnicodeRetentionError(11, 20, SOURCE_UNICODE_CACHE_BYTES - 10, SOURCE_UNICODE_CACHE_LINES - 20) <> "", "retained byte overflow"
    RequireUnicode SourceUnicodeRetentionError(10, 21, SOURCE_UNICODE_CACHE_BYTES - 10, SOURCE_UNICODE_CACHE_LINES - 20) <> "", "retained line overflow"
    RequireUnicode SourceUnicodeRetentionError(1, 1, -1, 0) <> "", "negative retained accounting"
    RequireUnicode SourceUnicodeRetentionError(1, 1, SOURCE_UNICODE_CACHE_BYTES + 1, 0) <> "", "oversized retained accounting"
    RequireUnicode SourceUnicodeRetentionError(-1, 1, 0, 0) <> "", "negative view size"
    RequireUnicode SourceUnicodeRetentionError(1, -1, 0, 0) <> "", "negative view lines"
    RequireUnicode SourceUnicodeRetentionError(1, 1, 0, -1) <> "", "negative retained lines"
    RequireUnicode SourceUnicodeRetentionError(1, 1, 0, SOURCE_UNICODE_CACHE_LINES + 1) <> "", "oversized retained lines"
    Print "Scalar guards passed."
End Sub

Dim As String ModeText = Command(1)
If ModeText = "scalar" Then
    CheckScalarBounds
    End 0
End If
RequireUnicode ModeText = "compare" OrElse ModeText = "error", "test mode"
Dim As String RawPath = Command(2)
Dim As String ExpectedText = Command(3)
Dim As String RawText = ReadUnicodeFixture(RawPath)
Dim As String DecodedText, ErrorText
Dim As Integer DecodeOk = SourceUnicodeDecodeWide(RawText, DecodedText, ErrorText)
If ModeText = "compare" Then
    RequireUnicode DecodeOk <> 0, "valid fixture was rejected: " + ErrorText
    RequireUnicode ErrorText = "", "valid fixture has error text"
    Dim As String ExpectedBytes = ReadUnicodeFixture(ExpectedText)
    RequireUnicode DecodedText = ExpectedBytes, "exact decoded UTF-8 snapshot"
Else
    RequireUnicode DecodeOk = 0, "damaged fixture was accepted"
    RequireUnicode DecodedText = "", "damaged fixture retained partial text"
    RequireUnicode InStr(ErrorText, ExpectedText) > 0, "damaged fixture error reason: " + ErrorText
End If
Print "Decoder case passed."
' end of source_unicode_runner.bas
