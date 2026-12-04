' Project: fb-linter compiler-fact reporting
' File: fb_linter_constant_rules.bi
' Purpose: Share source-span helpers and compiler-valued finding reporting.
' Responsibilities: Span matching, include suppressions and finding deduplication.
' This file intentionally does NOT parse CASE or Boolean statement structure.
'
' Boolean and CASE policies use compiler-owned consumers. Remaining callers
' use source-span helpers while their rule migrations continue. Source-cache
' entries remain owned by the shared cache; this module owns only its
' suppression indexes for the current root.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.

#Ifndef FB_LINTER_CONSTANT_RULES_BI
#Define FB_LINTER_CONSTANT_RULES_BI
#Include Once "fb_linter_semantic_source_policy.bi"

Type ConstantSourceSuppression
    CacheIndex As LongInt
    LineNumber As LongInt
    RuleText As String
End Type

' Header suppressions belong to this root scan. Findings themselves remain
' process-wide so the same header site is not duplicated by another root.
Dim Shared ConstantSuppressionSources() As Integer
Dim Shared ConstantSourceSuppressions() As ConstantSourceSuppression
Dim Shared As LongInt ConstantSourceSuppressionCount

' -------------------------------------------------------------------------
' Physical range recovery and source token boundaries
' -------------------------------------------------------------------------

Sub ConstantTrimRange(ByRef CodeText As String, ByRef FirstPosition As LongInt, ByRef EndPosition As LongInt)
    Do While FirstPosition < EndPosition
        If InStr(" " + Chr(9), Mid(CodeText, FirstPosition, 1)) = 0 Then Exit Do
        FirstPosition += 1
    Loop
    Do While EndPosition > FirstPosition
        If InStr(" " + Chr(9), Mid(CodeText, EndPosition - 1, 1)) = 0 Then Exit Do
        EndPosition -= 1
    Loop
End Sub

Function ConstantPointPosition(ByVal SourceLine As LongInt, ByVal SourceColumn As LongInt, _
    ByVal CodeLength As LongInt, OriginLines() As LongInt, OriginColumns() As LongInt) As LongInt
    Dim As LongInt LowPosition = 1
    Dim As LongInt HighPosition = CodeLength
    Dim As LongInt MiddlePosition
    Do While LowPosition <= HighPosition
        MiddlePosition = LowPosition + (HighPosition - LowPosition) \ 2
        If OriginLines(MiddlePosition) = SourceLine AndAlso OriginColumns(MiddlePosition) = SourceColumn Then Return MiddlePosition
        If OriginLines(MiddlePosition) < SourceLine OrElse _
           (OriginLines(MiddlePosition) = SourceLine AndAlso OriginColumns(MiddlePosition) < SourceColumn) Then
            LowPosition = MiddlePosition + 1
        Else
            HighPosition = MiddlePosition - 1
        End If
    Loop
    Return 0
End Function

Function ConstantRangeFact(ByVal SourceIndex As Integer, ByRef CodeText As String, _
    ByVal FirstPosition As LongInt, ByVal EndPosition As LongInt, _
    OriginLines() As LongInt, OriginColumns() As LongInt, ByVal RequireValue As Integer = -1) As LongInt
    ConstantTrimRange CodeText, FirstPosition, EndPosition
    If FirstPosition < 1 OrElse EndPosition > Len(CodeText) + 1 OrElse EndPosition <= FirstPosition Then Return -1
    Return ConstantExpressionAt(SourceIndex, OriginLines(FirstPosition), OriginColumns(FirstPosition) - 1, _
        OriginLines(EndPosition - 1), OriginColumns(EndPosition - 1), RequireValue)
End Function

