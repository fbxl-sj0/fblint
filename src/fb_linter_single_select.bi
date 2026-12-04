' Project: fb-linter single SELECT policy
' File: fb_linter_single_select.bi
' Purpose: Review SELECT constructs that express one ordinary comparison.
' Responsibilities: Comparison types, arm shape, lifetime barriers and atomic advice.
' This file intentionally does NOT generate an IF rewrite or remove SELECT scopes.
#Ifndef FB_LINTER_SINGLE_SELECT_BI
#Define FB_LINTER_SINGLE_SELECT_BI
#Include Once "fb_linter_single_select_inputs.bi"

' -------------------------------------------------------------------------
' Exact selected comparison and selector storage
' -------------------------------------------------------------------------

Private Function SingleSelectComparison(ByRef Group As SelectInputGroup, _
    ByRef Alternative As SelectInputAlternative, ByRef Selector As SemanticExpressionFact, _
    ByRef CaseValue As SemanticExpressionFact, ByRef FailureText As String) As Integer
    ' Multiple values and ranges are already compact SELECT predicates. AS
    ' CONST explicitly requests a lookup table; preserve that performance choice.
    If Group.IsConstant OrElse Alternative.Kind = 1 Then Return 0
    If SemanticExpressionRead(Schema27Number(Group.SelectorRow, 1), Selector) = 0 OrElse _
       SemanticExpressionRead(Schema27Number(Alternative.FirstRow, 1), CaseValue) = 0 Then
        FailureText = "single SELECT original comparison operands are unavailable": Return 0
    End If
    ' Rust patterns are constant. A FreeBASIC CASE expression can call code
    ' which changes the selector after SELECT captured it. Such a comparison
    ' is not evidence that evaluating the selector in IF would be equivalent.
    If CaseValue.ValueRow = 0 OrElse (CaseValue.ClassId <> 16 AndAlso CaseValue.ClassId <> 17) OrElse _
       CaseValue.PointerDepth > 0 Then Return 0
    Dim As String Payload = Schema27Value(Alternative.FirstComparisonRow, 4)
    Dim As String Route = FblintTsvField(Payload, 3)
    If Route = "unclassified" Then Return 0
    Dim As LongInt StorageDtype = Schema27Number(Group.StorageRow, 4)
    Dim As LongInt StorageSubtype = Schema27Number(Group.StorageRow, 5)
    If Route = "scalar" Then
        If Selector.PointerDepth > 0 Then
            Return ((Selector.Dtype And &H1FF) = (StorageDtype And &H1FF) AndAlso _
                EnumCanonicalSymbolId(Selector.SubtypeId) = EnumCanonicalSymbolId(StorageSubtype) AndAlso _
                SemanticExpressionIsInteger(CaseValue))
        End If
        Dim As ConversionNumericType OriginalType, StoredType
        ' The generic arithmetic reader deliberately excludes Boolean and
        ' nominal enums. The conversion reader preserves both domains.
        If ConversionExpressionType(Selector.RowIndex, OriginalType) = 0 Then Return 0
        If (Selector.Dtype And &H1FF) = (StorageDtype And &H1FF) AndAlso _
           EnumCanonicalSymbolId(Selector.SubtypeId) = EnumCanonicalSymbolId(StorageSubtype) Then
            StoredType = OriginalType
        ElseIf NumericSemanticType(StorageDtype, StorageSubtype, StoredType, Group.ModuleOrdinal) = 0 Then
            Return 0
        End If
        If StoredType.IsBoolean AndAlso OriginalType.IsBoolean = 0 Then Return 0
        If ConversionTypeLoss(OriginalType, StoredType) <> 0 Then Return 0
    Else
        If Schema20Choice(Route, "|narrow|wide|unicode|") = 0 OrElse Selector.PointerDepth > 0 Then Return 0
        Select Case Selector.Dtype And 31
        Case 4, 7, 17, 18, 26
        Case Else: Return 0
        End Select
        ' The native SELECT scope deliberately extends a computed string or
        ' UDT temporary's lifetime. A stable string lvalue or static literal
        ' has no significant temporary result to release before an IF body.
        Select Case Selector.ClassId
        Case 17 To 20
        Case Else: Return 0
        End Select
        If Selector.OperatorRow > 0 Then
            Dim As String Family = Schema27Value(Selector.OperatorRow, 2)
            If Family <> "group" Then Return 0
        End If
    End If
    Return -1
