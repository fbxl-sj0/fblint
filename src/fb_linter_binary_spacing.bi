' Project: fb-linter native binary operator layout
' File: fb_linter_binary_spacing.bi
' Purpose: Check missing separation at original binary arithmetic/bit operators.
' Responsibilities: Native roles, fresh spelling, physical trivia and atomic sites.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal linter entry point RunBinarySpacingChecks; not a standalone library interface.
' This file intentionally does NOT contain:
'   - the top-level program entry point, which remains in fb_linter.bas
'   - expression parsing or changes to expression evaluation.
#Ifndef FB_LINTER_BINARY_SPACING_BI
#Define FB_LINTER_BINARY_SPACING_BI

Const BINARY_SPACING_WORK_LIMIT As LongInt = 32000000

' -------------------------------------------------------------------------
' Compiler-selected operators and their immediate physical separators
' -------------------------------------------------------------------------

Private Function BinarySpacingRule(ByRef Code As String) As String
    Select Case Code
    Case "add", "subtract", "multiply", "divide", "integer-divide", "power"
        Return "FBL-FMT-023"
    Case "shift-left", "shift-right", "and", "or", "xor", "equivalence", "implication"
        Return "FBL-FMT-024"
    Case "modulo"
        Return "FBL-FMT-025"
    End Select
    Return ""
End Function

