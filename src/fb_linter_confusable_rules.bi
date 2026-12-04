' Project: fb-linter Unicode confusable checks
' File: fb_linter_confusable_rules.bi
' Purpose: Report source lookalikes with complete pinned Unicode word data.
' Responsibilities: Word boundaries, all candidate sites and explicit allowances.
' This file intentionally does NOT normalize, rewrite or compile source text.
'
' A word is suspicious when it contains ASCII, or when every Unicode letter
' in it is a lookalike. An ordinary Unicode word with an unambiguous letter
' stays quiet. Punctuation is checked independently of the surrounding word.
' This source-security policy also covers macros and inactive source text.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.

#Ifndef FB_LINTER_CONFUSABLE_RULES_BI
#Define FB_LINTER_CONFUSABLE_RULES_BI

#Include Once "fb_linter_confusable_data.bi"
#Include Once "fb_linter_confusable_options.bi"

' Report every site until this per-file storage bound. Exceeding it fails the
' scan instead of silently accepting an adversarial source with huge output.
Const CONFUSABLE_MAX_FINDINGS_PER_FILE As Integer = 100000

' The single-threaded caller initializes this local state once per physical
' file. Wide and ordinary views share that file's budget, not global state.
Type ConfusableScanState
    RemainingFindings As Integer
    LimitReported As Integer
End Type


Function ConfusableSelectedRepresentant(ByVal CodePoint As ULong) As ULong
    If CodePoint < &H80UL Then Return 0
    Dim As ULong Representant = ConfusableRepresentant(CodePoint)
    If Representant >= &H80UL AndAlso Options.UnicodeConfusables = 0 Then Return 0
    Return Representant
End Function

Sub ConfusableReport(ByRef FilePath As String, ByVal LineNumber As Integer, _
    ByVal ByteColumn As Integer, ByVal CodePoint As UInteger, ByVal Representant As ULong, _
    ByRef State As ConfusableScanState)
    Dim As String LabelText = ConfusableScalarLabel(CULng(CodePoint))
    Dim As String MessageText
    If InStr("," + Options.AllowedConfusables + ",", "," + LabelText + ",") > 0 Then Exit Sub
    If FindingIsSuppressed(FilePath, LineNumber, "FBL-SEC-014") Then Exit Sub
    If State.RemainingFindings <= 0 Then
        If State.LimitReported = 0 Then
            Print "fb-linter: confusable finding limit exceeded: "; FilePath
            OperationalErrorCount += 1
            State.LimitReported = -1
        End If
        Exit Sub
    End If
    State.RemainingFindings -= 1
    MessageText = "Unicode " + LabelText + " resembles " + ConfusableScalarLabel(Representant)
    If Representant >= 32 AndAlso Representant < 127 Then MessageText += " ('" + Chr(Representant) + "')"
    MessageText += "; check whether this lookalike is intentional."
    ' Source files are collected once. A glyph needs no quadratic duplicate
    ' search through other rules' per-file findings before it is appended.
    AddFinding FilePath, LineNumber, ByteColumn, "FBL-SEC-014", SEVERITY_WARNING, "sec", MessageText
End Sub

Sub ConfusableReportWord(ByRef FilePath As String, ByVal LineNumber As Integer, _
    ByRef SourceLine As String, ByVal FirstPosition As Integer, ByVal EndPosition As Integer, _
    ByRef State As ConfusableScanState)
    Dim As Integer Position = FirstPosition
    Dim As Integer ByteLength
    Dim As UInteger CodePoint
    Dim As ULong Representant
    Do While Position < EndPosition AndAlso State.LimitReported = 0
        If CompSecReadUtf8Character(SourceLine, Position, CodePoint, ByteLength) = 0 Then Exit Sub
        Representant = ConfusableSelectedRepresentant(CULng(CodePoint))
        If Representant > 0 Then
            ConfusableReport FilePath, LineNumber, Position, CodePoint, Representant, State
        End If
        Position += ByteLength
    Loop
End Sub

Sub CompSecCheckConfusableLine(ByRef FilePath As String, ByVal LineNumber As Integer, _
    ByRef SourceLine As String, ByRef State As ConfusableScanState)
    Dim As Integer Position = 1
    Dim As Integer ByteLength
    Dim As Integer WordStart
    Dim As Integer HasAscii
    Dim As Integer HasUnambiguous
    Dim As Integer IsWord
    Dim As UInteger CodePoint
    Dim As ULong Representant
    If RuleIsEnabled("FBL-SEC-014", "sec") = 0 OrElse State.LimitReported <> 0 Then Exit Sub
    Do While Position <= Len(SourceLine) AndAlso State.LimitReported = 0
        ' Unmarked FreeBASIC input may be byte-encoded rather than UTF-8.
        ' Do not invent Unicode characters from invalid bytes; use a boundary
        ' and continue so a later valid lookalike is still checked.
        If CompSecReadUtf8Character(SourceLine, Position, CodePoint, ByteLength) = 0 Then
            IsWord = 0
            Representant = 0
            ByteLength = 1
        Else
            IsWord = ConfusableWordCharacter(CULng(CodePoint))
            Representant = ConfusableSelectedRepresentant(CULng(CodePoint))
        End If
        If IsWord Then
            If WordStart = 0 Then WordStart = Position
            If CodePoint < &H80 Then
                HasAscii = -1
            ElseIf Representant = 0 Then
                HasUnambiguous = -1
            End If
        Else
            If WordStart > 0 AndAlso (HasAscii <> 0 OrElse HasUnambiguous = 0) Then
                ConfusableReportWord FilePath, LineNumber, SourceLine, WordStart, Position, State
            End If
            WordStart = 0
            HasAscii = 0
            HasUnambiguous = 0
            If Representant > 0 Then
                ConfusableReport FilePath, LineNumber, Position, CodePoint, Representant, State
            End If
        End If
        Position += ByteLength
    Loop
    If WordStart > 0 AndAlso (HasAscii <> 0 OrElse HasUnambiguous = 0) Then
        ConfusableReportWord FilePath, LineNumber, SourceLine, WordStart, Position, State
    End If
End Sub

#EndIf
' end of fb_linter_confusable_rules.bi
