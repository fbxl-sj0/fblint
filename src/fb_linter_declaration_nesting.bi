' Project: fb-linter structural design policies
' File: fb_linter_declaration_nesting.bi
' Purpose: Review combined namespace, procedure and control-block nesting.
' Responsibilities: Native parser closure, lexical parent depth and source sites.
' This file intentionally does NOT infer indentation, CFG or cognitive complexity.
#Ifndef FB_LINTER_DECLARATION_NESTING_BI
#Define FB_LINTER_DECLARATION_NESTING_BI

Const DECLARATION_NESTING_WORK_LIMIT As LongInt = 64000000
Const DECLARATION_NESTING_SCRATCH_LIMIT As LongInt = 128 * 1024 * 1024

Type DeclarationNestingModuleCount
    Values(0 To 3) As LongInt
End Type

' The parser's independent begin/end totals close whole-family omission.
' BLK/BEND balance alone would accept deletion of an empty nested declaration.
Private Function DeclarationNestingClosure(ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt ModuleCount = Schema27Count("M")
    Dim As DeclarationNestingModuleCount Counts()
    ReDim Counts(0 To ModuleCount)
    Dim As String Tags(0 To 3) = {"ST", "STE", "BLK", "BEND"}
    For Slot As Integer = 0 To UBound(Tags)
        Dim As LongInt RowIndex = Schema27First(Tags(Slot))
        Do While RowIndex > 0
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
            If ModuleOrdinal < 1 OrElse ModuleOrdinal > ModuleCount Then
                FailureText = "combined nesting has an invalid module owner": Return 0
            End If
            Counts(ModuleOrdinal).Values(Slot) += 1
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
    Next Slot
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        If ExpressionReceiptCapability(ModuleOrdinal, "native-source-validity") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "macro-reference-origins") = 0 Then
            FailureText = "combined nesting requires parser validity and macro origins": Return 0
        End If
        Dim As String Payload = Schema27Value(Schema27Find("K", "module", LTrim(Str(ModuleOrdinal)), "native-source-validity-counts"), 4)
        Dim As LongInt NativeCounts(1 To 7)
        If FblintTsvField(Payload, 0) <> "native-parser" OrElse Len(FblintTsvField(Payload, 8)) Then
            FailureText = "combined nesting parser totals are incomplete": Return 0
        End If
        For Slot As Integer = 1 To 7
            If FblintParseSemanticInteger(FblintTsvField(Payload, Slot), NativeCounts(Slot)) = 0 OrElse NativeCounts(Slot) < 0 Then
                FailureText = "combined nesting parser totals are invalid": Return 0
            End If
        Next Slot
        If NativeCounts(1) <> Counts(ModuleOrdinal).Values(0) OrElse NativeCounts(2) <> Counts(ModuleOrdinal).Values(1) OrElse _
           NativeCounts(4) <> Counts(ModuleOrdinal).Values(2) OrElse NativeCounts(5) <> Counts(ModuleOrdinal).Values(3) OrElse _
           NativeCounts(3) <> 0 OrElse NativeCounts(6) <> 0 OrElse NativeCounts(7) <> 0 Then
            FailureText = "combined nesting parser boundaries are incomplete": Return 0
        End If
    Next ModuleOrdinal
    Return -1
End Function

Sub RunDeclarationNestingChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse Options.MaxRoutineNesting <= 0 OrElse _
       RuleIsEnabled("FBL-DESIGN-026", "design") = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse Schema27CurrentProducerAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: combined nesting requires current compiler blocks for " + RootPath: Exit Sub
    End If
    Dim As LongInt BlockCount = Schema27Count("BLK"), ModuleCount = Schema27Count("M")
    If BlockCount > CONSTRUCT_METRIC_BLOCK_LIMIT OrElse Schema27RowCount * 5 + _
       BlockCount * SizeOf(FormalSpanFinding) + (ModuleCount + 1) * SizeOf(DeclarationNestingModuleCount) > DECLARATION_NESTING_SCRATCH_LIMIT Then
        RecordAnalysisFailure "fb-linter: combined nesting scratch limit exceeded for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = DECLARATION_NESTING_WORK_LIMIT, ByteCount
    Dim As String FailureText
    If DeclarationNestingClosure(WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then FailureText = "combined nesting closure budget exceeded"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As Long Depths()
    Dim As UByte Pruned()
    Dim As FormalSpanFinding Pending()
    ReDim Depths(0 To Schema27RowCount), Pruned(0 To Schema27RowCount), Pending(0 To BlockCount)
    Dim As String Bytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If DeniedVerifySources(Bytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As LongInt RowIndex = Schema27First("BLK"), PendingCount
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As String IdentityText = Schema27Value(RowIndex, 1)
        Dim As LongInt ParentRow = Schema27Find("BLK", Schema27Value(RowIndex, 2))
        Dim As String StatementText = Schema27Value(RowIndex, 3)
        Dim As LongInt OpeningRow = Schema27Find("ST", StatementText)
        If OpeningRow = 0 OrElse (ParentRow > 0 AndAlso ParentRow >= RowIndex) Then
            FailureText = "combined nesting lexical parent is incomplete": Exit Do
        End If
        If ParentRow > 0 Then
            Depths(RowIndex) = Depths(ParentRow)
            Pruned(RowIndex) = Pruned(ParentRow)
        End If
        ' A macro's structure belongs to its definition. Like the original
        ' Clippy policy, skip its subtree instead of blaming the invocation.
        ' Logical #Line remapping still has checked physical LOC records.
        If Schema27Find("MR", "construct", IdentityText, "start") > 0 OrElse _
           Schema27Find("MR", "statement", StatementText, "start") > 0 Then Pruned(RowIndex) = 1
        Dim As String KindText = Schema27Value(RowIndex, 5)
        Dim As Integer Counted = Schema20Choice(KindText, "|namespace|procedure|if|for|do|while|select|with|scope|")
        ' NAMESPACE A.B opens several native scopes for one written header.
        ' Their shared ST identity, not spelling or indentation, makes this
        ' one source level. Separate nested namespace headers still add levels.
        If KindText = "namespace" AndAlso ParentRow > 0 AndAlso _
           Schema27Value(ParentRow, 5) = "namespace" AndAlso Schema27Value(ParentRow, 3) = StatementText Then Counted = 0
        If Counted Then Depths(RowIndex) += 1
        If Counted AndAlso Pruned(RowIndex) = 0 AndAlso Depths(RowIndex) > Options.MaxRoutineNesting Then
            Dim As LongInt LocationRow = Schema27Find("LOC", "statement", StatementText, "opening-token")
            Dim As String AnchorText
            If LocationRow = 0 OrElse Schema27Value(LocationRow, 11) <> "mapped" Then
                FailureText = "combined nesting opening location is unavailable": Exit Do
            End If
            If UnusedRoundingLocation(LocationRow, Pending(PendingCount), AnchorText, _
                Bytes(), Files(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
            PendingCount += 1
            ' Only the first excessive block in a subtree is useful advice.
            ' Siblings inherit their own parent's state and remain independent.
            Pruned(RowIndex) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "combined nesting work limit exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String MessageText = "Combined namespace, procedure-body and control-block nesting exceeds configured limit " + _
        LTrim(Str(Options.MaxRoutineNesting)) + "; review this first excessive block. No automatic rewrite."
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, "FBL-DESIGN-026", MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: combined nesting publication limit exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, "FBL-DESIGN-026", MessageText, "design"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_declaration_nesting.bi
