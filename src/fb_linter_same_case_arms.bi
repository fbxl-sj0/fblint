' Project: fb-linter repeated SELECT bodies
' File: fb_linter_same_case_arms.bi
' Purpose: Review compiler-equivalent CASE bodies whose labels can be grouped.
' Responsibilities: Complete arm inventory, overlap barriers and atomic advice.
' This file intentionally does NOT reorder comparisons or rewrite arm scopes.
#Ifndef FB_LINTER_SAME_CASE_ARMS_BI
#Define FB_LINTER_SAME_CASE_ARMS_BI
#Include Once "fb_linter_same_case_inputs.bi"

Type SameCaseBound
    Interval As CaseInterval
    NextBound As Long
End Type

Type SameCaseArm
    BodyKey As String
    FirstBound As Long
    NextHash As Long
    Known As Integer
    NanMatches As Integer
End Type

Private Function SameCaseHash(ByRef KeyText As String, ByRef WorkLeft As LongInt) As Long
    Dim As ULongInt HashValue = 5381
    WorkLeft -= Len(KeyText)
    For Position As Integer = 0 To Len(KeyText) - 1
        HashValue = ((HashValue * 33) Xor KeyText[Position]) And &HFFFFFFFFULL
    Next Position
    Return CLng(HashValue Mod 65521)
End Function

