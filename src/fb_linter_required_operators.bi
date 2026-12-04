' Project: fb-linter native operator presentation
' File: fb_linter_required_operators.bi
' Purpose: Review missing separation at native assignments and required operators.
' Responsibilities: Original roles, verified physical trivia and atomic advice.
' This file intentionally does NOT parse expressions or rewrite evaluation.
' Include after fb_linter_operator_gaps.bi, which owns shared physical tokens.
#Ifndef FB_LINTER_REQUIRED_OPERATORS_BI
#Define FB_LINTER_REQUIRED_OPERATORS_BI
#Include Once "fb_linter_operator_gaps.bi"

Private Function RequiredOperatorCode(ByRef Code As String) As Integer
    Return Schema20Choice(Code, "|equal|not-equal|less-than|less-or-equal|greater-than|greater-or-equal|logical-and|logical-or|identity-test|concatenate|")
End Function

' Initializer values do not always have an EX range: aggregates retain their
' elements and ANY intentionally has no value. Start at a native declaration
' name/formal and stop at its native statement/formal end. The shared lexer
' masks strings, comments and continuations; balanced type/bound parentheses
' keep their comparison operators out of the declaration's equality slot.
Private Function RequiredDeclarationOperator(ByVal NameLocation As LongInt, ByVal EndLocation As LongInt, _
    Bytes() As String, Files() As LongInt, ByVal FileCount As Integer, _
    Tokens() As OperatorGapToken, ByRef Count As Integer, Starts() As Integer, Ends() As Integer, _
    ByVal KnownNoEscape As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If NameLocation = 0 OrElse EndLocation = 0 Then
        FailureText = "required declaration boundaries are unavailable": Return 0
    End If
    If Schema27Value(NameLocation, 11) <> "mapped" OrElse Schema27Value(EndLocation, 11) <> "mapped" Then Return -1
    If Schema27Value(NameLocation, 4) <> Schema27Value(EndLocation, 4) Then Return -1
    Dim As KeywordContinuationCursor Cursor
    If KeywordContinuationLocation(NameLocation, Cursor, Bytes(), Files(), FileCount, WorkLeft, FailureText) = 0 Then Return 0
    ' An unnamed prototype's DCL range is its first grammar token, not a
    ' name. Keep that token: skipping '(' would leave an unmatched ')' and
    ' discard the later descriptor '=Any' despite a complete native span.
    Dim As Integer IncludeFirstToken
    If Schema27Value(NameLocation, 1) = "declaration" Then
        Dim As LongInt DeclarationRow = Schema27Find("DCL", Schema27Value(NameLocation, 2))
        IncludeFirstToken = (Schema27Value(DeclarationRow, 3) = "parameter-prototype" AndAlso _
                             Len(Schema27Value(DeclarationRow, 4)) = 0)
    End If
    Cursor.Offset = Schema27Number(NameLocation, IIf(IncludeFirstToken, 9, 10))
    Cursor.Limit = Schema27Number(EndLocation, 10)
    Cursor.LineNumber = Schema27Number(NameLocation, IIf(IncludeFirstToken, 5, 7))
    Cursor.ColumnNumber = Schema27Number(NameLocation, IIf(IncludeFirstToken, 6, 8))
    Dim As LongInt SpanBytes = Cursor.Limit - Cursor.Offset
    If SpanBytes = 0 Then Return -1
    If SpanBytes < 0 OrElse SpanBytes > LITERAL_SOURCE_RANGE_LIMIT OrElse Cursor.Limit > Len(Bytes(Cursor.FileSlot)) Then
        FailureText = "required declaration source span exceeds its bound": Return 0
    End If
    Dim As Integer Depth, BlockDepth, EscapeActive
    Do While Cursor.Offset < Cursor.Limit
        Dim As KeywordContinuationCursor LineStart = Cursor, Probe = Cursor
        WorkLeft -= SpanBytes * 3
        If WorkLeft < 0 Then FailureText = "required declaration mask budget exceeded": Return 0
        Dim As String LineText = Space(CInt(SpanBytes * 3)), MaskText
        If Len(LineText) <> SpanBytes * 3 Then FailureText = "required declaration allocation failed": Return 0
        Dim As Integer WrittenBytes, ByteLength
        Dim As UInteger CodePoint
        Do While Probe.Offset < Probe.Limit
            If KeywordContinuationScalar(Bytes(Probe.FileSlot), Probe, CodePoint, ByteLength, WorkLeft, FailureText) = 0 Then Return 0
            If CodePoint = 10 OrElse CodePoint = 13 Then
                If KeywordContinuationAdvance(Bytes(Probe.FileSlot), Probe, WorkLeft, FailureText) = 0 Then Return 0
                Exit Do
            End If
            Dim As Integer WrittenLength
            If CodePoint > &H10FFFF Then
                LineText[WrittenBytes] = CUByte(Asc(Bytes(Probe.FileSlot), CInt(Probe.Offset + 1))): WrittenLength = 1
            Else
                WrittenLength = SourceUnicodeWriteScalar(LineText, WrittenBytes, CodePoint)
                If WrittenLength = 0 Then FailureText = "required declaration encoding exceeds its bound": Return 0
            End If
            WrittenBytes += WrittenLength
            If KeywordContinuationAdvance(Bytes(Probe.FileSlot), Probe, WorkLeft, FailureText) = 0 Then Return 0
        Loop
        LineText = Left(LineText, WrittenBytes)
        EscapeActive = 0
        If SourceMaskLine(LineText, BlockDepth, EscapeActive, MaskText, 0, KnownNoEscape, 0, -1, -1) = 0 Then
            FailureText = "required declaration lexical boundaries are unavailable": Return 0
        End If
        Dim As KeywordContinuationCursor Position = LineStart
        Dim As Integer TextByte = 1
        Do While TextByte <= Len(MaskText)
            If KeywordContinuationScalar(Bytes(Position.FileSlot), Position, CodePoint, ByteLength, WorkLeft, FailureText) = 0 Then Return 0
            Dim As String Ch = Mid(MaskText, TextByte, 1)
            If Ch = "=" AndAlso Depth = 0 Then
                Dim As SemanticExpressionOrigin Origin
                Origin.FileRow = Position.FileRow: Origin.SourceRow = Position.SourceRow
                Origin.Path = Schema27Value(Position.FileRow, 2)
                Origin.StartByte = Position.Offset: Origin.EndByte = Position.Offset + ByteLength
                Origin.LineNumber = Position.LineNumber: Origin.EndLineNumber = Position.LineNumber
                Origin.ColumnNumber = Position.ColumnNumber + 1: Origin.EndColumnNumber = Position.ColumnNumber + 2
                Dim As KeywordContinuationCursor Look = Position
                If KeywordContinuationAdvance(Bytes(Look.FileSlot), Look, WorkLeft, FailureText) = 0 Then Return 0
                If Look.Offset < Look.Limit Then
                    Dim As UInteger NextPoint
                    Dim As Integer NextLength
                    If KeywordContinuationScalar(Bytes(Look.FileSlot), Look, NextPoint, NextLength, WorkLeft, FailureText) = 0 Then Return 0
                    If NextPoint = 62 Then Origin.EndByte += NextLength: Origin.EndColumnNumber += 1
                End If
                Return OperatorGapsAdd(Origin, Tokens(), Count, Starts(), Ends(), WorkLeft, FailureText)
            End If
            If Ch = "(" OrElse Ch = "[" OrElse Ch = "{" Then
                Depth += 1
                If Depth > MAX_STACK_DEPTH Then FailureText = "required declaration nesting exceeds its bound": Return 0
            ElseIf Ch = ")" OrElse Ch = "]" OrElse Ch = "}" Then
                ' A physical macro-argument name can end inside its caller's
                ' delimiters. That does not invent a written declaration '='.
                If Depth = 0 Then Return -1
                Depth -= 1
            ElseIf Depth = 0 AndAlso (Ch = "," OrElse Ch = ":") Then
                Return -1
            End If
            If CodePoint > &H10FFFF OrElse CodePoint < &H80 Then
                TextByte += 1
            ElseIf CodePoint < &H800 Then
                TextByte += 2
            ElseIf CodePoint < &H10000 Then
                TextByte += 3
            Else
                TextByte += 4
            End If
            If KeywordContinuationAdvance(Bytes(Position.FileSlot), Position, WorkLeft, FailureText) = 0 Then Return 0
        Loop
        Cursor = Probe
    Loop
    Return -1
End Function

Private Function RequiredOperatorReview(ByRef Origin As SemanticExpressionOrigin, _
    Bytes() As String, Files() As LongInt, ByVal FileCount As Integer, Tokens() As OperatorGapToken, Ends() As Integer, _
    Pending() As OperatorSpacingFinding, ByRef PendingCount As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ' A retained RHS can also expose the final '=' of a word compound such
    ' as And=. Its complete native assignment token owns that punctuation.
    Dim As Integer Current = Ends(OperatorGapsBucket(Origin.FileRow, Origin.EndByte))
    Do While Current > 0
        If SemanticValueSpendWork(WorkLeft, "required operator containment budget exceeded", FailureText) = 0 Then Return 0
        With Tokens(Current).Origin
            If .FileRow = Origin.FileRow AndAlso .EndByte = Origin.EndByte AndAlso .StartByte < Origin.StartByte Then Return -1
        End With
        Current = Tokens(Current).NextEnd
    Loop
    Dim As Integer Slot = OperatorSpacingFile(Origin.FileRow, Files(), FileCount, WorkLeft, FailureText)
    If Slot = 0 Then Return 0
    Dim As KeywordContinuationCursor SourceEncoding
    KeywordContinuationEncoding Origin.FileRow, SourceEncoding
    Dim As Integer UnitBytes = IIf(SourceEncoding.UnitBytes > 0, SourceEncoding.UnitBytes, 1)
    Dim As Integer BeforeSpace = BinarySpacingTrivia(Bytes(Slot), Origin.StartByte - UnitBytes, -1, SourceEncoding, WorkLeft, FailureText)
    Dim As Integer AfterSpace = BinarySpacingTrivia(Bytes(Slot), Origin.EndByte, 1, SourceEncoding, WorkLeft, FailureText)
    If Len(FailureText) Then Return 0
    If BeforeSpace = 0 OrElse AfterSpace = 0 Then
        Dim As String RuleId = "FBL-FMT-031"
        Return OperatorSpacingStage(Origin, RuleId, Pending(), PendingCount, FailureText)
    End If
    Return -1
End Function

' -------------------------------------------------------------------------
' Complete native coverage before reporting a source-only presentation issue
' -------------------------------------------------------------------------

Sub RunRequiredOperatorChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled("FBL-FMT-031", "format") = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: required operators need native ownership for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String Required(0 To 4) = {"parsed-expression-origins", "parsed-macro-expressions", _
            "parsed-unary-prefixes", "source-assignment-inputs", "formal-parameter-spans"}
        For Slot As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Slot)) = 0 Then
                RecordAnalysisFailure "fb-linter: required operators need " + Required(Slot) + " for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = OPERATOR_GAPS_WORK_LIMIT, ByteCount
    Dim As String FailureText, Bytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount, Count, PendingCount
    Dim As OperatorGapToken Tokens()
    ReDim Tokens(0 To 31)
    Dim As Integer Starts(), Ends()
    ReDim Starts(0 To OPERATOR_GAPS_BUCKETS - 1), Ends(0 To OPERATOR_GAPS_BUCKETS - 1)
    Dim As OperatorSpacingFinding Pending()
    ReDim Pending(0 To 31)
    If DeniedVerifySources(Bytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As Integer KnownNoEscape = Schema27CompilerUsesModernFb(WorkLeft)
    If SourceCommentNativeKeywordState(WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: required declaration keyword state is unavailable for " + RootPath: Exit Sub
    End If
    Dim As LongInt RowIndex = Schema27First("EX")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "required operator expression budget exceeded", FailureText) = 0 Then Exit Do
        Dim As String Family = Schema27Value(RowIndex, 2), Code = Schema27Value(RowIndex, 3)
        If Schema20Choice(Family, "|binary|unary|") AndAlso RequiredOperatorCode(Code) Then
            Dim As SemanticExpressionFact Fact
            If SemanticExpressionRead(Schema27Number(RowIndex, 1), Fact) = 0 Then
                FailureText = "required operator original expression is unavailable": Exit Do
            End If
            ' The lowering of &= manufactures a binary concatenation node at
            ' the compound token. Only its native assignment occurrence is
            ' written; independent concatenation in the RHS is still reviewed.
            If Family = "binary" AndAlso Code = "concatenate" Then
                Dim As SemanticExpressionOperation Operation
                If SemanticExpressionGetOperation(Fact, Operation) = 0 Then
                    FailureText = "required operator original operands are unavailable": Exit Do
                End If
                Dim As Integer Manufactured = PrecedenceCompoundOperation(Fact, Operation, WorkLeft, FailureText)
                If Len(FailureText) Then Exit Do
                If Manufactured Then RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
            End If
            Dim As SemanticExpressionOrigin Origin
            If SemanticExpressionGetOrigin(Fact, Origin, WorkLeft, -1) = 0 Then
                FailureText = "required operator physical origin is unavailable": Exit Do
            End If
            If Origin.Generated = 0 Then
                Dim As String Expected = OperatorSpacingWritten(Code)
                If Len(Expected) = 0 Then FailureText = "required operator spelling is unavailable": Exit Do
                If OperatorSpacingToken(Origin, Expected, Bytes(), Files(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                If OperatorGapsAdd(Origin, Tokens(), Count, Starts(), Ends(), WorkLeft, FailureText) = 0 Then Exit Do
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("LOC")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        If SemanticValueSpendWork(WorkLeft, "required operator location budget exceeded", FailureText) = 0 Then Exit Do
        If Schema27Value(RowIndex, 1) = "statement" AndAlso Left(Schema27Value(RowIndex, 3), 20) = "assignment-operator:" Then
            If OperatorGapsAssignment(RowIndex, Bytes(), Files(), FileCount, Tokens(), Count, Starts(), Ends(), WorkLeft, FailureText) = 0 Then Exit Do
        ElseIf Schema27Value(RowIndex, 1) = "expression" AndAlso Schema27Value(RowIndex, 3) = "range" Then
            If OperatorGapsValueBoundary(RowIndex, Bytes(), Files(), FileCount, Tokens(), Count, Starts(), Ends(), WorkLeft, FailureText) = 0 Then Exit Do
        ElseIf Schema27Value(RowIndex, 1) = "binding" AndAlso Schema27Value(RowIndex, 3) = "range" Then
            Dim As String Identity = Schema27Value(RowIndex, 2)
            Dim As LongInt BindingRow = Schema27Find("B", Identity)
            Dim As LongInt SymbolRow = Schema27Find("S", Schema27Value(BindingRow, 1))
            Dim As LongInt SymbolClass = Schema27Number(SymbolRow, 3)
            If Schema27Value(BindingRow, 2) = "declaration" AndAlso _
               (SymbolClass = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse SymbolClass = FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD OrElse SymbolClass = FBLINT_SEMANTIC_SYMBOL_CLASS_CONST) Then
                Dim As String StatementId = Schema27Value(Schema27Find("OWN", "binding", Identity), 3)
                Dim As LongInt EndLocation = Schema27Find("LOC", "statement", StatementId, "range")
                If RequiredDeclarationOperator(RowIndex, EndLocation, Bytes(), Files(), FileCount, Tokens(), Count, Starts(), Ends(), KnownNoEscape, WorkLeft, FailureText) = 0 Then Exit Do
            End If
        ElseIf Schema27Value(RowIndex, 1) = "declaration" AndAlso Schema27Value(RowIndex, 3) = "formal" Then
            Dim As LongInt NameLocation = Schema27Find("LOC", "declaration", Schema27Value(RowIndex, 2), "range")
            If RequiredDeclarationOperator(NameLocation, RowIndex, Bytes(), Files(), FileCount, Tokens(), Count, Starts(), Ends(), KnownNoEscape, WorkLeft, FailureText) = 0 Then Exit Do
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As Integer = 1 To Count
        If Len(FailureText) Then Exit For
        If RequiredOperatorReview(Tokens(Slot).Origin, Bytes(), Files(), FileCount, Tokens(), Ends(), Pending(), PendingCount, WorkLeft, FailureText) = 0 Then Exit For
    Next Slot
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String MessageText = "Missing whitespace around a native operator that requires separation. Preserve syntax and evaluation; no automatic rewrite."
    BeginFindingPublicationPlan WorkLeft
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: required operator publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, MessageText, "format", SEVERITY_INFO
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_required_operators.bi
