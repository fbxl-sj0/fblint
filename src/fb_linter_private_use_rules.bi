' Project: fb-linter data-flow checks
' File: fb_linter_private_use_rules.bi
' Purpose: Review unused private constants and procedure results.
' Responsibilities: Canonical declarations, complete uses and original header choices.
' This file intentionally does NOT parse declarations or classify calls from text.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_PRIVATE_USE_RULES_BI
#Define FB_LINTER_PRIVATE_USE_RULES_BI

Type PrivateUseFinding
    Site As FormalSpanFinding
    RuleId As String
    MessageText As String
End Type

Private Function PrivateUseModuleSymbol(ByVal SymbolId As LongInt) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        If .OriginText <> "source" OrElse (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_PRIVATE) = 0 OrElse _
           (.Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXPORT)) <> 0 Then Return 0
        If .OwnerId < 1 OrElse .OwnerId > UBound(ContractSymbols) Then Return 0
        ' Namespace ownership distinguishes module declarations from locals
        ' and TYPE members without relying on qualified name spelling.
        If ContractSymbols(.OwnerId).ClassId <> 8 Then Return 0
    End With
    Return -1
End Function

Private Sub PrivateUseAppend(Pending() As PrivateUseFinding, ByRef PendingCount As LongInt, _
    ByRef Site As FormalSpanFinding, ByRef RuleId As String, ByRef MessageText As String, ByRef WorkLeft As LongInt)
    WorkLeft -= Len(Site.Path) + Len(MessageText) + SizeOf(PrivateUseFinding)
    If WorkLeft < 0 Then Exit Sub
    If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
    Pending(PendingCount).Site = Site
    Pending(PendingCount).RuleId = RuleId
    Pending(PendingCount).MessageText = MessageText
    PendingCount += 1
End Sub

