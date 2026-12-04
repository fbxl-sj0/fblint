' Project: fb-linter temporary aggregate assignment
' File: fb_linter_temporary_assignment.bi
' Purpose: Review direct field/array-element stores into fresh aggregate values.
' Responsibilities: Complete original inputs, verified physical sites, publication.
' This file intentionally does NOT delete initializers, calls or cleanup effects.
#Ifndef FB_LINTER_TEMPORARY_ASSIGNMENT_BI
#Define FB_LINTER_TEMPORARY_ASSIGNMENT_BI

#Include Once "fb_linter_temporary_assignment_inputs.bi"

Sub RunTemporaryAssignmentChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-ASSIGN-014"
    If SelectedRuleCount = 0 OrElse RuleIsEnabled(RuleId, "assignment") = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: temporary assignments require complete current compiler facts for " + RootPath: Exit Sub
    End If
    Dim As String Capabilities(0 To 5) = {"source-assignment-inputs", "assignment-storage-trees", "bound-expression-symbols", _
        "typed-source-expressions", "macro-reference-origins", "lowered-ast"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Slot As Integer = 0 To 5
            If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), Capabilities(Slot)), 3) <> "available" Then
                RecordAnalysisFailure "fb-linter: temporary assignment observation " + Capabilities(Slot) + " is unavailable for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    Dim As LongInt MemoryBytes = Schema27RowCount * 48 + _
        2 * CLngInt(TEMP_ASSIGNMENT_FINDING_LIMIT) * SizeOf(FormalSpanFinding)
    If MemoryBytes > TEMP_ASSIGNMENT_MEMORY_LIMIT Then
        RecordAnalysisFailure "fb-linter: temporary assignment scratch budget exceeded for " + RootPath: Exit Sub
    End If
    Dim As AssignmentStorage Stores()
    Dim As Long NodeRows()
    Dim As LongInt StoreCount, NodeCount, WorkLeft = TEMP_ASSIGNMENT_WORK_LIMIT
    Dim As String FailureText
    If IndexAssignmentStorage(Stores(), StoreCount, NodeRows(), NodeCount) = 0 Then
        RecordAnalysisFailure "fb-linter: temporary assignment storage coverage is incomplete for " + RootPath: Exit Sub
    End If
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As FormalSpanFinding Pending()
    ReDim Pending(0 To 31)
    Dim As LongInt PendingCount
    For Slot As LongInt = 1 To StoreCount
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        Dim As String Assignment = Schema27Value(Stores(Slot).Input.PropertyRow, 4)
        If FblintTsvField(Assignment, 2) <> "copy" OrElse FblintTsvField(Assignment, 4) <> "builtin" Then Continue For
        Dim As String RootPayload = TempAssignmentPayload(Stores(Slot), Stores(Slot).LeftRoot, NodeRows(), WorkLeft, FailureText)
        If ValLng(FblintTsvField(RootPayload, 0)) <> 19 Then Continue For
        Dim As LongInt TypeId = TempAssignmentReceiver(Stores(Slot), Stores(Slot).LeftRoot, NodeRows(), 0, WorkLeft, FailureText)
        If TypeId = 0 Then Continue For
        If PendingCount >= TEMP_ASSIGNMENT_FINDING_LIMIT Then FailureText = "temporary assignment finding limit exceeded": Exit For
        If PendingCount > UBound(Pending) Then
            Dim As LongInt LastSlot = (UBound(Pending) + 1) * 2 - 1
            If LastSlot >= TEMP_ASSIGNMENT_FINDING_LIMIT Then LastSlot = TEMP_ASSIGNMENT_FINDING_LIMIT - 1
            ReDim Preserve Pending(0 To LastSlot)
        End If
        If SelfAssignmentSite(Stores(Slot), Pending(PendingCount), WorkLeft, FailureText) = 0 Then Exit For
        PendingCount += 1
    Next Slot
    If WorkLeft < 0 Then FailureText = "temporary assignment traversal budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String MessageText = "This assignment updates a freshly constructed aggregate temporary. Review the intended destination or initialization; preserve constructor, right-hand-side, assignment and cleanup effects. No automatic rewrite."
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: temporary assignment publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, MessageText, "assignment", SEVERITY_INFO
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_temporary_assignment.bi