' Native comparison domains preserve integer widths, signed conversions,
' floating unordered values, string termination and actual range relations.
' The existing provider's two work counters are scoped to this synchronous
' query and restored before any finding is published. Its other caches are
' neither needed nor modified by these selected-predicate helpers.
Private Function SameCaseBuildBounds(Groups() As SelectInputGroup, ByVal GroupCount As LongInt, _
    Clauses() As SelectInputClause, ByVal ClauseCount As LongInt, Alternatives() As SelectInputAlternative, _
    ByVal AlternativeCount As LongInt, Arms() As SameCaseArm, Bounds() As SameCaseBound, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As CaseFrame Frames()
    ReDim Frames(0 To GroupCount): ReDim Bounds(0 To 31)
    For Slot As LongInt = 1 To GroupCount
        CasePrepareFrame Groups(Slot), Slot, Frames(Slot)
    Next Slot
    For Slot As LongInt = 1 To ClauseCount
        Arms(Slot).Known = Frames(Clauses(Slot).GroupSlot).Valid
    Next Slot
    Dim As LongInt SavedCount = CaseComparisonCount, BoundCount
    Dim As Integer SavedComplete = CaseCoverageComplete
    CaseComparisonCount = 0: CaseCoverageComplete = -1
    For Slot As LongInt = 1 To AlternativeCount
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        Dim As LongInt ClauseSlot = Alternatives(Slot).ClauseSlot, GroupSlot = Clauses(ClauseSlot).GroupSlot
        If Arms(ClauseSlot).Known = 0 Then Continue For
        Dim As CaseInterval Selected(0 To 15), HighBounds(0 To 3)
        Dim As Integer Count, HighCount, NanMatches, HighNanMatches, Known
        If Groups(GroupSlot).IsConstant Then
            Known = CaseTableBounds(Frames(GroupSlot), Alternatives(Slot).ConstantRow, Selected(), Count)
        Else
            Known = CaseSelectedPredicate(Frames(GroupSlot), Alternatives(Slot).FirstComparisonRow, Selected(), Count, NanMatches)
            If Known AndAlso Alternatives(Slot).Kind = 1 Then
                Known = CaseSelectedPredicate(Frames(GroupSlot), Alternatives(Slot).LastComparisonRow, HighBounds(), HighCount, HighNanMatches)
                If Known Then
                    NanMatches = (NanMatches AndAlso HighNanMatches)
                    CaseIntersect Selected(), Count, HighBounds(), HighCount
                End If
            End If
        End If
        If Known = 0 Then Arms(ClauseSlot).Known = 0: Continue For
        Arms(ClauseSlot).NanMatches Or= NanMatches
        For Item As Integer = 0 To Count - 1
            If BoundCount >= SAME_CASE_BOUND_LIMIT Then FailureText = "SELECT body comparison interval limit exceeded": Exit For
            BoundCount += 1
            If BoundCount > UBound(Bounds) Then ReDim Preserve Bounds(0 To (UBound(Bounds) + 1) * 2 - 1)
            Bounds(BoundCount).Interval = Selected(Item)
            Bounds(BoundCount).NextBound = Arms(ClauseSlot).FirstBound
            Arms(ClauseSlot).FirstBound = CLng(BoundCount)
        Next Item
    Next Slot
    WorkLeft -= CaseComparisonCount
    If CaseCoverageComplete = 0 OrElse WorkLeft < 0 Then FailureText = "SELECT body comparison domain budget exceeded"
    CaseComparisonCount = SavedCount: CaseCoverageComplete = SavedComplete
    Return Len(FailureText) = 0
End Function

Private Function SameCaseOverlaps(ByVal FirstArm As LongInt, ByVal SecondArm As LongInt, _
    Clauses() As SelectInputClause, Arms() As SameCaseArm, Bounds() As SameCaseBound, _
    ByRef WorkLeft As LongInt) As Integer
    If Arms(FirstArm).Known = 0 OrElse Arms(SecondArm).Known = 0 OrElse _
       Clauses(FirstArm).IsElse OrElse Clauses(SecondArm).IsElse Then Return -1
    If Arms(FirstArm).NanMatches AndAlso Arms(SecondArm).NanMatches Then Return -1
    Dim As LongInt FirstBound = Arms(FirstArm).FirstBound
    Do While FirstBound > 0
        Dim As LongInt SecondBound = Arms(SecondArm).FirstBound
        Do While SecondBound > 0
            WorkLeft -= 1: If WorkLeft < 0 Then Return -1
            If CaseIntervalsOverlap(Bounds(FirstBound).Interval, Bounds(SecondBound).Interval) Then Return -1
            SecondBound = Bounds(SecondBound).NextBound
        Loop
        FirstBound = Bounds(FirstBound).NextBound
    Loop
    Return 0
End Function

Private Function SameCaseCanGroup(ByVal FirstArm As LongInt, ByVal SecondArm As LongInt, _
    Clauses() As SelectInputClause, Arms() As SameCaseArm, Bounds() As SameCaseBound, _
    ByRef WorkLeft As LongInt) As Integer
    If Clauses(SecondArm).Ordinal = Clauses(FirstArm).Ordinal + 1 Then Return -1
    Dim As Integer MoveFirst = Arms(FirstArm).Known, MoveSecond = Arms(SecondArm).Known
    If Clauses(SecondArm).IsElse Then MoveSecond = 0
    For Slot As LongInt = FirstArm + 1 To SecondArm - 1
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Clauses(Slot).GroupSlot <> Clauses(FirstArm).GroupSlot Then Continue For
        ' An unknown CASE operand can execute work. Moving a known label past
        ' it may change whether that work runs, even without a value overlap.
        If Arms(Slot).Known = 0 Then Return 0
        If MoveFirst AndAlso SameCaseOverlaps(FirstArm, Slot, Clauses(), Arms(), Bounds(), WorkLeft) Then MoveFirst = 0
        If MoveSecond AndAlso SameCaseOverlaps(SecondArm, Slot, Clauses(), Arms(), Bounds(), WorkLeft) Then MoveSecond = 0
        If MoveFirst = 0 AndAlso MoveSecond = 0 Then Return 0
    Next Slot
    Return MoveFirst OrElse MoveSecond
End Function

Sub RunSameCaseArmsChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-CASE-013"
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled(RuleId, "case") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: repeated CASE bodies require complete compiler facts for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String Required(0 To 4) = {"select-case-inputs", "select-case-lowering-inputs", "lowered-ast", "macro-reference-origins", "formal-passing-modes"}
        For Slot As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Slot)) = 0 Then
                RecordAnalysisFailure "fb-linter: repeated CASE bodies require " + Required(Slot) + " for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = SAME_CASE_WORK_LIMIT, GroupCount, ClauseCount, AlternativeCount
    Dim As LongInt MemoryLeft = SAME_CASE_MEMORY_LIMIT - Schema27RowCount * 160 - UBound(ContractSymbols) * 64 - UBound(ContractNodes) * 40
    If MemoryLeft < 0 Then RecordAnalysisFailure "fb-linter: repeated CASE body scratch limit exceeded for " + RootPath: Exit Sub
    Dim As SelectInputGroup Groups()
    Dim As SelectInputClause Clauses()
    Dim As SelectInputAlternative Alternatives()
    If IndexSelectInputs(Groups(), GroupCount, Clauses(), ClauseCount, Alternatives(), AlternativeCount, WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: repeated CASE body inventory is incomplete for " + RootPath: Exit Sub
    End If
    TraceLog "same CASE body inventory: groups=" + LTrim(Str(GroupCount)) + ", clauses=" + LTrim(Str(ClauseCount))
    Dim As String FailureText
    ' Separate SELECTs cannot share alternatives. Avoid building body keys for
    ' single-arm groups, whose native operations have no comparison partner.
    Dim As Integer HasPartners
    For GroupSlot As LongInt = 1 To GroupCount
        WorkLeft -= 1
        If WorkLeft < 0 Then
            RecordAnalysisFailure "fb-linter: repeated CASE candidate budget exceeded for " + RootPath
            Exit Sub
        End If
        If Groups(GroupSlot).ClauseCount >= 2 Then HasPartners = -1
    Next GroupSlot
    If HasPartners = 0 Then
        ' An empty candidate set is still a decision about the source. A stale
        ' model must not hide an eligible pair added after it was exported.
        If SemanticVerifySourceInputs(WorkLeft, FailureText) = 0 Then _
            RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As SameCaseNativeIndex Graph
    If SameCaseIndexBuild(Graph, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As SameCaseArm Arms()
    Dim As SameCaseBound Bounds()
    ReDim Arms(0 To ClauseCount)
    If SameCaseBuildBounds(Groups(), GroupCount, Clauses(), ClauseCount, Alternatives(), AlternativeCount, _
        Arms(), Bounds(), WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As Long GroupLastClause(), NextClause(), GroupHeads()
    ReDim GroupLastClause(0 To GroupCount): ReDim NextClause(0 To ClauseCount): ReDim GroupHeads(0 To GroupCount)
    For Slot As LongInt = 1 To ClauseCount
        Dim As LongInt GroupSlot = Clauses(Slot).GroupSlot
        If GroupLastClause(GroupSlot) Then NextClause(GroupLastClause(GroupSlot)) = CLng(Slot) Else GroupHeads(GroupSlot) = CLng(Slot)
        GroupLastClause(GroupSlot) = CLng(Slot)
    Next Slot
    Dim As Long HashHeads(0 To 65520)
    Dim As FormalSpanFinding Pending()
    Dim As LongInt PendingCount
    ReDim Pending(0 To 31)
    For Slot As LongInt = 1 To ClauseCount
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        Dim As LongInt EndStatementRow, GroupSlot = Clauses(Slot).GroupSlot
        If Groups(GroupSlot).ClauseCount < 2 Then Continue For
        If NextClause(Slot) Then
            EndStatementRow = Clauses(NextClause(Slot)).StatementRow
        Else
            EndStatementRow = Schema27Find("ST", Schema27Value(Schema27Find("BEND", Schema27Value(Groups(GroupSlot).ConstructRow, 1)), 2))
        End If
        Arms(Slot).BodyKey = SameCaseBodyKey(Clauses(Slot), EndStatementRow, Graph, WorkLeft, FailureText)
        TraceLog "same CASE body key: clause=" + LTrim(Str(Slot)) + ", bytes=" + LTrim(Str(Len(Arms(Slot).BodyKey))) + ", " + Left(FailureText, 128)
        If Len(FailureText) Then Exit For
        If Len(Arms(Slot).BodyKey) = 0 Then Continue For
        MemoryLeft -= 2 * Len(Arms(Slot).BodyKey)
        If MemoryLeft < 0 Then FailureText = "repeated CASE body retained key limit exceeded": Exit For
        Dim As Long HashValue = (SameCaseHash(Arms(Slot).BodyKey, WorkLeft) + GroupSlot * 37) Mod 65521
        Dim As Long Earlier = HashHeads(HashValue)
        Do While Earlier > 0
            WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
            If Clauses(Earlier).GroupSlot = GroupSlot AndAlso Arms(Earlier).BodyKey = Arms(Slot).BodyKey AndAlso _
               SameCaseCanGroup(Earlier, Slot, Clauses(), Arms(), Bounds(), WorkLeft) Then
                If PendingCount >= SAME_CASE_SITE_LIMIT Then FailureText = "repeated CASE body finding limit exceeded": Exit Do
                If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
                Dim As AssignmentStorage Origin
                Origin.LocationRow = Schema27Find("LOC", "statement", Schema27Value(Clauses(Slot).StatementRow, 1), "opening-token")
                If Schema27Value(Origin.LocationRow, 11) <> "mapped" Then
                    Dim As LongInt MacroRow = Schema27Find("MR", "statement", Schema27Value(Clauses(Slot).StatementRow, 1), "start")
                    Dim As String MacroName
                    If MacroRow = 0 Then FailureText = "repeated CASE body has no original reporting site": Exit Do
                    If DeniedApiMacroSite(Schema27Number(MacroRow, 3), Origin.LocationRow, MacroName, WorkLeft, FailureText) = 0 Then Exit Do
                End If
                If SelfAssignmentSite(Origin, Pending(PendingCount), WorkLeft, FailureText) = 0 Then Exit Do
                PendingCount += 1: Exit Do
            End If
            Earlier = Arms(Earlier).NextHash
        Loop
        Arms(Slot).NextHash = HashHeads(HashValue): HashHeads(HashValue) = CLng(Slot)
    Next Slot
    If WorkLeft < 0 Then FailureText = "repeated CASE body work budget exceeded"
    If Len(FailureText) = 0 Then SemanticVerifySourceInputs WorkLeft, FailureText
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String MessageText = "This CASE body repeats an earlier compiler-equivalent body. Review for a copy/paste mistake or combine intentional alternatives while preserving label evaluation, first-match order and local lifetimes. No automatic merge."
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: repeated CASE publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, MessageText, "case"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_same_case_arms.bi
