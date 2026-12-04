' Project: fb-linter Unicode security checks
' File: fb_linter_bidi_rules.bi
' Purpose: Find directional contexts left open by comments or decoded literals.
' Responsibilities: Context balancing, compiler values and physical reporting.
' This file intentionally does NOT evaluate escapes, fold source or rewrite it.
'
' The raw-character policy is separate. Balanced directional text can be
' intentional, while an open context can visually escape the containing text.
' Compiler C/E records, not source spelling, supply each literal's value.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.

#Ifndef FB_LINTER_BIDI_RULES_BI
#Define FB_LINTER_BIDI_RULES_BI


' -------------------------------------------------------------------------
' Physical views and reporting, including user headers
' -------------------------------------------------------------------------

Function BidiSourceLine(ByVal CacheIndex As Integer, ByVal LineNumber As Integer) As String
    Dim As String SourceLine
    With SourceCacheFiles(CacheIndex)
        If .FirstUnicodeLineIndex >= 0 Then
            Return SourceCacheUnicodeLines(.FirstUnicodeLineIndex + LineNumber - 1)
        End If
        SourceLine = SourceCacheLines(.FirstLineIndex + LineNumber - 1)
        If LineNumber = 1 AndAlso Left(SourceLine, 3) = Chr(&HEF) + Chr(&HBB) + Chr(&HBF) Then
            ' The UTF-8 BOM is metadata, not a physical source column.
            SourceLine = Mid(SourceLine, 4)
        End If
        Return SourceLine
    End With
End Function

Sub BidiReportAt(ByRef RootPath As String, ByRef SourcePath As String, ByVal LineNumber As Integer, _
    ByVal ColumnNumber As Integer, SuppressedLines() As Integer, ByRef MessageText As String)
    Dim As String ReportPath = SourcePath
    Dim As String PathKey = ComparablePath(SourcePath)
    If LineNumber < 1 OrElse LineNumber > UBound(SuppressedLines) Then Exit Sub
    If PathKey = ComparablePath(RootPath) Then
        ' The ordinary reporter owns root suppression-use accounting.
        ReportPath = RootPath
    ElseIf Options.HonorSuppressions <> 0 AndAlso SuppressedLines(LineNumber) <> 0 Then
        Exit Sub
    End If
    For FindingIndex As Integer = 0 To FindingCount - 1
        With Findings(FindingIndex)
            If .RuleId = "FBL-SEC-015" AndAlso .Line = LineNumber AndAlso _
               .Column = ColumnNumber AndAlso .Message = MessageText AndAlso _
               ComparablePath(.Path) = PathKey Then Exit Sub
        End With
    Next FindingIndex
    AddFinding ReportPath, LineNumber, ColumnNumber, "FBL-SEC-015", SEVERITY_WARNING, "sec", MessageText
End Sub

Sub BidiAnalysisUnavailable(ByRef SourcePath As String)
    Print "fb-linter: could not analyze bidirectional contexts: "; SourcePath
    OperationalErrorCount += 1
    BidiSemanticCoverageComplete = 0
End Sub

Function BidiCollectSuppressions(ByVal CacheIndex As Integer, ByVal LineCount As Integer, _
    ByVal KnownNoEscape As Integer, SuppressedLines() As Integer) As Integer
    Dim As Integer BlockDepth, OptionEscapeActive, HasReason, TargetLine
    Dim As String SourceLine, MaskedLine, CommentTags, CommentText, CommandText, RulesText
    ReDim SuppressedLines(1 To LineCount + 1)
    For LineNumber As Integer = 1 To LineCount
        SourceLine = BidiSourceLine(CacheIndex, LineNumber)
        If SourceMaskLine(SourceLine, BlockDepth, OptionEscapeActive, MaskedLine, -1, _
           KnownNoEscape, @CommentTags) = 0 Then Return 0
        If KnownNoEscape = 0 AndAlso (Trim(MaskedLine) = "OPTION NOKEYWORD" OrElse _
           StartsWithText(Trim(MaskedLine), "OPTION NOKEYWORD ")) Then
            ' Legacy modules can remove REM from the keyword table. The
            ' shared lexer does not retain that table or include-scope changes.
            ' Refuse a comment claim rather than treating an identifier as REM.
            Return 0
        End If
        If Options.HonorSuppressions = 0 Then Continue For
        For Position As Integer = 1 To Len(CommentTags)
            If Asc(CommentTags, Position) <> SOURCE_COMMENT_LINE_FIRST Then Continue For
            CommentText = Mid(SourceLine, Position)
            If ExtractLintSuppression(CommentText, CommandText, RulesText, HasReason) = 0 Then Exit For
            If SuppressionRulesMatch(RulesText, "FBL-SEC-015") = 0 Then Exit For
            TargetLine = LineNumber
            Select Case UCase(CommandText)
            Case "DISABLE-LINE", "IGNORE-LINE", "ALLOW-LINE", "NOQA"
            Case "DISABLE-NEXT-LINE", "IGNORE-NEXT-LINE", "ALLOW-NEXT-LINE"
                TargetLine += 1
            Case Else
                Exit For
            End Select
            SuppressedLines(TargetLine) = -1
            Exit For
        Next Position
    Next LineNumber
    Return -1
