' Project: fb-linter unsafe function configuration
' File: fb_linter_unsafe_function_patterns.bi
' Purpose: Compile original custom-function policies as bounded POSIX EREs.
' Responsibilities: Original field grammar, name modes and exact cleanup.
' This file intentionally does NOT resolve source identifiers or infer effects.
#Ifndef FB_LINTER_UNSAFE_FUNCTION_PATTERNS_BI
#Define FB_LINTER_UNSAFE_FUNCTION_PATTERNS_BI

Const UNSAFE_FUNCTION_MAX_ENTRIES As Integer = 128
Const UNSAFE_FUNCTION_MAX_CONFIG As Integer = 16384
Const UNSAFE_FUNCTION_MAX_PATTERN As Integer = 1024

Type UnsafeFunctionPattern
    PatternText As String
    ReplacementText As String
    ReasonText As String
    Compiled As regex_t
    NameMode As Integer
    Ready As Integer
End Type

Private Sub UnsafeFunctionFreePatterns(Entries() As UnsafeFunctionPattern, ByVal Count As Integer)
    For Slot As Integer = 0 To Count - 1
        If Entries(Slot).Ready Then
            regfree @Entries(Slot).Compiled
            Entries(Slot).Ready = 0
        End If
    Next Slot
End Sub

Private Function UnsafeFunctionPatterns(ByRef ValueText As String, Entries() As UnsafeFunctionPattern, _
    ByRef Count As Integer, ByRef FailureText As String) As Integer
    If Len(ValueText) > UNSAFE_FUNCTION_MAX_CONFIG Then FailureText = "unsafe function configuration exceeds 16384 characters": Return 0
    For Position As Integer = 1 To Len(ValueText)
        If Asc(ValueText, Position) < 32 Then FailureText = "unsafe function configuration contains a control character": Return 0
    Next Position
    Dim As Integer First = 1
    For Position As Integer = 1 To Len(ValueText) + 1
        If Position <= Len(ValueText) AndAlso Mid(ValueText, Position, 1) <> ";" Then Continue For
        Dim As String EntryText = Trim(Mid(ValueText, First, Position - First))
        First = Position + 1
        If Len(EntryText) = 0 Then Continue For
        If Count >= UNSAFE_FUNCTION_MAX_ENTRIES OrElse Count > UBound(Entries) Then FailureText = "unsafe function list exceeds 128 entries": Return 0
        With Entries(Count)
            Dim As Integer Comma = InStr(EntryText, ","), NextComma
            If Comma = 0 Then
                .PatternText = EntryText
            Else
                .PatternText = Trim(Left(EntryText, Comma - 1))
                NextComma = InStr(Comma + 1, EntryText, ",")
                If NextComma = 0 Then
                    .ReplacementText = Trim(Mid(EntryText, Comma + 1))
                Else
                    .ReplacementText = Trim(Mid(EntryText, Comma + 1, NextComma - Comma - 1))
                    .ReasonText = Trim(Mid(EntryText, NextComma + 1))
                End If
            End If
            If Len(.PatternText) = 0 OrElse Len(.PatternText) > UNSAFE_FUNCTION_MAX_PATTERN Then
                FailureText = "unsafe function pattern must contain 1..1024 characters": Return 0
            End If
            If Left(.PatternText, 1) = ":" OrElse Left(.PatternText, 2) = "^:" Then
                .NameMode = 2
            ElseIf InStr(.PatternText, ":") Then
                .NameMode = 1
            End If
            ' Identifier case is insignificant in FreeBASIC. The fixed external
            ' C alias lists remain case-sensitive and do not use this matcher.
            If regcomp(@.Compiled, StrPtr(.PatternText), REG_EXTENDED Or REG_ICASE Or REG_NOSUB) <> 0 Then
                FailureText = "unsafe function pattern requires a valid POSIX extended regular expression": Return 0
            End If
            .Ready = -1
        End With
        Count += 1
    Next Position
    Return -1
End Function

Private Function UnsafeFunctionPatternMatch(ByRef Entry As UnsafeFunctionPattern, ByRef LeafName As String, _
    ByRef QualifiedName As String, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ' Operators have a qualified semantic name but no identifier token. This
    ' follows LLVM's IdentifierInfo check for unqualified custom patterns.
    If Entry.NameMode = 0 AndAlso Len(LeafName) = 0 Then Return 0
    Dim As String MatchText = LeafName
    If Entry.NameMode > 0 Then MatchText = QualifiedName
    If Entry.NameMode = 2 Then MatchText = "::" + MatchText
    WorkLeft -= (Len(MatchText) + 1) * (Len(Entry.PatternText) + 1)
    If WorkLeft < 0 Then FailureText = "unsafe function regex work budget exceeded": Return 0
    Dim As Integer ResultCode = regnexec(@Entry.Compiled, StrPtr(MatchText), Len(MatchText), 0, 0, 0)
    If ResultCode = 0 Then Return -1
    If ResultCode <> REG_NOMATCH Then FailureText = "unsafe function regex matching failed"
    Return 0
End Function

#EndIf
' end of fb_linter_unsafe_function_patterns.bi
