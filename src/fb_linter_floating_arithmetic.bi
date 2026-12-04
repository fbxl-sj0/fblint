' Project: fb-linter native floating arithmetic
' File: fb_linter_floating_arithmetic.bi
' Purpose: Publish an explicit floating-arithmetic restriction at native source sites.
' Responsibilities: Independent expressions, decoded origins and atomic findings.
' This file intentionally does NOT enable the restriction by default or rewrite code.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_FLOATING_ARITHMETIC_BI
#Define FB_LINTER_FLOATING_ARITHMETIC_BI
#Include Once "fb_linter_floating_arithmetic_facts.bi"

Function FloatingArithmeticPhysicalOperator(ByRef OperatorText As String) As String
    Select Case OperatorText
    Case "add": Return "+"
    Case "subtract", "negate": Return "-"
    Case "multiply": Return "*"
    Case "divide": Return "/"
    Case "power": Return "^"
    End Select
    Return ""
End Function

Sub RunFloatingArithmeticChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SemanticFloatingArithmeticEnabled() = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ConstantExpressionFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: floating arithmetic requires complete compiler ownership for " + RootPath
        Exit Sub
    End If
    Dim As LongInt WorkLeft = UNUSED_ROUNDING_WORK_LIMIT, ModuleRow = Schema27First("M"), ByteCount
    Dim As String FailureText
    Do While ModuleRow > 0
        If SemanticValueSpendWork(WorkLeft, "floating arithmetic capability budget exceeded", FailureText) = 0 Then Exit Do
        Dim As LongInt ModuleOrdinal = Schema27Rows(ModuleRow).ModuleOrdinal
        If ExpressionReceiptCapability(ModuleOrdinal, "typed-source-expressions") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "parsed-expression-origins") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "selected-numeric-operands") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "lowered-ast") = 0 Then
            FailureText = "floating arithmetic requires original and selected native numeric ownership": Exit Do
        End If
        ModuleRow = Schema27Rows(ModuleRow).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As SemanticExpressionPolicyIndex Index
    If SemanticExpressionPolicyBuild(Index, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As UByte Candidates(), Covered()
    ReDim Candidates(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("EX")
    Do While RowIndex > 0
        Dim As Integer Candidate
        Dim As SemanticExpressionFact Fact
        If FloatingArithmeticFacts(RowIndex, Index, Candidate, Fact, WorkLeft, FailureText) = 0 Then Exit Do
        If Candidate Then Candidates(Fact.RowIndex) = 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) = 0 Then
        If SemanticExpressionPolicyDescendants(Index, Candidates(), Covered(), WorkLeft, FailureText) = 0 Then _
            FailureText = "floating arithmetic ancestry: " + FailureText
    End If
    If Len(FailureText) Then
        SemanticExpressionPolicyReset Index
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount, PendingCount
    Dim As FormalSpanFinding Pending()
    Dim As Integer PendingGenerated()
    ReDim Pending(0 To 31): ReDim PendingGenerated(0 To 31)
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        SemanticExpressionPolicyReset Index
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    RowIndex = Schema27First("EX")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "floating arithmetic site budget exceeded", FailureText) = 0 Then Exit Do
        Dim As SemanticExpressionFact Fact
        Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 1))
        If Candidates(ExpressionRow) AndAlso Covered(ExpressionRow) = 0 Then
            If SemanticExpressionRead(Schema27Number(RowIndex, 1), Fact) = 0 Then FailureText = "floating arithmetic reporting handle is unavailable": Exit Do
            Dim As SemanticExpressionOrigin Origin
            If SemanticExpressionGetOrigin(Fact, Origin, WorkLeft, -1) = 0 Then FailureText = "floating arithmetic reporting origin is unavailable": Exit Do
            If Schema27Number(Origin.LocationRow, 10) - Schema27Number(Origin.LocationRow, 9) > UNUSED_ROUNDING_TOKEN_BYTE_LIMIT Then
                FailureText = "floating arithmetic reporting token exceeds its limit": Exit Do
            End If
            Dim As FormalSpanFinding Site
            Dim As String AnchorText, ExpectedToken = FloatingArithmeticPhysicalOperator(Schema27Value(RowIndex, 3))
            If UnusedRoundingLocation(Origin.LocationRow, Site, AnchorText, SourceBytes(), VerifiedFiles(), _
                FileCount, WorkLeft, FailureText) = 0 Then Exit Do
            ' Compound assignment has a two-byte operator. Both receipts still
            ' name the source operation before conversion back to its receiver.
            If Origin.Generated = 0 AndAlso AnchorText <> ExpectedToken AndAlso _
               (Schema27Value(RowIndex, 2) <> "binary" OrElse AnchorText <> ExpectedToken + "=") Then
                FailureText = "floating arithmetic does not match its physical operator": Exit Do
            End If
            If PendingCount >= UNUSED_ROUNDING_SITE_LIMIT Then FailureText = "floating arithmetic site limit exceeded": Exit Do
            If PendingCount > UBound(Pending) Then
                ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
                ReDim Preserve PendingGenerated(0 To UBound(Pending))
            End If
            Pending(PendingCount) = Site: PendingGenerated(PendingCount) = Origin.Generated
            PendingCount += 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    SemanticExpressionPolicyReset Index
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As LongInt PublicationCount = PendingCount
    If PublicationCount > 0 AndAlso PublicationCount > WorkLeft \ (CLngInt(FindingCount) + PublicationCount) Then
        RecordAnalysisFailure "fb-linter: floating arithmetic publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Slot As Integer = 0 To PendingCount - 1
        Dim As String MessageText = "Selected code uses built-in floating-point arithmetic. Review whether this operation is permitted by the project's numeric policy; it is not necessarily an error. No automatic rewrite is applied."
        If PendingGenerated(Slot) Then MessageText = "Macro expansion at this invocation: " + MessageText
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            "FBL-NUM-022", MessageText, "num"
    Next Slot
End Sub

#EndIf
' end of fb_linter_floating_arithmetic.bi