End Function

Sub BidiCheckSource(ByRef RootPath As String, ByRef SourcePath As String, ByVal SourceIndex As Integer)
    Dim As Integer CacheIndex = SourceCacheLoad(SourcePath) - 1
    Dim As Integer LineCount, HasFinalNewline, KnownNoEscape, BlockDepth, OptionEscapeActive
    Dim As Integer CommentStartLine, CommentStartColumn, LineCommentActive, TagValue, LiteralValid, LiteralColumn
    Dim As LongInt FactIndex
    Dim As BidiContextState CommentState
    Dim As String SourceLine, MaskedLine, CommentTags, ReportedColumns
    Dim As String CommentMessage = "comment ends with an unclosed Unicode bidirectional embedding, override or isolate."
    Dim As String LiteralMessage = "compiler-decoded string literal ends with an unclosed Unicode bidirectional embedding, override or isolate."
    Dim SuppressedLines() As Integer
    If CacheIndex < 0 Then
        BidiAnalysisUnavailable SourcePath
        Exit Sub
    End If
    With SourceCacheFiles(CacheIndex)
        LineCount = .LineCount
        HasFinalNewline = .HasFinalNewline
        If .FirstUnicodeLineIndex >= 0 Then
            LineCount = .UnicodeLineCount
            HasFinalNewline = .UnicodeHasFinalNewline
        ElseIf .HasWideEncoding <> 0 Then
            BidiAnalysisUnavailable SourcePath
            Exit Sub
        End If
        If Len(.UnicodeError) > 0 OrElse .RawByteLength > SOURCE_UNICODE_MAX_BYTES OrElse _
           LineCount > SOURCE_UNICODE_MAX_LINES Then
            BidiAnalysisUnavailable SourcePath
            Exit Sub
        End If
    End With
    KnownNoEscape = (FblintSemanticAuthoritative <> 0 AndAlso ConstantExpressionDialect = "fb")
    TraceLog "bidirectional source lines=" + Str(LineCount) + ", source-index=" + Str(SourceIndex)
    If BidiCollectSuppressions(CacheIndex, LineCount, KnownNoEscape, SuppressedLines()) = 0 Then
        TraceLog "bidirectional comment boundaries unavailable: " + SourcePath
        BidiSemanticCoverageComplete = 0
        Exit Sub
    End If
    For LineNumber As Integer = 1 To LineCount
        SourceLine = BidiSourceLine(CacheIndex, LineNumber)
        If SourceMaskLine(SourceLine, BlockDepth, OptionEscapeActive, MaskedLine, -1, _
           KnownNoEscape, @CommentTags) = 0 Then Exit Sub
        LineCommentActive = 0
        For Position As Integer = 1 To Len(SourceLine)
            TagValue = Asc(CommentTags, Position)
            If TagValue = 0 Then Continue For
            If TagValue = SOURCE_COMMENT_BLOCK_FIRST OrElse TagValue = SOURCE_COMMENT_LINE_FIRST Then
                BidiResetContext CommentState
                CommentStartLine = LineNumber
                CommentStartColumn = Position
                If SourceCacheFiles(CacheIndex).HasWideEncoding <> 0 Then CommentStartColumn = 1
                LineCommentActive = (TagValue = SOURCE_COMMENT_LINE_FIRST)
            End If
            If BidiAdvanceContext(CommentState, BidiUtf8ControlAt(SourceLine, Position)) = 0 Then
                BidiAnalysisUnavailable SourcePath
                Exit Sub
            End If
            If TagValue = SOURCE_COMMENT_BLOCK_LAST Then
                If CommentState.Depth > 0 Then _
                    BidiReportAt RootPath, SourcePath, CommentStartLine, CommentStartColumn, SuppressedLines(), CommentMessage
                BidiResetContext CommentState
            End If
        Next Position
        If LineCommentActive <> 0 Then
            If CommentState.Depth > 0 Then _
                BidiReportAt RootPath, SourcePath, CommentStartLine, CommentStartColumn, SuppressedLines(), CommentMessage
            BidiResetContext CommentState
        ElseIf LineNumber < LineCount OrElse HasFinalNewline <> 0 Then
            BidiResetContext CommentState
        End If

        If SourceIndex < 0 OrElse ConstantExpressionFactsComplete = 0 Then Continue For
        ReportedColumns = String(Len(SourceLine), Chr(0))
        FactIndex = ConstantExpressionLineHeads(ConstantExpressionLineHash(SourceIndex, LineNumber)) - 1
        Do While FactIndex >= 0 AndAlso FactIndex < ConstantExpressionFactCount
            With ConstantExpressionFacts(FactIndex)
                If .SourceIndex = SourceIndex AndAlso .StartLine = LineNumber AndAlso _
                   Len(.ConceptOperator) = 0 AndAlso _
                   ((.DataTypeId And 31) = 4 OrElse (.DataTypeId And 31) = 7) AndAlso _
                   .StartColumn >= 0 AndAlso .StartColumn < Len(SourceLine) Then
                    ' Sidecar columns are zero-based; source helpers and
                    ' user-facing findings use one-based physical columns.
                    LiteralColumn = CInt(.StartColumn) + 1
                    ' A folded conversion, Chr call or constant-name use can
                    ' share the literal symbol. Its source is not a literal
                    ' token. Adjacent literal tokens, however, are one compiler
                    ' value and retain their combined physical range.
                    If SourceLiteralEnd(MaskedLine, LiteralColumn, OptionEscapeActive, KnownNoEscape) > 0 AndAlso _
                       Asc(ReportedColumns, LiteralColumn) = 0 Then
                        If .NodeClass <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse _
                           (.ValueKind <> "bytes" AndAlso .ValueKind <> "wide-units") Then
                            ' Cross-target wide/narrow adjacent literals can
                            ' lower to a runtime concatenation, not a constant.
                            ' Keep other facts usable but fail the required
                            ' semantic coverage gate for this consumer.
                            BidiSemanticCoverageComplete = 0
                            TraceLog "compiler-decoded literal value unavailable: " + SourcePath + ":" + Str(LineNumber)
                        ElseIf BidiDecodedLiteral(.ValueKind, .ValueText, LiteralValid) <> 0 Then
                            BidiReportAt RootPath, SourcePath, LineNumber, LiteralColumn, SuppressedLines(), LiteralMessage
                            Mid(ReportedColumns, LiteralColumn, 1) = Chr(1)
                        End If
                        If .NodeClass = FBLINT_SEMANTIC_NODE_CLASS_VAR AndAlso _
                           (.ValueKind = "bytes" OrElse .ValueKind = "wide-units") AndAlso LiteralValid = 0 Then
                            BidiAnalysisUnavailable SourcePath
                            Exit Sub
                        End If
                    End If
                End If
                FactIndex = .LineNext - 1
            End With
        Loop
    Next LineNumber
    If BlockDepth > 0 AndAlso CommentState.Depth > 0 Then _
        BidiReportAt RootPath, SourcePath, CommentStartLine, CommentStartColumn, SuppressedLines(), CommentMessage
