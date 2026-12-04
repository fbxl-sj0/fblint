' Project: fb-linter common branch statements
' File: fb_linter_shared_branches.bi
' Purpose: Review shared code at native IF/SELECT arm boundaries.
' Responsibilities: Complete semantic inputs, bounded analysis, atomic findings.
' This file intentionally does NOT supply automatic relocation edits.
#Ifndef FB_LINTER_SHARED_BRANCHES_BI
#Define FB_LINTER_SHARED_BRANCHES_BI

#Include Once "fb_linter_shared_branch_inputs.bi"
#Include Once "fb_linter_shared_branch_keys.bi"
#Include Once "fb_linter_shared_branch_proofs.bi"
#Include Once "fb_linter_shared_branch_context.bi"
#Include Once "fb_linter_shared_branch_ranges.bi"

Type SharedBranchFinding
    Site As FormalSpanFinding
    PrefixCount As LongInt
    TailCount As LongInt
End Type

Private Function SharedBranchMessage(ByRef Finding As SharedBranchFinding) As String
    Dim As String RegionText
    If Finding.PrefixCount > 0 Then RegionText = LTrim(Str(Finding.PrefixCount)) + " leading"
    If Finding.TailCount > 0 Then
        If Len(RegionText) Then RegionText += " and "
        RegionText += LTrim(Str(Finding.TailCount)) + " trailing"
    End If
    Return "Every arm shares " + RegionText + " compiler-selected statement(s). Consider extracting this code; preserve branch selection, bindings, scope and cleanup, and rename moved locals when needed. No automatic rewrite."
End Function

Sub RunSharedBranchChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-BOOL-040"
    If SelectedRuleCount = 0 OrElse RuleIsEnabled(RuleId, "bool") = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: shared branch checks require complete current compiler facts for " + RootPath: Exit Sub
    End If
    Dim As String Capabilities(0 To 13) = {"if-arm-inputs", "if-condition-inputs", "select-case-inputs", "select-case-lowering-inputs", _
        "declaration-typing-inputs", "lowered-ast", "parsed-expression-origins", "macro-reference-origins", _
        "argument-default-origin", "symbol-identities", "statement-control-operations", "bound-expression-symbols", "formal-passing-modes", "variable-cleanup-inputs"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Slot As Integer = 0 To 13
            If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), Capabilities(Slot)), 3) <> "available" Then
                RecordAnalysisFailure "fb-linter: shared branch observation " + Capabilities(Slot) + " is unavailable for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    Dim As LongInt MemoryBytes = Schema27RowCount * 240 + (UBound(ContractNodes) + 1) * 32 + _
        (UBound(ContractSymbols) + 1) * 32 + SHARED_BRANCH_KEY_LIMIT + _
        2 * CLngInt(SHARED_BRANCH_FINDING_LIMIT) * SizeOf(SharedBranchFinding)
    If MemoryBytes > SHARED_BRANCH_MEMORY_LIMIT Then
        RecordAnalysisFailure "fb-linter: shared branch scratch budget exceeded for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = SHARED_BRANCH_WORK_LIMIT, GroupCount, ArmCount, ConditionCount, SelectCount, AlternativeCount
    Dim As String FailureText
    Dim As SharedBranchGroup Groups()
    Dim As SharedBranchArm Arms()
    Dim As IfConditionInput Conditions()
    Dim As SelectInputGroup SelectGroups()
    Dim As SelectInputClause Clauses()
    Dim As SelectInputAlternative Alternatives()
    Dim As Long BlockSlots(), Membership(), NextStatement(), PreviousStatement()
    If SharedBranchIndexArms(Groups(), GroupCount, Arms(), ArmCount, BlockSlots(), Membership(), NextStatement(), PreviousStatement(), _
        Conditions(), ConditionCount, SelectGroups(), SelectCount, Alternatives(), AlternativeCount, Clauses(), WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then FailureText = "shared branch arm index budget exceeded"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    If GroupCount = 0 Then
        SemanticVerifySourceInputs WorkLeft, FailureText
        If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As LongInt Heads(), Links()
    Dim As UByte Escaped(), Active()
    Dim As Long MacroRoots(), DeclSlots(), PredicateHeads()
    Dim As DeclarationInputGroup DeclGroups()
    Dim As DeclarationTypeInput DeclInputs()
    Dim As SharedBranchPredicate Predicates()
    If SharedBranchNativeIndex(Heads(), Links(), Escaped(), Active(), WorkLeft, FailureText) = 0 OrElse _
       SharedBranchGuards(Groups(), GroupCount, BlockSlots(), Active(), MacroRoots(), WorkLeft, FailureText) = 0 OrElse _
       SharedBranchIndexDeclarations(DeclGroups(), DeclInputs(), DeclSlots(), Membership(), Arms(), Groups(), WorkLeft, FailureText) = 0 OrElse _
       SharedBranchPredicates(Groups(), GroupCount, Arms(), ArmCount, BlockSlots(), Conditions(), ConditionCount, SelectGroups(), _
        SelectCount, Clauses(), Alternatives(), AlternativeCount, Predicates(), PredicateHeads(), WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then FailureText = "shared branch proof index budget exceeded"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As SharedBranchFinding Pending()
    ReDim Pending(0 To 31)
    Dim As LongInt PendingCount
    For Slot As LongInt = 1 To GroupCount
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        If Groups(Slot).PrefixSafe = 0 AndAlso Groups(Slot).TailSafe = 0 Then Continue For
        Dim As LongInt PrefixCount, TailCount
        If SharedBranchRanges(Slot, Groups(), Arms(), NextStatement(), PreviousStatement(), Heads(), Links(), DeclSlots(), DeclGroups(), _
            DeclInputs(), Escaped(), MacroRoots(), Predicates(), PredicateHeads(), PrefixCount, TailCount, WorkLeft, FailureText) = 0 Then Exit For
        If PrefixCount = 0 AndAlso TailCount = 0 Then Continue For
        If PendingCount >= SHARED_BRANCH_FINDING_LIMIT Then FailureText = "shared branch finding budget exceeded": Exit For
        If PendingCount > UBound(Pending) Then
            Dim As LongInt LastSlot = (UBound(Pending) + 1) * 2 - 1
            If LastSlot >= SHARED_BRANCH_FINDING_LIMIT Then LastSlot = SHARED_BRANCH_FINDING_LIMIT - 1
            ReDim Preserve Pending(0 To LastSlot)
        End If
        Dim As LongInt HeaderRow = Groups(Slot).HeaderRow
        Dim As LongInt LocationRow = Schema27Find("LOC", "statement", Schema27Value(HeaderRow, 1), "opening-token")
        If Schema27Value(LocationRow, 11) <> "mapped" Then
            Dim As String MacroName
            If DeniedApiMacroSite(MacroRoots(HeaderRow), LocationRow, MacroName, WorkLeft, FailureText) = 0 Then Exit For
        End If
        Dim As AssignmentStorage Storage
        Storage.LocationRow = LocationRow
        If SelfAssignmentSite(Storage, Pending(PendingCount).Site, WorkLeft, FailureText) = 0 Then Exit For
        Pending(PendingCount).PrefixCount = PrefixCount: Pending(PendingCount).TailCount = TailCount: PendingCount += 1
    Next Slot
    If WorkLeft < 0 Then FailureText = "shared branch traversal budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot).Site
            Dim As String MessageText = SharedBranchMessage(Pending(Slot))
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: shared branch publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot).Site
            Dim As String MessageText = SharedBranchMessage(Pending(Slot))
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, MessageText, "bool", SEVERITY_INFO
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_shared_branches.bi
