' Project: fb-linter physical source formatting
' File: fb_linter_source_indentation.bi
' Purpose: Check independently selected physical indentation-prefix policies.
' Responsibilities: Tab/mixed prefixes, decoded source views and real sites.
' This file intentionally does NOT infer block depth or rewrite source layout.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SOURCE_INDENTATION_BI
#Define FB_LINTER_SOURCE_INDENTATION_BI

Function SourceIndentationRulesEnabled() As Integer
    ' These independent conventions do not change the existing strict all-tab
    ' policy or the continuation-exempt statement-indentation convention.
    Return SelectedRuleCount > 0 AndAlso (RuleIsEnabled("FBL-FMT-009", "format") OrElse _
        RuleIsEnabled("FBL-FMT-010", "format"))
End Function

Function SourceIndentationPrefixFacts(ByRef SourceLine As String, ByVal DeclaredUtf8 As Integer, _
    ByRef FirstTabColumn As Integer, ByRef MixedPrefix As Integer) As Integer

    Dim As Integer Position = 1, ByteLength, PrefixActive = -1, HasSpace
    Dim As UInteger CodePoint
    FirstTabColumn = 0: MixedPrefix = 0
    Do While Position <= Len(SourceLine)
        If CompSecReadUtf8Character(SourceLine, Position, CodePoint, ByteLength) = 0 Then
            If DeclaredUtf8 Then Return 0
            ' Undeclared legacy bytes are source data, not guessed indentation.
            ByteLength = 1: CodePoint = 0
        End If
        If PrefixActive Then
            Select Case CodePoint
            Case ASCII_HORIZONTAL_TAB
                ' Prefix characters are ASCII, so this is also a UTF-16 column.
                If FirstTabColumn = 0 Then FirstTabColumn = Position
            Case 32
                HasSpace = -1
            Case 12
                ' Form feed belongs to the upstream indentation prefix but
                ' is neither a space nor a tab in the mixed-prefix test.
            Case Else
                PrefixActive = 0
            End Select
        End If
        Position += ByteLength
        ' Only declared UTF-8 needs whole-line validation. Wide cache text has
        ' already been decoded, but is validated here by the same contract.
        If PrefixActive = 0 AndAlso DeclaredUtf8 = 0 Then Exit Do
    Loop
    MixedPrefix = (HasSpace <> 0 AndAlso FirstTabColumn > 0)
    Return -1
End Function

Sub RunSourceIndentationChecks(ByRef FilePath As String, ByVal CacheIndex As Integer)
    If SourceIndentationRulesEnabled() = 0 Then Exit Sub
    Dim As Integer FirstLineIndex, LineCount, WideSource, DeclaredUtf8
    If SourceBudgetReadView(FilePath, CacheIndex, FirstLineIndex, LineCount, WideSource) = 0 Then Exit Sub
    If LineCount = 0 Then Exit Sub
    DeclaredUtf8 = SourceCacheFiles(CacheIndex).HasUnicodeBom
    Dim As Integer FirstTabs(Any), MixedPrefixes(Any)
    ReDim FirstTabs(0 To LineCount - 1): ReDim MixedPrefixes(0 To LineCount - 1)
    ' Retain small prefix facts until every declared source line is valid.
    ' A bad late encoding cannot leave successful early presentation sites.
    For LineIndex As Integer = 0 To LineCount - 1
        Dim As String SourceLine
        If WideSource Then
            SourceLine = SourceCacheUnicodeLines(FirstLineIndex + LineIndex)
        Else
            SourceLine = SourceCacheLines(FirstLineIndex + LineIndex)
            If LineIndex = 0 AndAlso Left(SourceLine, 3) = Chr(&HEF, &HBB, &HBF) Then SourceLine = Mid(SourceLine, 4)
        End If
        If SourceIndentationPrefixFacts(SourceLine, DeclaredUtf8, FirstTabs(LineIndex), MixedPrefixes(LineIndex)) = 0 Then
            RecordAnalysisFailure "fb-linter: invalid declared UTF-8 indentation view for " + FilePath: Exit Sub
        End If
    Next LineIndex
    For LineIndex As Integer = 0 To LineCount - 1
        If MixedPrefixes(LineIndex) Then
            AddFinding FilePath, LineIndex + 1, 1, "FBL-FMT-009", SEVERITY_WARNING, "format", _
                "Physical indentation prefix contains both spaces and tabs."
        End If
        If FirstTabs(LineIndex) > 0 Then
            AddFinding FilePath, LineIndex + 1, FirstTabs(LineIndex), "FBL-FMT-010", SEVERITY_WARNING, "format", _
                "Physical indentation prefix contains a tab."
        End If
    Next LineIndex
End Sub

#EndIf
' end of fb_linter_source_indentation.bi