Sub RunSemanticPrivateUseChecks(ByRef RootPath As String)
    Dim As Integer CheckConstants = RuleIsEnabled("FBL-DATA-002", "data-flow")
    Dim As Integer CheckProcedures = SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-DATA-003", "data-flow")
    Dim As Integer CheckResults = SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-DATA-005", "data-flow")
    If Options.SemanticAnalysis = 0 OrElse (CheckConstants = 0 AndAlso CheckProcedures = 0 AndAlso CheckResults = 0) Then Exit Sub
    Dim As String FailureText
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        FailureText = "private-use checks require a complete current compiler model"
    Else
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            Dim As String ModuleText = LTrim(Str(ModuleOrdinal))
            If Schema27Value(Schema27Find("CAP", ModuleText, "macro-reference-origins"), 3) <> "available" OrElse _
               (CheckConstants AndAlso Schema27Value(Schema27Find("CAP", ModuleText, "declaration-typing-inputs"), 3) <> "available") OrElse _
               ((CheckProcedures OrElse CheckResults) AndAlso _
                Schema27Value(Schema27Find("CAP", ModuleText, "procedure-abi-policy-inputs"), 3) <> "available") Then
                FailureText = "original private-use observations are unavailable": Exit For
            End If
        Next ModuleOrdinal
    End If
    If Len(FailureText) Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As LongInt WorkLeft = FormalSpanWorkBudget(), MacroReferences()
    ReDim MacroReferences(0 To UBound(ContractSymbols))
    Dim As LongInt RowIndex = Schema27First("MR")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(Schema27Value(RowIndex, 4), 10) = "reference-" Then
            Dim As LongInt SymbolId = Schema27Number(RowIndex, 2)
            If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then
                FailureText = "private-use macro binding is missing": Exit Do
            End If
            Dim As LongInt CanonicalId = ContractSymbols(SymbolId).CanonicalId
            If CanonicalId > 0 AndAlso CanonicalId <= UBound(MacroReferences) Then MacroReferences(CanonicalId) += 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As PrivateUseFinding Pending()
    Dim As LongInt PendingCount
    ReDim Pending(0 To 31)
    If CheckConstants AndAlso WorkLeft >= 0 AndAlso Len(FailureText) = 0 Then
        Dim As DeclarationInputGroup Groups()
        Dim As DeclarationTypeInput Inputs()
        Dim As LongInt GroupCount, InputCount
        If IndexDeclarationTypes(Groups(), GroupCount, Inputs(), InputCount) = 0 Then
            FailureText = "private constant declaration coverage is incomplete"
        Else
            For Slot As LongInt = 1 To InputCount
                WorkLeft -= 1: If WorkLeft < 0 Then Exit For
                If Groups(Inputs(Slot).GroupSlot).KindText <> "const" Then Continue For
                Dim As LongInt SymbolId = Schema27Number(Inputs(Slot).SymbolRow, 1)
                If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then FailureText = "private constant binding is missing": Exit For
                SymbolId = ContractSymbols(SymbolId).CanonicalId
                If PrivateUseModuleSymbol(SymbolId) = 0 Then Continue For
                If ContractSymbols(SymbolId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_CONST OrElse _
                   ContractSymbols(SymbolId).HasBindingReference OrElse MacroReferences(SymbolId) Then Continue For
                Dim As AssignmentStorage Origin
                Origin.LocationRow = Schema27Find("LOC", "source-context", LTrim(Str(Inputs(Slot).SourceId)), Schema27Value(Inputs(Slot).PropertyRow, 3))
                Origin.MacroOriginRow = Schema27Find("MR", "symbol", Schema27Value(Inputs(Slot).PropertyRow, 2), Schema27Value(Inputs(Slot).PropertyRow, 3))
                Dim As FormalSpanFinding Site
                If SelfAssignmentSite(Origin, Site, WorkLeft, FailureText) = 0 Then Exit For
                If Site.Path <> RootPath Then Continue For
                Dim As String RuleId = "FBL-DATA-002"
                Dim As String MessageText = "Private module constant '" + ContractSymbols(SymbolId).NameText + _
                    "' is not referenced in the analyzed translation unit."
                PrivateUseAppend Pending(), PendingCount, Site, RuleId, MessageText, WorkLeft
            Next Slot
        End If
    End If
    If (CheckProcedures OrElse CheckResults) AndAlso WorkLeft >= 0 AndAlso Len(FailureText) = 0 Then
        Dim As AbiPolicyInput Policies()
        Dim As LongInt PolicyCount
        If IndexAbiPolicyInputs(Policies(), PolicyCount) = 0 Then
            FailureText = "private procedure header coverage is incomplete"
        Else
            For Slot As LongInt = 1 To PolicyCount
                WorkLeft -= 1: If WorkLeft < 0 Then Exit For
                With Policies(Slot)
                    If .Header.RoleText <> "definition" OrElse .Header.HasLibrary OrElse .Header.HasAlias OrElse .HasWrittenConvention Then Continue For
                    Dim As LongInt SymbolId = Schema27Number(.Header.SymbolRow, 1)
                    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then FailureText = "private procedure binding is missing": Exit For
                    SymbolId = ContractSymbols(SymbolId).CanonicalId
                    If PrivateUseModuleSymbol(SymbolId) = 0 OrElse MacroReferences(SymbolId) Then Continue For
                    If Len(ContractSymbols(SymbolId).AliasText) OrElse _
                       (ContractSymbols(SymbolId).ProcedureKind <> "sub" AndAlso ContractSymbols(SymbolId).ProcedureKind <> "function") Then Continue For
                    Dim As String RuleId, MessageText
                    If CheckProcedures AndAlso FblintSemanticProcedureReferenceState(SymbolId) = 1 Then
                        RuleId = "FBL-DATA-003"
                        MessageText = "Private procedure '" + ContractSymbols(SymbolId).NameText + _
                            "' has no non-recursive compiler-resolved call or procedure-address reference in the analyzed translation unit."
                    ElseIf CheckResults AndAlso ContractSymbols(SymbolId).ProcedureKind = "function" AndAlso _
                        FblintSemanticDiscardedFunctionResultState(SymbolId) Then
                        RuleId = "FBL-DATA-005"
                        MessageText = "Every compiler-resolved call to private function '" + ContractSymbols(SymbolId).NameText + "' discards its return value."
                    End If
                    If Len(RuleId) = 0 Then Continue For
                    Dim As AssignmentStorage Origin
                    Origin.LocationRow = Schema27Find("LOC", "source-context", LTrim(Str(.Header.SourceId)), Schema27Value(.Header.PropertyRow, 3))
                    Origin.MacroOriginRow = Schema27Find("MR", "symbol", Schema27Value(.Header.PropertyRow, 2), Schema27Value(.Header.PropertyRow, 3))
                    Dim As FormalSpanFinding Site
                    If SelfAssignmentSite(Origin, Site, WorkLeft, FailureText) = 0 Then Exit For
                    If Site.Path <> RootPath Then Continue For
                    PrivateUseAppend Pending(), PendingCount, Site, RuleId, MessageText, WorkLeft
                End With
            Next Slot
        End If
    End If
    If WorkLeft < 0 Then FailureText = "private-use traversal work budget exceeded"
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), FileRow = Schema27First("FILE"), ByteCount
    Dim As Integer FileCount
    Do While FileRow > 0 AndAlso Len(FailureText) = 0 AndAlso PendingCount > 0
        If VerifyFormalSpanFile(FileRow, VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then Exit Do
        FileRow = Schema27Rows(FileRow).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount Then
        BeginFindingPublicationPlan WorkLeft
        For Slot As LongInt = 0 To PendingCount - 1
            With Pending(Slot)
                If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText) = 0 Then Exit For
            End With
        Next Slot
        If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: private-use publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText, "data-flow"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_private_use_rules.bi