Function ConstantClosingParen(ByRef CodeText As String, ByVal FirstPosition As LongInt, _
    ByVal EndPosition As LongInt, ByVal OptionEscapeActive As Integer) As LongInt
    Dim As LongInt Depth
    Dim As LongInt Position = FirstPosition
    Dim As Integer LiteralEnd
    Do While Position < EndPosition
        LiteralEnd = StringLiteralEndPosition(CodeText, CInt(Position), OptionEscapeActive)
        If LiteralEnd < 0 Then Return 0
        If LiteralEnd > 0 Then
            Position = LiteralEnd + 1
            Continue Do
        End If
        Select Case Mid(CodeText, Position, 1)
        Case "(": Depth += 1
        Case ")"
            Depth -= 1
            If Depth = 0 Then Return Position
            If Depth < 0 Then Return 0
        End Select
        Position += 1
    Loop
    Return 0
End Function

Sub ConstantStripParens(ByRef CodeText As String, ByRef FirstPosition As LongInt, _
    ByRef EndPosition As LongInt, ByVal OptionEscapeActive As Integer)
    ConstantTrimRange CodeText, FirstPosition, EndPosition
    Do While FirstPosition < EndPosition
        If Mid(CodeText, FirstPosition, 1) <> "(" Then Exit Do
        If ConstantClosingParen(CodeText, FirstPosition, EndPosition, OptionEscapeActive) <> EndPosition - 1 Then Exit Do
        FirstPosition += 1
        EndPosition -= 1
        ConstantTrimRange CodeText, FirstPosition, EndPosition
    Loop
End Sub

' -------------------------------------------------------------------------
' Independent comparison and conditional-test consumers
' -------------------------------------------------------------------------

' Reporting is shared by semantic passes that run before physical traversal.
' Initialize once per root so included suppressions have the same lifetime.
Sub ConstantInitializeReporting()
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
End Sub

Sub ConstantFinishReporting()
    ConstantSourceSuppressionCount = 0
    Erase ConstantSuppressionSources
    Erase ConstantSourceSuppressions
End Sub

Function ConstantIncludedSuppressed(ByRef SourcePath As String, ByVal LineNumber As LongInt, _
    ByRef RuleId As String, ByVal CompleteOut As Integer Ptr = 0) As Integer
    ' Policy precedence needs a read-only local allowance query before
    ' publication. The optional result distinguishes a valid match from an
    ' unavailable cache, without borrowing ConstantExpressionFactsComplete.
    If CompleteOut <> 0 Then *CompleteOut = 0
    Dim As LongInt CacheIndex = SourceCacheLoad(SourcePath) - 1
    Dim As LongInt TargetLine
    Dim As Integer BlockDepth
    Dim As Integer HasReason
    Dim As String SourceLine
    Dim As String CommentText
    Dim As String CodeText
    Dim As String CommandText
    Dim As String RulesText
    Dim As LongInt SourceLineCount
    If Options.HonorSuppressions = 0 Then
        If CompleteOut <> 0 Then *CompleteOut = -1
        Return 0
    End If
    If CacheIndex < 0 Then
        ConstantExpressionFactsComplete = 0
        Return -1
    End If
    If CacheIndex > UBound(ConstantSuppressionSources) Then ReDim Preserve ConstantSuppressionSources(0 To CacheIndex)
    If ConstantSuppressionSources(CacheIndex) = 0 Then
        With SourceCacheFiles(CacheIndex)
            SourceLineCount = .LineCount
            If .FirstUnicodeLineIndex >= 0 Then SourceLineCount = .UnicodeLineCount
        End With
        For SourceLineNumber As LongInt = 1 To SourceLineCount
            With SourceCacheFiles(CacheIndex)
                If .FirstUnicodeLineIndex >= 0 Then
                    SourceLine = SourceCacheUnicodeLines(.FirstUnicodeLineIndex + SourceLineNumber - 1)
                Else
                    SourceLine = SourceCacheLines(.FirstLineIndex + SourceLineNumber - 1)
                End If
            End With
            CommentText = SuppressionCommentText(SourceLine, BlockDepth)
            CodeText = StripBlockCommentsWithState(SourceLine, BlockDepth)
            If Len(CommentText) = 0 Then Continue For
            If ExtractLintSuppression(CommentText, CommandText, RulesText, HasReason) = 0 Then Continue For
            TargetLine = 0
            Select Case CommandText
            Case "DISABLE-LINE", "IGNORE-LINE", "ALLOW-LINE", "NOQA": TargetLine = SourceLineNumber
            Case "DISABLE-NEXT-LINE", "IGNORE-NEXT-LINE", "ALLOW-NEXT-LINE": TargetLine = SourceLineNumber + 1
            End Select
            If TargetLine = 0 Then Continue For
            If ConstantSourceSuppressionCount >= FBLINT_MAX_SEMANTIC_EXPRESSION_SPANS Then
                ConstantExpressionFactsComplete = 0
                Return -1
            End If
            If ConstantSourceSuppressionCount > UBound(ConstantSourceSuppressions) Then _
                ReDim Preserve ConstantSourceSuppressions(0 To (UBound(ConstantSourceSuppressions) * 2) + 1)
            With ConstantSourceSuppressions(ConstantSourceSuppressionCount)
                .CacheIndex = CacheIndex
                .LineNumber = TargetLine
                .RuleText = RulesText
            End With
            ConstantSourceSuppressionCount += 1
        Next SourceLineNumber
        ConstantSuppressionSources(CacheIndex) = -1
    End If
    For SuppressionIndex As LongInt = 0 To ConstantSourceSuppressionCount - 1
        With ConstantSourceSuppressions(SuppressionIndex)
            If .CacheIndex = CacheIndex AndAlso .LineNumber = LineNumber AndAlso SuppressionRulesMatch(.RuleText, RuleId) Then
                If CompleteOut <> 0 Then *CompleteOut = -1
                Return -1
            End If
        End With
    Next SuppressionIndex
    If CompleteOut <> 0 Then *CompleteOut = -1
    Return 0
