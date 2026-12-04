' Project: fb-linter
' File: fb_linter_semantic_status.bi
' Purpose: Make lost compiler analysis visible to people and automation.
' Responsibilities: Retain per-root outcomes and enforce an opt-in CI gate.
' This file intentionally does NOT launch compilers or diagnose source defects.
'
' Ownership: This process owns one result per collected input. The scan loop
' selects the current result before analysis; cached per-rule queries must not
' overwrite another root's outcome. No compiler stdout is copied into reports.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.

#Ifndef FB_LINTER_SEMANTIC_STATUS_BI
#Define FB_LINTER_SEMANTIC_STATUS_BI

#Include Once "fb_linter_semantic_producer.bi"

Type FblintSemanticStatus
    Path As String
    StateText As String
    ReasonText As String
    SchemaText As String
    ProducerText As String
    Required As Integer
End Type

Dim Shared SemanticStatuses() As FblintSemanticStatus
Dim Shared As Integer SemanticStatusIndex = -1
Dim Shared As Integer SemanticAcceptedCount
Dim Shared As Integer SemanticUnavailableCount
Dim Shared As Integer SemanticSkippedCount

' -------------------------------------------------------------------------
' Per-root state and the operational quality gate
' -------------------------------------------------------------------------

Function FblintSemanticStatusRequested() As Integer
    Return (Options.ShowSemantic <> 0 OrElse Options.RequireSemantic <> 0)
End Function

Sub FblintInitializeSemanticStatuses()
    If FblintSemanticStatusRequested() = 0 OrElse SourcePathCount = 0 Then Exit Sub
    ReDim SemanticStatuses(0 To SourcePathCount - 1)
End Sub

Sub FblintBeginSemanticStatus(ByVal InputIndex As Integer)
    If FblintSemanticStatusRequested() = 0 Then Exit Sub
    If InputIndex < 0 OrElse InputIndex > UBound(SemanticStatuses) Then Exit Sub
    SemanticStatusIndex = InputIndex
    With SemanticStatuses(InputIndex)
        .Path = SourcePaths(InputIndex)
        .StateText = "not-analyzed"
        .ReasonText = "analysis-not-reached"
        .SchemaText = ""
        .ProducerText = ""
        .Required = (Options.RequireSemantic <> 0 AndAlso _
            (FileExtensionLower(.Path) = ".bas" OrElse Len(Options.SemanticRoot) > 0))
        If FileExtensionLower(.Path) = ".bi" AndAlso Len(Options.SemanticRoot) = 0 Then
            .StateText = "include-only"
            .ReasonText = "header-requires-bas-root"
        End If
    End With
End Sub

Sub FblintSetSemanticStatus(ByRef FilePath As String, _
    ByRef StateText As String, ByRef ReasonText As String)
    If FblintSemanticStatusRequested() = 0 Then Exit Sub
    If SemanticStatusIndex < 0 OrElse _
       SemanticStatusIndex > UBound(SemanticStatuses) Then Exit Sub
    With SemanticStatuses(SemanticStatusIndex)
        If .Path <> FilePath Then Exit Sub
        .StateText = StateText
        .ReasonText = ReasonText
        .SchemaText = FblintSemanticSchemaVersion
        .ProducerText = FblintSemanticCompilerVersion
    End With
End Sub

