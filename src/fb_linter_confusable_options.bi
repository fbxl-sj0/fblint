' Project: fb-linter Unicode confusable configuration
' File: fb_linter_confusable_options.bi
' Purpose: Validate and normalize explicitly allowed Unicode scalar labels.
' Responsibilities: Bounded lists, duplicate entries and aliased input/output.
' This file intentionally does NOT read settings, scan source or emit findings.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.

#Ifndef FB_LINTER_CONFUSABLE_OPTIONS_BI
#Define FB_LINTER_CONFUSABLE_OPTIONS_BI

' Keep configuration practical on 32-bit hosts. Lists contain scalar labels,
' not locale-dependent command-line characters or ranges of untrusted size.
Const CONFUSABLE_MAX_ALLOWLIST_BYTES As Integer = 4096
Const CONFUSABLE_MAX_ALLOWLIST_ENTRIES As Integer = 256

Function ConfusableScalarLabel(ByVal CodePoint As ULong) As String
    Dim As String HexText = UCase(Hex(CodePoint))
    ' Four digits are the minimum Unicode label width, not a truncation width.
    ' HEX(value, 4) would alias supplementary scalars to unrelated BMP values.
    If Len(HexText) < 4 Then HexText = String(4 - Len(HexText), "0") + HexText
    Return "U+" + HexText
End Function

Function ConfusableAllowlist(ByRef ValueText As String, ByRef NormalizedText As String) As Integer
    Dim As Integer StartPosition = 1
    Dim As Integer EndPosition
    Dim As Integer DigitValue
    Dim As Integer EntryCount
    Dim As ULong CodePoint
    Dim As String TokenText
    Dim As String LabelText
    Dim As String ResultText
    If Len(ValueText) > CONFUSABLE_MAX_ALLOWLIST_BYTES Then
        NormalizedText = ""
        Return 0
    End If
    ' Copy only bounded input before clearing output. Callers may intentionally
    ' normalize a setting in place; a rejected list never exposes a valid prefix.
    Dim As String SourceText = ValueText
    NormalizedText = ""
    If Len(Trim(SourceText)) = 0 Then Return -1
    Do
        EndPosition = InStr(StartPosition, SourceText, ",")
        If EndPosition = 0 Then EndPosition = Len(SourceText) + 1
        TokenText = UCase(Trim(Mid(SourceText, StartPosition, EndPosition - StartPosition)))
        If Left(TokenText, 2) <> "U+" OrElse Len(TokenText) < 6 OrElse Len(TokenText) > 8 Then Return 0
        CodePoint = 0
        For Position As Integer = 3 To Len(TokenText)
            DigitValue = InStr("0123456789ABCDEF", Mid(TokenText, Position, 1)) - 1
            If DigitValue < 0 Then Return 0
            CodePoint = (CodePoint Shl 4) Or CULng(DigitValue)
        Next Position
        If CodePoint > &H10FFFFUL OrElse (CodePoint >= &HD800UL AndAlso CodePoint <= &HDFFFUL) Then Return 0
        LabelText = ConfusableScalarLabel(CodePoint)
        If InStr("," + ResultText + ",", "," + LabelText + ",") = 0 Then
            EntryCount += 1
            If EntryCount > CONFUSABLE_MAX_ALLOWLIST_ENTRIES Then Return 0
            If Len(ResultText) > 0 Then ResultText += ","
            ResultText += LabelText
        End If
        If EndPosition > Len(SourceText) Then Exit Do
        StartPosition = EndPosition + 1
    Loop
    NormalizedText = ResultText
    Return -1
End Function

#EndIf
' end of fb_linter_confusable_options.bi
