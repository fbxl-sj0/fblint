' Project: fb-linter numeric intrinsic checks
' File: fb_linter_integer_rounding.bi
' Purpose: Report compiler-confirmed unnecessary integer Int/Fix wrappers.
' Responsibilities: Native policy, fresh sources and atomic suppression-aware findings.
' This file intentionally does NOT guess types from names or offer source rewrites.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_INTEGER_ROUNDING_BI
#Define FB_LINTER_INTEGER_ROUNDING_BI
#Include Once "fb_linter_integer_rounding_facts.bi"

' Reuse the rounding source decoder's bounded, exact-token verification.
' All scratch belongs to this synchronous root pass and accepted model epoch.
Sub RunIntegerRoundingChecks(ByRef RootPath As String)
    If SemanticIntegerRoundingEnabled() = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ConstantExpressionFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: integer rounding requires complete compiler ownership for " + RootPath
        Exit Sub
    End If
    Dim As LongInt WorkLeft = UNUSED_ROUNDING_WORK_LIMIT, ByteCount, RowIndex
    Dim As ULongInt ReferenceEpoch
    Dim As UByte References()
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT), FailureText
    Dim As Integer FileCount, PendingCount
    Dim As FormalSpanFinding Pending()
    ReDim Pending(0 To 31)
    If SemanticValueReferenceUses(References(), ReferenceEpoch, WorkLeft, FailureText) = 0 OrElse _
       DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    RowIndex = Schema27First("EX")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "integer rounding expression budget exceeded": Exit Do
        Dim As SemanticExpressionFact ParentFact
        Dim As Integer Eligible
        If IntegerRoundingEligible(RowIndex, References(), ReferenceEpoch, Eligible, ParentFact, WorkLeft, FailureText) = 0 Then Exit Do
        If Eligible Then
            Dim As SemanticExpressionOrigin Origin
            If SemanticExpressionGetOrigin(ParentFact, Origin, WorkLeft, -1) = 0 Then
                FailureText = "integer rounding reporting origin is unavailable": Exit Do
            End If
            If Schema27Number(Origin.LocationRow, 10) - Schema27Number(Origin.LocationRow, 9) > UNUSED_ROUNDING_TOKEN_BYTE_LIMIT Then
                FailureText = "integer rounding reporting token exceeds its limit": Exit Do
            End If
            Dim As FormalSpanFinding Site
            Dim As String AnchorText
            If UnusedRoundingLocation(Origin.LocationRow, Site, AnchorText, SourceBytes(), VerifiedFiles(), _
                FileCount, WorkLeft, FailureText) = 0 Then Exit Do
            If Origin.Generated = 0 AndAlso UCase(AnchorText) <> IIf(Schema27Value(RowIndex, 3) = "floor", "INT", "FIX") Then
                FailureText = "integer rounding native operator does not match its physical token": Exit Do
            End If
            If PendingCount >= UNUSED_ROUNDING_SITE_LIMIT Then FailureText = "integer rounding site limit exceeded": Exit Do
            If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2)
            Pending(PendingCount) = Site: PendingCount += 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount > 0 AndAlso PendingCount > WorkLeft \ (CLngInt(FindingCount) + PendingCount) Then
        RecordAnalysisFailure "fb-linter: integer rounding publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Slot As Integer = 0 To PendingCount - 1
        ' A macro can contain both intrinsics. A common message lets the normal
        ' physical-site deduplicator report its invocation anchor once.
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            "FBL-NUM-042", "Built-in Int/Fix rounding does not change this operand's native integer value or exact type. " + _
            "Preserve operand evaluation and any required ByRef temporary when simplifying; no automatic rewrite is applied.", "num"
    Next Slot
End Sub

#EndIf
' end of fb_linter_integer_rounding.bi