End Function

' Parser details normally arrive in source order, but included or nested
' constructs can differ. Use a bounded iterative merge before publication.
Private Function SingleSelectSort(Pending() As FormalSpanFinding, ByVal CountValue As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    If CountValue < 2 Then Return -1
    Dim As FormalSpanFinding Sorted()
    ReDim Sorted(0 To CountValue - 1)
    Dim As LongInt MergeWidth = 1
    Do While MergeWidth < CountValue
        Dim As LongInt StartSlot = 0
        Do While StartSlot < CountValue
            Dim As LongInt MiddleSlot = StartSlot + MergeWidth, EndSlot = MiddleSlot + MergeWidth
            If MiddleSlot > CountValue Then MiddleSlot = CountValue
            If EndSlot > CountValue Then EndSlot = CountValue
            Dim As LongInt LeftSlot = StartSlot, RightSlot = MiddleSlot
            For OutputSlot As LongInt = StartSlot To EndSlot - 1
                WorkLeft -= 1: If WorkLeft < 0 Then Return 0
                Dim As Integer TakeLeft = (RightSlot >= EndSlot)
                If LeftSlot < MiddleSlot AndAlso RightSlot < EndSlot Then
                    If Pending(LeftSlot).Path <> Pending(RightSlot).Path Then
                        TakeLeft = (Pending(LeftSlot).Path < Pending(RightSlot).Path)
                    ElseIf Pending(LeftSlot).LineNumber <> Pending(RightSlot).LineNumber Then
                        TakeLeft = (Pending(LeftSlot).LineNumber < Pending(RightSlot).LineNumber)
                    Else
                        TakeLeft = (Pending(LeftSlot).ColumnNumber <= Pending(RightSlot).ColumnNumber)
                    End If
                End If
                If TakeLeft Then
                    Sorted(OutputSlot) = Pending(LeftSlot): LeftSlot += 1
                Else
                    Sorted(OutputSlot) = Pending(RightSlot): RightSlot += 1
                End If
            Next OutputSlot
            StartSlot = EndSlot
        Loop
        For Slot As LongInt = 0 To CountValue - 1
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            Pending(Slot) = Sorted(Slot)
        Next Slot
        MergeWidth *= 2
    Loop
    Return -1
End Function

' -------------------------------------------------------------------------
' Complete shape inventory, source revision and publication transaction
' -------------------------------------------------------------------------

Sub RunSingleSelectChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-CASE-014"
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled(RuleId, "case") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: single SELECT requires complete compiler facts for " + RootPath: Exit Sub
    End If
    Dim As String Required(0 To 5) = {"select-case-inputs", "select-case-lowering-inputs", "lowered-ast", _
        "parsed-expression-origins", "parsed-macro-expressions", "macro-reference-origins"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Slot As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Slot)) = 0 Then
                RecordAnalysisFailure "fb-linter: single SELECT requires " + Required(Slot) + " for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    ' Dense source/native indexes and the shared SELECT inventory dominate
    ' scratch. Two finding arrays cover capped pending growth and merge output.
    Dim As LongInt StorageBytes = Schema27RowCount * 128 + _
        (CLngInt(UBound(ContractNodes)) + UBound(ContractSymbols) + 2) * SizeOf(Long) + _
        (2 * CLngInt(SINGLE_SELECT_FINDING_LIMIT) + 1) * SizeOf(FormalSpanFinding)
    If StorageBytes > SINGLE_SELECT_MEMORY_LIMIT Then
        RecordAnalysisFailure "fb-linter: single SELECT scratch budget exceeded for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = SINGLE_SELECT_WORK_LIMIT, GroupCount, ClauseCount, AlternativeCount
    Dim As SelectInputGroup Groups()
    Dim As SelectInputClause Clauses()
    Dim As SelectInputAlternative Alternatives()
    If IndexSelectInputs(Groups(), GroupCount, Clauses(), ClauseCount, Alternatives(), AlternativeCount, WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: single SELECT inventory is incomplete for " + RootPath: Exit Sub
    End If
    Dim As String FailureText
    If GroupCount = 0 Then
        ' Absence of SELECT inputs must also refer to current source bytes.
        If SemanticVerifySourceInputs(WorkLeft, FailureText) = 0 Then _
            RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As SingleSelectIndex Index
    If SingleSelectBuild(Groups(), GroupCount, Clauses(), ClauseCount, Alternatives(), AlternativeCount, _
        Index, WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then FailureText = "single SELECT indexing budget exceeded"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As FormalSpanFinding Pending()
    Dim As LongInt PendingCount
    ReDim Pending(0 To 31)
    For GroupSlot As LongInt = 1 To GroupCount
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        If Index.Hazard(GroupSlot) OrElse Groups(GroupSlot).IsConstant Then Continue For
        Dim As LongInt FirstSlot = Index.FirstClause(GroupSlot), ElseSlot = Index.ElseClause(GroupSlot)
        If FirstSlot = 0 OrElse Clauses(FirstSlot).AlternativeCount <> 1 OrElse _
           Groups(GroupSlot).ClauseCount <> IIf(ElseSlot > 0, 2, 1) Then Continue For
        If Index.BodyCount(FirstSlot) = 0 Then Continue For
        If ElseSlot > 0 Then
            If Index.UnwrittenBody(ElseSlot) OrElse Index.BodyCount(ElseSlot) = 1 Then Continue For
            If Index.BodyCount(ElseSlot) = 0 Then
                If SingleSelectEmptyElseIntent(Clauses(ElseSlot).StatementRow, Index.EndRows(GroupSlot), _
                    SourceBytes(), Files(), FileCount, WorkLeft, FailureText) Then Continue For
            End If
            If SingleSelectStatementLocation(Clauses(ElseSlot).StatementRow, FailureText) = 0 Then Continue For
        End If
        Dim As LongInt AlternativeSlot = Index.AlternativeAtClause(FirstSlot)
        If AlternativeSlot = 0 Then FailureText = "single SELECT predicate is unavailable": Exit For
        Dim As SemanticExpressionFact Selector, CaseValue
        If SingleSelectComparison(Groups(GroupSlot), Alternatives(AlternativeSlot), Selector, CaseValue, FailureText) = 0 Then Continue For
        Dim As SemanticExpressionOrigin SelectorOrigin, CaseOrigin
        If SemanticExpressionGetOrigin(Selector, SelectorOrigin, WorkLeft) = 0 OrElse _
           SemanticExpressionGetOrigin(CaseValue, CaseOrigin, WorkLeft) = 0 Then
            FailureText = "single SELECT comparison origin is unavailable": Exit For
        End If
        If SelectorOrigin.Generated OrElse CaseOrigin.Generated Then Continue For
        If SingleSelectStatementLocation(Clauses(FirstSlot).StatementRow, FailureText) = 0 Then Continue For
        Dim As LongInt HeaderLocation = SingleSelectStatementLocation(Groups(GroupSlot).HeaderRow, FailureText)
        If HeaderLocation = 0 Then Continue For
        If PendingCount >= SINGLE_SELECT_FINDING_LIMIT Then FailureText = "single SELECT finding limit exceeded": Exit For
        If PendingCount > UBound(Pending) Then
            Dim As LongInt LastSlot = (UBound(Pending) + 1) * 2 - 1
            If LastSlot >= SINGLE_SELECT_FINDING_LIMIT Then LastSlot = SINGLE_SELECT_FINDING_LIMIT - 1
            ReDim Preserve Pending(0 To LastSlot)
        End If
        Dim As AssignmentStorage Storage
        Storage.LocationRow = HeaderLocation
        If SelfAssignmentSite(Storage, Pending(PendingCount), WorkLeft, FailureText) = 0 Then Exit For
        PendingCount += 1
    Next GroupSlot
    If Len(FailureText) = 0 AndAlso SingleSelectSort(Pending(), PendingCount, WorkLeft) = 0 Then _
        FailureText = "single SELECT ordering budget exceeded"
    If WorkLeft < 0 Then FailureText = "single SELECT work budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String MessageText = "This SELECT CASE expresses one ordinary comparison. Consider IF, preserving selector evaluation, arm scopes and any comments. No automatic rewrite."
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: single SELECT publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, MessageText, "case"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_single_select.bi