Private Function BinarySpacingUnit(ByRef Text As String, ByVal Offset As LongInt, _
    ByRef SourceEncoding As KeywordContinuationCursor, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As LongInt
    WorkLeft -= 1
    If WorkLeft < 0 Then FailureText = "binary spacing byte budget exceeded": Return -1
    Dim As Integer UnitBytes = IIf(SourceEncoding.UnitBytes > 0, SourceEncoding.UnitBytes, 1)
    If Offset < 0 OrElse Offset > Len(Text) - UnitBytes Then Return -1
    ' Only ASCII separators are queried. A UTF-8 continuation byte or UTF-16
    ' surrogate cannot equal ASCII whitespace, slash, quote or underscore.
    ' This is not a reverse Unicode decoder and never splits a source string.
    Return SourceUnicodeUnit(Text, CInt(Offset + 1), UnitBytes, SourceEncoding.BigEndian)
End Function

Private Function BinarySpacingTrivia(ByRef Text As String, ByVal Offset As LongInt, _
    ByVal Direction As Integer, ByRef SourceEncoding As KeywordContinuationCursor, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As Integer UnitBytes = IIf(SourceEncoding.UnitBytes > 0, SourceEncoding.UnitBytes, 1)
    Dim As LongInt Unit = BinarySpacingUnit(Text, Offset, SourceEncoding, WorkLeft, FailureText)
    Select Case Unit
    Case 9, 10, 11, 12, 13, 32
        Return -1
    End Select
    If Unit = Asc("/") Then
        ' A native operator can directly follow a closed block comment or
        ' precede an opening one. These comments already separate tokens.
        If BinarySpacingUnit(Text, Offset + Direction * UnitBytes, SourceEncoding, WorkLeft, FailureText) = Asc("'") Then Return -1
    ElseIf Direction = 1 AndAlso Unit = Asc("_") Then
        ' A continued line is trivia even when its underscore touches the
        ' operator. An identifier beginning with underscore is not trivia.
        Do
            Offset += UnitBytes
            Unit = BinarySpacingUnit(Text, Offset, SourceEncoding, WorkLeft, FailureText)
            If Unit <> 9 AndAlso Unit <> 32 Then Exit Do
            If Len(FailureText) Then Return 0
        Loop
        If Unit = 10 OrElse Unit = 13 Then Return -1
    End If
    Return 0
End Function

' -------------------------------------------------------------------------
' Root-local scratch, complete coverage and atomic publication
' -------------------------------------------------------------------------

Sub RunBinarySpacingChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 Then Exit Sub
    If RuleIsEnabled("FBL-FMT-023", "format") = 0 AndAlso _
       RuleIsEnabled("FBL-FMT-024", "format") = 0 AndAlso _
       RuleIsEnabled("FBL-FMT-025", "format") = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: binary spacing requires complete native ownership for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If ExpressionReceiptCapability(ModuleOrdinal, "parsed-expression-origins") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "parsed-macro-expressions") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "source-assignment-inputs") = 0 Then
            RecordAnalysisFailure "fb-linter: binary spacing requires original operator and assignment coverage for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = BINARY_SPACING_WORK_LIMIT, ByteCount
    Dim As String Bytes(0 To FORMAL_SPAN_FILE_LIMIT), FailureText
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount, PendingCount
    Dim As OperatorSpacingFinding Pending()
    ReDim Pending(0 To 31)
    If DeniedVerifySources(Bytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As LongInt RowIndex = Schema27First("EX")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "binary spacing expression budget exceeded": Exit Do
        If Schema27Value(RowIndex, 2) = "binary" Then
            Dim As String Code = Schema27Value(RowIndex, 3), RuleId = BinarySpacingRule(Code)
            If Len(RuleId) AndAlso RuleIsEnabled(RuleId, "format") Then
                Dim As SemanticExpressionFact Fact
                Dim As SemanticExpressionOperation Operation
                If SemanticExpressionRead(Schema27Number(RowIndex, 1), Fact) = 0 OrElse _
                   SemanticExpressionGetOperation(Fact, Operation) = 0 Then
                    FailureText = "binary spacing original operands are unavailable": Exit Do
                End If
                ' The binary node lowering +=, And=, etc. is not a written
                ' binary operator. Its RHS's independent binary EX still runs.
                If PrecedenceCompoundOperation(Fact, Operation, WorkLeft, FailureText) = 0 AndAlso Len(FailureText) = 0 Then
                    Dim As SemanticExpressionOrigin Origin
                    If SemanticExpressionGetOrigin(Fact, Origin, WorkLeft, -1) = 0 Then
                        FailureText = "binary spacing original operator is unavailable": Exit Do
                    End If
                    If Origin.Generated = 0 Then
                        Dim As String Expected = PrecedenceWrittenOperator(Code)
                        If OperatorSpacingToken(Origin, Expected, Bytes(), Files(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                        Dim As Integer Slot = OperatorSpacingFile(Origin.FileRow, Files(), FileCount, WorkLeft, FailureText)
                        If Slot = 0 Then Exit Do
                        Dim As KeywordContinuationCursor SourceEncoding
                        KeywordContinuationEncoding Origin.FileRow, SourceEncoding
                        Dim As Integer UnitBytes = IIf(SourceEncoding.UnitBytes > 0, SourceEncoding.UnitBytes, 1)
                        Dim As Integer BeforeSpace = BinarySpacingTrivia(Bytes(Slot), Origin.StartByte - UnitBytes, -1, SourceEncoding, WorkLeft, FailureText)
                        Dim As Integer AfterSpace = BinarySpacingTrivia(Bytes(Slot), Origin.EndByte, 1, SourceEncoding, WorkLeft, FailureText)
                        ' Ruff permits tightly written exponentiation when
                        ' both sides agree. FreeBASIC writes that operator ^.
                        Dim As Integer Missing = (BeforeSpace = 0 OrElse AfterSpace = 0)
                        If Code = "power" Then Missing = (BeforeSpace <> AfterSpace)
                        If Missing AndAlso Len(FailureText) = 0 Then
                            If OperatorSpacingStage(Origin, RuleId, Pending(), PendingCount, FailureText) = 0 Then Exit Do
                        End If
                    End If
                End If
            End If
        End If
        If Len(FailureText) Then Exit Do
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String MessageText = "Missing whitespace around a native binary operator. Separate both sides; preserve the accepted operator and evaluation. No automatic rewrite."
    BeginFindingPublicationPlan WorkLeft
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: binary spacing publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, MessageText, "format", SEVERITY_INFO
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_binary_spacing.bi