Function FblintSemanticRetentionFailed() As Integer
    ' A validated transport can still exceed a consumer's bounded storage.
    ' Only enabled consumers contribute failures. Empty fact sets are valid.
    If SemanticContractRulesEnabled() <> 0 AndAlso ContractFactsComplete = 0 Then Return -1
    If (SemanticIncludeRulesEnabled() OrElse SemanticCaseRulesEnabled() OrElse _
        RuleIsEnabled("FBL-SEC-015", "sec")) AndAlso _
       IncludeDependenciesComplete = 0 Then Return -1
    If SemanticConstantRulesEnabled() <> 0 Then
        If FblintSemanticSchemaHasMetadata(FblintSemanticSchemaVersion) <> 0 Then
            If ConstantExpressionFactsComplete = 0 Then Return -1
        ElseIf SemanticAssignmentRulesEnabled() OrElse RuleIsEnabled("FBL-SEC-015", "sec") OrElse _
               SemanticCaseRulesEnabled() OrElse RuleIsEnabled("FBL-BOOL-027", "bool") OrElse _
               (SelectedRuleCount > 0 AndAlso (RuleIsEnabled("FBL-NUM-039", "num") OrElse _
                RuleIsEnabled("FBL-NUM-040", "num"))) OrElse _
               RuleIsEnabled("FBL-NUM-017", "num") Then
            Return -1
        End If
    End If
    If RuleIsEnabled("FBL-SEC-015", "sec") AndAlso BidiSemanticCoverageComplete = 0 Then Return -1
    If SemanticCFormatRulesEnabled() <> 0 Then
        If FblintSemanticSchemaHasMetadata(FblintSemanticSchemaVersion) <> 0 Then
            If CFormatFactsComplete = 0 Then Return -1
        ElseIf RuleIsEnabled("FBL-FMT-006", "format") OrElse _
               RuleIsEnabled("FBL-FMT-007", "format") Then
            Return -1
        End If
    End If
    If SemanticLetRulesEnabled() <> 0 AndAlso _
       (FblintSemanticSchemaSupportsV12Facts(FblintSemanticSchemaVersion) = 0 OrElse _
        FblintSemanticProducerSupported(FblintSemanticCompilerVersion) = 0 OrElse _
        FblintSemanticBindingFactsComplete = 0 OrElse _
        FblintSemanticBindingReferenceFactsComplete = 0) Then Return -1
    If FblintSemanticCompilerSymbolFactCaptureEnabled <> 0 AndAlso _
       FblintSemanticCompilerSymbolFactsInvalid <> 0 Then Return -1
    If FblintSemanticExternalProcedureCaptureEnabled <> 0 AndAlso _
       FblintSemanticExternalProcedureFactsInvalid <> 0 Then Return -1
    If (FblintSemanticByRefAstCaptureEnabled <> 0 OrElse _
        FblintSemanticLetAstCaptureEnabled <> 0) AndAlso _
       FblintSemanticByRefAstFactsInvalid <> 0 Then Return -1
    If FblintSemanticDiscardedFunctionResultCaptureEnabled <> 0 AndAlso _
       FblintSemanticDiscardedFunctionResultFactsInvalid <> 0 Then Return -1
    If FblintSemanticBindingReferenceCaptureEnabled <> 0 AndAlso _
       (FblintSemanticBindingReferenceOverflow <> 0 OrElse _
        FblintSemanticBindingReferenceInvalid <> 0 OrElse _
        FblintSemanticProcedureSpanOverflow <> 0 OrElse _
        FblintSemanticProcedureSpanInvalid <> 0) Then Return -1
    Return (FblintSemanticBindingDeclarationOverflow <> 0 OrElse _
        FblintSemanticBindingFactsInvalid <> 0 OrElse _
        FblintSemanticExpressionSpanOverflow <> 0 OrElse _
        FblintSemanticExpressionSpanInvalid <> 0 OrElse _
        FblintSemanticStringLiteralSpanOverflow <> 0 OrElse _
        FblintSemanticIntegerDivisionNodeIndexInvalid <> 0)
End Function

Sub FblintFinishSemanticStatus(ByVal InputIndex As Integer)
    If FblintSemanticStatusRequested() = 0 Then Exit Sub
    If InputIndex < 0 OrElse InputIndex > UBound(SemanticStatuses) Then Exit Sub
    With SemanticStatuses(InputIndex)
        If .StateText = "accepted" AndAlso FblintSemanticRetentionFailed() <> 0 Then
            TraceLog "semantic retention flags: contracts=" + Str(ContractFactsComplete) + _
                ", includes=" + Str(IncludeDependenciesComplete) + _
                ", constants=" + Str(ConstantExpressionFactsComplete) + _
                ", bidi=" + Str(BidiSemanticCoverageComplete) + _
                ", formats=" + Str(CFormatFactsComplete) + _
                ", bindings=" + Str(FblintSemanticBindingFactsComplete) + _
                ", binding-references=" + Str(FblintSemanticBindingReferenceFactsComplete) + _
                ", external-procedures-invalid=" + Str(FblintSemanticExternalProcedureFactsInvalid) + _
                ", byref-invalid=" + Str(FblintSemanticByRefAstFactsInvalid) + _
                ", discarded-results-invalid=" + Str(FblintSemanticDiscardedFunctionResultFactsInvalid) + _
                ", declaration-overflow=" + Str(FblintSemanticBindingDeclarationOverflow)
            .StateText = "incomplete"
            .ReasonText = "selected-fact-retention-failed"
        End If
        If FileExtensionLower(.Path) <> ".bas" AndAlso Len(Options.SemanticRoot) = 0 Then
            SemanticSkippedCount += 1
        ElseIf .StateText = "accepted" Then
            SemanticAcceptedCount += 1
        Else
            SemanticUnavailableCount += 1
            If .Required <> 0 Then OperationalErrorCount += 1
        End If
    End With
    SemanticStatusIndex = -1
End Sub

