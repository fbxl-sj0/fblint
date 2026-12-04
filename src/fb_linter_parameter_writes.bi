' Project: fb-linter parameter input policy
' File: fb_linter_parameter_writes.bi
' Purpose: Review direct writes to accepted BYVAL parameter copies.
' Responsibilities: Original formals, canonical body slots and fresh name sites.
' This file intentionally does NOT infer alias effects or rewrite passing modes.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_PARAMETER_WRITES_BI
#Define FB_LINTER_PARAMETER_WRITES_BI

Type ParameterWriteSlot
    ModeValue As LongInt
    OwnerId As LongInt
    VariableId As LongInt
End Type

' A parameter's accepted mode and actual body variable are independent of
' source spelling, visibility and ABI lowering. Direct-write receipts include
' generated identifiers and native destinations without inventing locations.
Sub RunParameterWriteChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled("FBL-DATA-004", "data-flow") = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: parameter writes require complete compiler bodies for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "formal-passing-modes"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "for-counter-writes"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "direct-source-writes"), 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: direct parameter-write receipts are unavailable for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt SymbolCount = Schema27Count("S")
    If SymbolCount > EMPTY_BODY_STATEMENT_LIMIT Then
        RecordAnalysisFailure "fb-linter: parameter-write identity limit exceeded for " + RootPath: Exit Sub
    End If
    Dim As ParameterWriteSlot Slots()
    Dim As LongInt AliasLinks()
    Dim As Integer HasBody()
    ReDim Slots(0 To SymbolCount): ReDim AliasLinks(0 To SymbolCount): ReDim HasBody(0 To SymbolCount)
    Dim As LongInt WorkLeft = FormalSpanWorkBudget()
    Dim As String FailureText
    If UniqueFormalModeReceipts(WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "parameter-write alias budget exceeded": Exit Do
        If Schema27Value(RowIndex, 5) = "canonical-symbol" Then
            Dim As LongInt OriginalId = Schema27Number(RowIndex, 2), ReplacementId = Schema27Number(RowIndex, 4)
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse Schema27Value(RowIndex, 3) <> "symbol" OrElse _
               OriginalId < 1 OrElse OriginalId > SymbolCount OrElse ReplacementId < 1 OrElse ReplacementId > SymbolCount Then
                FailureText = "parameter-write canonical identity is invalid": Exit Do
            End If
            AliasLinks(OriginalId) = ReplacementId
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("P")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        Dim As LongInt OwnerId = NamedFormalCanonicalId(Schema27Number(RowIndex, 1), AliasLinks(), WorkLeft)
        If OwnerId < 1 OrElse OwnerId > SymbolCount OrElse WorkLeft < 0 Then
            FailureText = "parameter-write procedure ownership is invalid": Exit Do
        End If
        HasBody(OwnerId) = -1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("G")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        Dim As LongInt ParameterId = NamedFormalCanonicalId(Schema27Number(RowIndex, 2), AliasLinks(), WorkLeft)
        Dim As LongInt ModeValue
        Select Case Schema27Value(RowIndex, 4)
        Case "byval": ModeValue = 1
        Case "byref": ModeValue = 2
        Case "bydesc": ModeValue = 3
        Case "vararg": ModeValue = 4
        End Select
        If ParameterId < 1 OrElse ParameterId > SymbolCount OrElse ModeValue = 0 OrElse WorkLeft < 0 Then
            FailureText = "parameter-write signature slot is invalid": Exit Do
        End If
        If Slots(ParameterId).ModeValue <> 0 AndAlso Slots(ParameterId).ModeValue <> ModeValue Then
            FailureText = "parameter-write canonical modes disagree": Exit Do
        End If
        Slots(ParameterId).ModeValue = ModeValue
        Dim As LongInt VariableId = Schema27Number(RowIndex, 7)
        If VariableId > 0 Then
            Dim As LongInt OwnerId = NamedFormalCanonicalId(Schema27Number(RowIndex, 1), AliasLinks(), WorkLeft)
            Dim As LongInt VariableRow = Schema27Subject("symbol", LTrim(Str(VariableId)))
            Dim As LongInt VariableOwner = NamedFormalCanonicalId(Schema27Number(VariableRow, 11), AliasLinks(), WorkLeft)
            If OwnerId < 1 OrElse OwnerId > SymbolCount OrElse HasBody(OwnerId) = 0 OrElse _
               Schema27Number(VariableRow, 3) <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse VariableOwner <> OwnerId OrElse _
               (Slots(ParameterId).VariableId > 0 AndAlso Slots(ParameterId).VariableId <> VariableId) OrElse _
               (Slots(ParameterId).OwnerId > 0 AndAlso Slots(ParameterId).OwnerId <> OwnerId) OrElse WorkLeft < 0 Then
                FailureText = "parameter-write body variable disagrees with its procedure": Exit Do
            End If
            Slots(ParameterId).VariableId = VariableId
            Slots(ParameterId).OwnerId = OwnerId
            Dim As String WriteFlag = Schema27Value(Schema27Find("K", "symbol", LTrim(Str(VariableId)), "direct-source-write"), 4)
            If WriteFlag <> "0" AndAlso WriteFlag <> "1" Then
                FailureText = "parameter body lacks an explicit direct-write observation": Exit Do
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT), Messages()
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount, PendingCount
    Dim As FormalSpanFinding Pending()
    ReDim Pending(0 To SymbolCount): ReDim Messages(0 To SymbolCount)
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    RowIndex = Schema27First("S")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "parameter-write formal budget exceeded": Exit Do
        Dim As String IdentityText = Schema27Value(RowIndex, 1)
        Dim As LongInt KindRow = Schema27Find("K", "symbol", IdentityText, "formal-span-kind")
        Dim As LongInt ModeRow = Schema27Find("K", "symbol", IdentityText, "formal-accepted-mode")
        Dim As LongInt WrittenRow = Schema27Find("K", "symbol", IdentityText, "formal-written-mode")
        Dim As LongInt DeclarationRow = Schema27Find("K", "symbol", IdentityText, "formal-declaration")
        Dim As LongInt RoleRow = Schema27Find("K", "symbol", IdentityText, "formal-role")
        If KindRow > 0 OrElse ModeRow > 0 OrElse WrittenRow > 0 OrElse DeclarationRow > 0 OrElse RoleRow > 0 Then
            If KindRow = 0 OrElse ModeRow = 0 OrElse WrittenRow = 0 OrElse DeclarationRow = 0 OrElse RoleRow = 0 Then
                FailureText = "parameter-write formal lacks complete original receipts": Exit Do
            End If
            Dim As LongInt AcceptedMode, WrittenMode, DeclarationId
            Dim As String ModeText = Schema27Value(ModeRow, 4), WrittenText = Schema27Value(WrittenRow, 4)
            Dim As String DeclarationText = Schema27Value(DeclarationRow, 4), RoleText = Schema27Value(RoleRow, 4)
            Dim As LongInt CanonicalId = NamedFormalCanonicalId(Schema27Number(RowIndex, 1), AliasLinks(), WorkLeft)
            Dim As LongInt OwnerId = NamedFormalCanonicalId(Schema27Number(RowIndex, 11), AliasLinks(), WorkLeft)
            If FblintParseSemanticInteger(ModeText, AcceptedMode) = 0 OrElse _
               FblintParseSemanticInteger(WrittenText, WrittenMode) = 0 OrElse _
               FblintParseSemanticInteger(DeclarationText, DeclarationId) = 0 OrElse DeclarationId < 0 OrElse _
               DeclarationText <> LTrim(Str(DeclarationId)) OrElse AcceptedMode < 1 OrElse AcceptedMode > 4 OrElse _
               WrittenMode < 0 OrElse WrittenMode > 2 OrElse (WrittenMode > 0 AndAlso AcceptedMode <> WrittenMode) OrElse _
               (RoleText <> "prototype" AndAlso RoleText <> "definition") OrElse _
               Schema27Number(RowIndex, 3) <> FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM OrElse _
               CanonicalId < 1 OrElse CanonicalId > SymbolCount OrElse OwnerId < 1 OrElse OwnerId > SymbolCount OrElse _
               Slots(CanonicalId).ModeValue <> AcceptedMode OrElse WorkLeft < 0 Then
                FailureText = "parameter-write original mode or owner is invalid": Exit Do
            End If
            Dim As LongInt OccurrenceRow = Schema27Find("DCL", DeclarationText)
            If DeclarationId > 0 Then
                If OccurrenceRow = 0 OrElse Schema27Value(OccurrenceRow, 2) <> IdentityText OrElse _
                   Schema27Value(OccurrenceRow, 3) <> "parameter-" + RoleText OrElse _
                   Schema27Rows(OccurrenceRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then
                    FailureText = "parameter-write original declaration is inconsistent": Exit Do
                End If
            ElseIf Schema27Value(KindRow, 4) <> "generated" Then
                FailureText = "physical written parameter lacks its original declaration": Exit Do
            End If
            If RoleText = "definition" Then
                If HasBody(OwnerId) = 0 OrElse (AcceptedMode <= 3 AndAlso _
                   (Slots(CanonicalId).OwnerId <> OwnerId OrElse Slots(CanonicalId).VariableId < 1)) Then
                    FailureText = "parameter-write definition lacks its actual body slot": Exit Do
                End If
                If AcceptedMode = 1 Then
                    Dim As String VariableText = LTrim(Str(Slots(CanonicalId).VariableId))
                    If Schema27Value(Schema27Find("K", "symbol", VariableText, "direct-source-write"), 4) = "1" Then
                        Dim As LongInt LocationRow = Schema27Find("LOC", "declaration", DeclarationText, "range")
                        Dim As LongInt OriginRow = Schema27Find("MR", "symbol", IdentityText, "formal-name")
                        Dim As LongInt ExpansionId = Schema27Number(OriginRow, 3)
                        Dim As String NameText = Schema27Value(Schema27Find("K", "symbol", IdentityText, "declaration-name"), 4)
                        If Len(NameText) = 0 Then FailureText = "written parameter lacks its original name": Exit Do
                        Pending(PendingCount).NameText = UCase(NameText)
                        If ExpansionId > 0 Then
                            If Schema27Value(Schema27Find("CAP", LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal)), "macro-reference-origins"), 3) <> "available" Then
                                FailureText = "written parameter macro origins are unavailable": Exit Do
                            End If
                            LocationRow = 0
                            If DeniedApiMacroSite(ExpansionId, LocationRow, Pending(PendingCount).NameText, WorkLeft, FailureText, -1) = 0 Then Exit Do
                        ElseIf DeclarationId = 0 Then
                            FailureText = "generated written parameter lacks its observed invocation": Exit Do
                        End If
                        If DeniedNameAtLocation(LocationRow, PendingCount, Pending(), SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                        Messages(PendingCount) = "BYVAL parameter " + NameText + " is written in this accepted definition; only the callee's local copy changes. Review the input's intended use; no calling-convention change is proposed."
                        PendingCount += 1
                    End If
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount > 0 AndAlso PendingCount > WorkLeft \ _
       (CLngInt(FindingHashMaximumBucketCount) + PendingCount) Then
        RecordAnalysisFailure "fb-linter: parameter-write publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Slot As Integer = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            "FBL-DATA-004", Messages(Slot), "data-flow"
    Next Slot
End Sub

#EndIf
' end of fb_linter_parameter_writes.bi
