' Project: fb-linter character-set trimming policy
' File: fb_linter_trim_patterns.bi
' Purpose: Review duplicate characters in compiler-resolved Trim Any patterns.
' Responsibilities: Original intrinsic arguments, native values and atomic physical sites.
' This file intentionally does NOT warn about exact-pattern trimming or rewrite calls.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_TRIM_PATTERNS_BI
#Define FB_LINTER_TRIM_PATTERNS_BI
#Include Once "fb_linter_semantic_string_values.bi"

Sub RunTrimPatternChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SemanticTrimPatternsEnabled() = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ConstantExpressionFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: trim patterns require complete compiler ownership for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = UNUSED_ROUNDING_WORK_LIMIT, ModuleRow = Schema27First("M"), ByteCount
    Dim As String FailureText
    Do While ModuleRow > 0
        If SemanticValueSpendWork(WorkLeft, "trim pattern capability budget exceeded", FailureText) = 0 Then Exit Do
        Dim As LongInt ModuleOrdinal = Schema27Rows(ModuleRow).ModuleOrdinal
        If ExpressionReceiptCapability(ModuleOrdinal, "parsed-string-intrinsics") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "parsed-expression-origins") = 0 Then
            FailureText = "trim patterns require original intrinsic arguments and reporting origins": Exit Do
        End If
        ModuleRow = Schema27Rows(ModuleRow).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount, PendingCount
    Dim As FormalSpanFinding Pending()
    ReDim Pending(0 To 31)
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As LongInt RowIndex = Schema27First("E")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "trim pattern query budget exceeded", FailureText) = 0 Then Exit Do
        Dim As String IdentityText = Schema27Value(RowIndex, 1)
        If Schema27Find("K", "expression", IdentityText, "string-intrinsic-kind") > 0 Then
            Dim As SemanticExpressionFact Fact, Pattern
            Dim As SemanticStringIntrinsic Intrinsic
            If SemanticExpressionRead(Schema27Number(RowIndex, 1), Fact) = 0 OrElse _
               SemanticExpressionGetStringIntrinsic(Fact, Intrinsic) = 0 Then
                FailureText = "trim pattern intrinsic receipt is unavailable": Exit Do
            End If
            If Intrinsic.IsAny Then
                If SemanticStringIntrinsicArgument(Intrinsic, 2, Pattern) = 0 Then FailureText = "trim pattern input is unavailable": Exit Do
                ' Values come from native receipts, not these source bytes.
                ' Still reject a contradictory physical range when one is supplied.
                Dim As LongInt PatternLocation = Schema27Find("LOC", "expression", LTrim(Str(Pattern.Identity)), "range")
                If Schema27Value(PatternLocation, 11) = "mapped" Then
                    Dim As FormalSpanFinding InputSite
                    Dim As String InputText
                    If UnusedRoundingLocation(PatternLocation, InputSite, InputText, SourceBytes(), VerifiedFiles(), _
                        FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                End If
                Dim As Integer WideBytes
                Select Case Fact.Dtype And 31
                Case 7: WideBytes = CInt(ConstantNumericTypeBytes(7))
                Case 26: WideBytes = 4
                Case Else: WideBytes = 0
                End Select
                Dim As ULong Units()
                Dim As Integer UnitCount, Known, HasDuplicate
                If SemanticStringConstantUnits(Pattern, WideBytes, Units(), UnitCount, Known, WorkLeft, FailureText) = 0 Then Exit Do
                If Known Then
                    If SemanticStringUnitsHaveDuplicate(Units(), UnitCount, HasDuplicate, WorkLeft, FailureText) = 0 Then Exit Do
                End If
                If HasDuplicate Then
                    Dim As SemanticExpressionOrigin Origin
                    If SemanticExpressionGetOrigin(Fact, Origin, WorkLeft) = 0 Then FailureText = "trim pattern reporting origin is unavailable": Exit Do
                    If PendingCount >= UNUSED_ROUNDING_SITE_LIMIT Then FailureText = "trim pattern site limit exceeded": Exit Do
                    If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
                    Dim As String AnchorText
                    If UnusedRoundingLocation(Origin.LocationRow, Pending(PendingCount), AnchorText, SourceBytes(), _
                        VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                    If Origin.Generated = 0 AndAlso CodeStartsWithKeyword(UCase(AnchorText), UCase(Intrinsic.Kind)) = 0 AndAlso _
                       CodeStartsWithKeyword(UCase(AnchorText), "__" + UCase(Intrinsic.Kind)) = 0 Then
                        FailureText = "trim pattern call disagrees with its physical source": Exit Do
                    End If
                    If Origin.Generated Then Pending(PendingCount).NameText = "macro"
                    PendingCount += 1
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount > 0 AndAlso PendingCount > WorkLeft \ (CLngInt(FindingCount) + PendingCount) Then
        RecordAnalysisFailure "fb-linter: trim pattern publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Slot As Integer = 0 To PendingCount - 1
        Dim As String MessageText = "Compiler-resolved built-in Trim/LTrim/RTrim uses Any with repeated character units in a constant pattern; verify this is a character set, not an exact prefix or suffix. No automatic rewrite is applied."
        If Len(Pending(Slot).NameText) Then MessageText = "Macro expansion at this invocation: " + MessageText
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            "FBL-STR-016", MessageText, "str"
    Next Slot
End Sub

#EndIf
' end of fb_linter_trim_patterns.bi