End Function

' Numeric findings use the producer's actual conditional-evaluation interval.
' PPB opens before cExpression(); PPD closes after the final condition token.
' The selected branch body is outside this interval, even when it starts on
' the following line or contains continuations. Macro calls keep their native
' invocation coordinates; their spelling does not decide evaluation context.
' One synchronous model owns the shared work budget. Exhaustion is reported
' as an analysis failure rather than silently dropping an unbounded tail.
Dim Shared As LongInt ConstantPreprocessorOwner, ConstantPreprocessorWork

Private Function ConstantSiteIsPreprocessor(ByRef SourcePath As String, _
    ByVal LineNumber As LongInt, ByVal ColumnNumber As LongInt) As Integer
    If Schema27FactsComplete = 0 OrElse Schema27IndexNonce <= 0 Then Return 0
    If ConstantPreprocessorOwner <> Schema27IndexNonce Then
        ConstantPreprocessorOwner = Schema27IndexNonce
        ConstantPreprocessorWork = 8 * SCHEMA27_ROW_LIMIT
    End If
    Dim As String SourceKey = ComparablePath(SourcePath)
    Dim As LongInt RowIndex = Schema27First("PPB")
    Do While RowIndex > 0
        ConstantPreprocessorWork -= 1
        If ConstantPreprocessorWork < 0 Then
            If ConstantPreprocessorWork = -1 Then _
                RecordAnalysisFailure "fb-linter: numeric preprocessor context budget exceeded for " + SourcePath
            Return -1
        End If
        Dim As LongInt DecisionRow = Schema27Find("PPD", Schema27Value(RowIndex, 1))
        ' Only evaluated conditions contain numeric parser observations. Both
        ' endpoints must be physical and name this same source before a site
        ' can be excluded. Columns in the model are zero-based, unlike reports.
        If Schema27Value(DecisionRow, 2) = "evaluated" AndAlso _
           Schema27Number(RowIndex, 8) = 1 AndAlso Schema27Number(DecisionRow, 5) = 1 AndAlso _
           ComparablePath(Schema27Value(RowIndex, 9)) = SourceKey AndAlso _
           ComparablePath(Schema27Value(DecisionRow, 6)) = SourceKey Then
            Dim As LongInt StartLine = Schema27Number(RowIndex, 10)
            Dim As LongInt EndLine = Schema27Number(DecisionRow, 9)
            If LineNumber >= StartLine AndAlso LineNumber <= EndLine AndAlso _
               (LineNumber > StartLine OrElse ColumnNumber - 1 >= Schema27Number(RowIndex, 11)) AndAlso _
               (LineNumber < EndLine OrElse ColumnNumber - 1 < Schema27Number(DecisionRow, 10)) Then Return -1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' A final macro token may have generated coordinates, so PPD alone cannot
    ' delimit its physical invocation. MI records the real expansion attempt
    ' and LOC preserves the complete invocation, including source arguments.
    ' A body expansion retains its branch ID too; row ordering is what proves
    ' that expansion occurred during condition evaluation rather than the body.
    RowIndex = Schema27First("MI")
    Do While RowIndex > 0
        ConstantPreprocessorWork -= 1
        If ConstantPreprocessorWork < 0 Then
            If ConstantPreprocessorWork = -1 Then _
                RecordAnalysisFailure "fb-linter: numeric preprocessor context budget exceeded for " + SourcePath
            Return -1
        End If
        Dim As LongInt BranchRow = Schema27Find("PPB", Schema27Value(RowIndex, 6))
        Dim As LongInt DecisionRow = Schema27Find("PPD", Schema27Value(RowIndex, 6))
        If BranchRow > 0 AndAlso RowIndex > BranchRow AndAlso RowIndex < DecisionRow AndAlso _
           Schema27Value(DecisionRow, 2) = "evaluated" Then
            Dim As LongInt LocationRow = Schema27Find("LOC", "macro-attempt", Schema27Value(RowIndex, 1), "invocation")
            If Schema27Value(LocationRow, 11) <> "mapped" Then _
                LocationRow = Schema27Find("LOC", "macro-attempt", Schema27Value(RowIndex, 1), "name")
            Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
            Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
            If Schema27Value(LocationRow, 11) = "mapped" AndAlso _
               ComparablePath(Schema27Value(FileRow, 2)) = SourceKey Then
                Dim As LongInt StartLine = Schema27Number(LocationRow, 5)
                Dim As LongInt EndLine = Schema27Number(LocationRow, 7)
                If LineNumber >= StartLine AndAlso LineNumber <= EndLine AndAlso _
                   (LineNumber > StartLine OrElse ColumnNumber - 1 >= Schema27Number(LocationRow, 6)) AndAlso _
                   (LineNumber < EndLine OrElse ColumnNumber - 1 < Schema27Number(LocationRow, 8)) Then Return -1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return 0