End Sub

Sub RunBidiRuleChecks(ByRef FilePath As String)
    Dim As Integer RootSourceIndex = -1
    Dim As Integer SourceIndex
    Dim As String RootKey = ComparablePath(FilePath)
    Dim As String CompilerIncludePath, CompilerKey, SourcePath
    If RuleIsEnabled("FBL-SEC-015", "sec") = 0 Then Exit Sub
    TraceLog "bidirectional facts: authoritative=" + Str(FblintSemanticAuthoritative) + _
        ", complete=" + Str(ConstantExpressionFactsComplete) + ", sources=" + Str(ConstantExpressionSourceCount)
    If FblintSemanticAuthoritative <> 0 AndAlso ConstantExpressionFactsComplete <> 0 AndAlso _
       IncludeDependenciesComplete <> 0 AndAlso _
       FblintSemanticAnalyzedFile = FilePath Then
        RootSourceIndex = ConstantExpressionSourceAt(FilePath)
        CompilerIncludePath = FblintFindCompilerIncludePath(FblintSemanticCachedCompiler)
        CompilerKey = ComparablePath(JoinPath(CompilerIncludePath, "_"))
        CompilerKey = Left(CompilerKey, Len(CompilerKey) - 1)
        For DependencyIndex As Integer = 0 To IncludeDependencyCount - 1
            SourcePath = IncludeDependencies(DependencyIndex).SourcePath
            If ComparablePath(SourcePath) = RootKey Then Continue For
            ' The dependency list also contains comments-only headers, which
            ' have no physical E facts. Exclude only the actual compiler binding
            ' directory, not user headers that happen to have a binding name.
            If Len(CompilerIncludePath) > 0 AndAlso _
               StartsWithText(IncludeDependencies(DependencyIndex).PathKey, CompilerKey) Then Continue For
            SourceIndex = ConstantExpressionSourceAt(SourcePath)
            If SourceIndex < 0 Then
                BidiAnalysisUnavailable SourcePath
                Exit Sub
            End If
            BidiCheckSource FilePath, SourcePath, SourceIndex
            If ConstantExpressionDialect <> "fb" AndAlso BidiSemanticCoverageComplete = 0 Then Exit Sub
        Next DependencyIndex
    End If
    TraceLog "bidirectional root index=" + Str(RootSourceIndex)
    BidiCheckSource FilePath, FilePath, RootSourceIndex
End Sub

#EndIf
' end of fb_linter_bidi_rules.bi