' -------------------------------------------------------------------------
' Explicit reporting, independent of source-rule suppression and quiet mode
' -------------------------------------------------------------------------

Function FblintSemanticStatusLine(ByRef Result As FblintSemanticStatus) As String
    Dim As String Quote = Chr(34)
    Dim As String MessageText
    Dim As String AnnotationType = "notice"
    Dim As String AcceptedText = IIf(Result.StateText = "accepted", "true", "false")
    Dim As String RequiredText = IIf(Result.Required <> 0, "true", "false")
    If Options.OutputFormat = OUTPUT_FORMAT_JSONL Then
        Return "{" + Quote + "type" + Quote + ":" + Quote + "semantic" + Quote + _
            "," + Quote + "path" + Quote + ":" + Quote + JsonEscapePath(Result.Path) + Quote + _
            "," + Quote + "status" + Quote + ":" + Quote + Result.StateText + Quote + _
            "," + Quote + "reason" + Quote + ":" + Quote + JsonEscape(Result.ReasonText) + Quote + _
            "," + Quote + "schema" + Quote + ":" + Quote + JsonEscape(Result.SchemaText) + Quote + _
            "," + Quote + "producer" + Quote + ":" + Quote + JsonEscape(Result.ProducerText) + Quote + _
            "," + Quote + "accepted" + Quote + ":" + AcceptedText + _
            "," + Quote + "required" + Quote + ":" + RequiredText + "}"
    End If
    MessageText = "semantic status=" + Result.StateText + " reason=" + Result.ReasonText + _
        " schema=" + Result.SchemaText + " producer=" + Result.ProducerText + _
        " accepted=" + AcceptedText + " required=" + RequiredText
    If Options.OutputFormat = OUTPUT_FORMAT_GITHUB Then
        If Result.Required <> 0 AndAlso Result.StateText <> "accepted" Then AnnotationType = "error"
        Return "::" + AnnotationType + " file=" + GithubEscapeProperty(FblintPathUtf8View(Result.Path)) + _
            ",title=Compiler analysis::" + GithubEscapeMessage(MessageText)
    End If
    ' Escape source paths and producer fields so physical newlines cannot forge
    ' additional status records in the text format. JSONL/GitHub have their own
    ' established escaping above.
    Return "FB-LINTER SEMANTIC path=" + Quote + JsonEscapePath(Result.Path) + Quote + _
        " " + JsonEscape(MessageText)
End Function

Sub FblintPrintSemanticStatuses()
    If FblintSemanticStatusRequested() = 0 Then Exit Sub
    For InputIndex As Integer = 0 To UBound(SemanticStatuses)
        With SemanticStatuses(InputIndex)
            ' Finish already counts this required root once. JSON and GitHub
            ' carry their structured failure state; text also needs a clear
            ' operational-error line rather than a zero-finding summary alone.
            If Options.OutputFormat = OUTPUT_FORMAT_TEXT AndAlso _
               .Required <> 0 AndAlso .StateText <> "accepted" Then
                EmitPrimaryLine "FB-LINTER ERROR required compiler analysis was not accepted: " + _
                    JsonEscape(.Path) + " (" + JsonEscape(.ReasonText) + ")"
            End If
        End With
        EmitPrimaryLine FblintSemanticStatusLine(SemanticStatuses(InputIndex))
    Next InputIndex
End Sub

Sub FblintAppendSemanticSummary(ByRef LineText As String)
    If FblintSemanticStatusRequested() = 0 Then Exit Sub
    Dim As String Quote = Chr(34)
    If Options.OutputFormat = OUTPUT_FORMAT_JSONL Then
        ' The caller owns a complete summary object. Append fields before its
        ' closing brace; the default output is unchanged when status is off.
        LineText = Left(LineText, Len(LineText) - 1) + _
            "," + Quote + "semantic_accepted" + Quote + ":" + IntegerText(SemanticAcceptedCount) + _
            "," + Quote + "semantic_unavailable" + Quote + ":" + IntegerText(SemanticUnavailableCount) + _
            "," + Quote + "semantic_skipped" + Quote + ":" + IntegerText(SemanticSkippedCount) + _
            "," + Quote + "operational_errors" + Quote + ":" + IntegerText(OperationalErrorCount) + "}"
    Else
        LineText += " semantic_accepted=" + IntegerText(SemanticAcceptedCount) + _
            " semantic_unavailable=" + IntegerText(SemanticUnavailableCount) + _
            " semantic_skipped=" + IntegerText(SemanticSkippedCount) + _
            " operational_errors=" + IntegerText(OperationalErrorCount)
    End If
End Sub

#Endif

' end of fb_linter_semantic_status.bi