End Function

Sub ConstantReportAt(ByRef SourcePath As String, ByVal LineNumber As LongInt, _
    ByVal ColumnNumber As LongInt, ByRef RuleId As String, ByRef MessageText As String, _
    ByRef Category As String = "bool", ByVal Severity As Integer = SEVERITY_WARNING)
    Dim As String ReportPath = SourcePath
    Dim As String ReportKey = ComparablePath(SourcePath)
    ' Compiler SDK files supply language/runtime declarations to this model;
    ' they are reported only when explicitly selected as the current input.
    If CompilerPolicySdkSource(SourcePath) AndAlso _
        ReportKey <> ComparablePath(FblintSemanticAnalyzedFile) Then Exit Sub
    If Category = "num" AndAlso ConstantSiteIsPreprocessor(SourcePath, LineNumber, ColumnNumber) Then Exit Sub
    If ReportKey = ComparablePath(FblintSemanticAnalyzedFile) Then
        ReportPath = FblintSemanticAnalyzedFile
    ElseIf ConstantIncludedSuppressed(SourcePath, LineNumber, RuleId) Then
        Exit Sub
    End If
    ' Parenthesized E facts and independently compiled roots can describe the
    ' same source claim. Distinct operator sites still produce distinct findings.
    If FindingExistsExact(ReportKey, LineNumber, ColumnNumber, _
       RuleId, MessageText) Then Exit Sub
    AddFinding ReportPath, CInt(LineNumber), CInt(ColumnNumber), RuleId, Severity, Category, MessageText
End Sub

#Include Once "fb_linter_assignment_rules.bi"

#EndIf
' end of fb_linter_constant_rules.bi
