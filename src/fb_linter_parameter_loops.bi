' Project: fb-linter parameter-loop policy
' File: fb_linter_parameter_loops.bi
' Purpose: Review loop counters that replace or hide caller-supplied arguments.
' Responsibilities: Actual FOR identities, definition body slots and fresh sites.
' This file intentionally does NOT infer loop targets from source spelling.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_PARAMETER_LOOPS_BI
#Define FB_LINTER_PARAMETER_LOOPS_BI

' ST preserves FB_TK_FOR from the accepted compiler grammar. Detail identities
' are sparse, so bound their lookup storage independently of symbol counts.
Const PARAMETER_LOOP_TOKEN_FOR As LongInt = 281
Const PARAMETER_LOOP_ID_LIMIT As LongInt = 1000000

Function ParameterLoopProcedure(ByVal SymbolId As LongInt, AliasLinks() As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    Dim As LongInt Visits
    Do While SymbolId > 0
        WorkLeft -= 1: Visits += 1
        If WorkLeft < 0 OrElse SymbolId > UBound(AliasLinks) OrElse Visits > UBound(AliasLinks) Then
            WorkLeft = -1: Return 0
        End If
        Dim As LongInt SymbolRow = Schema27Subject("symbol", LTrim(Str(SymbolId)))
        If Schema27Number(SymbolRow, 3) = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then _
            Return NamedFormalCanonicalId(SymbolId, AliasLinks(), WorkLeft)
        SymbolId = Schema27Number(SymbolRow, 11)
    Loop
    Return 0
End Function

Sub RunParameterLoopChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled("FBL-DATA-009", "data-flow") = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: parameter loops require complete compiler bodies for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "for-counter-identities"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "formal-passing-modes"), 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: parameter-loop identities are unavailable for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt SymbolCount = Schema27Count("S"), WorkLeft = FormalSpanWorkBudget()
    Dim As String FailureText
    If SymbolCount > EMPTY_BODY_STATEMENT_LIMIT OrElse Schema27Count("ST") > EMPTY_BODY_STATEMENT_LIMIT Then
        RecordAnalysisFailure "fb-linter: parameter-loop identity limit exceeded for " + RootPath: Exit Sub
    End If
    Dim As LongInt AliasLinks(), OwnerHeads(), VariableNext()
    Dim As Integer HasBody(), WrittenFormal()
    Dim As ParameterWriteSlot Slots()
    ReDim AliasLinks(0 To SymbolCount): ReDim OwnerHeads(0 To SymbolCount): ReDim VariableNext(0 To SymbolCount)
    ReDim HasBody(0 To SymbolCount): ReDim WrittenFormal(0 To SymbolCount): ReDim Slots(0 To SymbolCount)
    If UniqueFormalModeReceipts(WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "parameter-loop alias budget exceeded": Exit Do
        If Schema27Value(RowIndex, 5) = "canonical-symbol" Then
            Dim As LongInt OriginalId = Schema27Number(RowIndex, 2), ReplacementId = Schema27Number(RowIndex, 4)
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse Schema27Value(RowIndex, 3) <> "symbol" OrElse _
               OriginalId < 1 OrElse OriginalId > SymbolCount OrElse ReplacementId < 1 OrElse ReplacementId > SymbolCount Then
                FailureText = "parameter-loop canonical identity is invalid": Exit Do
            End If
            AliasLinks(OriginalId) = ReplacementId
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("P")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        Dim As LongInt OwnerId = NamedFormalCanonicalId(Schema27Number(RowIndex, 1), AliasLinks(), WorkLeft)
        If OwnerId < 1 OrElse OwnerId > SymbolCount OrElse WorkLeft < 0 Then
            FailureText = "parameter-loop procedure identity is invalid": Exit Do
        End If
        HasBody(OwnerId) = -1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("G")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        Dim As LongInt ParameterId = NamedFormalCanonicalId(Schema27Number(RowIndex, 2), AliasLinks(), WorkLeft)
        Dim As LongInt VariableId = Schema27Number(RowIndex, 7), ModeValue
        Select Case Schema27Value(RowIndex, 4)
        Case "byval": ModeValue = 1
        Case "byref": ModeValue = 2
        Case "bydesc": ModeValue = 3
        Case "vararg": ModeValue = 4
        End Select
        If ParameterId < 1 OrElse ParameterId > SymbolCount OrElse ModeValue = 0 OrElse WorkLeft < 0 Then
            FailureText = "parameter-loop signature slot is invalid": Exit Do
        End If
        If Slots(ParameterId).ModeValue <> 0 AndAlso Slots(ParameterId).ModeValue <> ModeValue Then
            FailureText = "parameter-loop canonical modes disagree": Exit Do
        End If
        Slots(ParameterId).ModeValue = ModeValue
        If VariableId > 0 Then
            Dim As LongInt OwnerId = NamedFormalCanonicalId(Schema27Number(RowIndex, 1), AliasLinks(), WorkLeft)
            Dim As LongInt VariableRow = Schema27Subject("symbol", LTrim(Str(VariableId)))
            If VariableId > SymbolCount OrElse OwnerId < 1 OrElse OwnerId > SymbolCount OrElse HasBody(OwnerId) = 0 OrElse _
               Schema27Number(VariableRow, 3) <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
               NamedFormalCanonicalId(Schema27Number(VariableRow, 11), AliasLinks(), WorkLeft) <> OwnerId OrElse _
               (Slots(ParameterId).VariableId > 0 AndAlso Slots(ParameterId).VariableId <> VariableId) OrElse WorkLeft < 0 Then
                FailureText = "parameter-loop body slot disagrees with its procedure": Exit Do
            End If
            Slots(ParameterId).VariableId = VariableId: Slots(ParameterId).OwnerId = OwnerId
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("S")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "parameter-loop formal budget exceeded": Exit Do
        Dim As String IdentityText = Schema27Value(RowIndex, 1)
        Dim As LongInt KindRow = Schema27Find("K", "symbol", IdentityText, "formal-span-kind")
        Dim As LongInt ModeRow = Schema27Find("K", "symbol", IdentityText, "formal-accepted-mode")
        Dim As LongInt WrittenRow = Schema27Find("K", "symbol", IdentityText, "formal-written-mode")
        Dim As LongInt DeclarationRow = Schema27Find("K", "symbol", IdentityText, "formal-declaration")
        Dim As LongInt RoleRow = Schema27Find("K", "symbol", IdentityText, "formal-role")
        If KindRow > 0 OrElse ModeRow > 0 OrElse WrittenRow > 0 OrElse DeclarationRow > 0 OrElse RoleRow > 0 Then
            Dim As String RoleText = Schema27Value(RoleRow, 4)
            Dim As LongInt WrittenMode = Schema27Number(WrittenRow, 4)
            If KindRow = 0 OrElse ModeRow = 0 OrElse WrittenRow = 0 OrElse DeclarationRow = 0 OrElse RoleRow = 0 OrElse _
               (RoleText <> "definition" AndAlso RoleText <> "prototype") OrElse WrittenMode < 0 OrElse WrittenMode > 2 Then
                FailureText = "parameter-loop original formal lacks complete mode receipts": Exit Do
            End If
            Dim As LongInt ParameterId = NamedFormalCanonicalId(Schema27Number(RowIndex, 1), AliasLinks(), WorkLeft)
            Dim As LongInt OwnerId = NamedFormalCanonicalId(Schema27Number(RowIndex, 11), AliasLinks(), WorkLeft)
            Dim As LongInt ModeValue = Schema27Number(ModeRow, 4)
            If Schema27Number(RowIndex, 3) <> FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM OrElse _
               ParameterId < 1 OrElse ParameterId > SymbolCount OrElse OwnerId < 1 OrElse OwnerId > SymbolCount OrElse _
               ModeValue < 1 OrElse ModeValue > 4 OrElse Slots(ParameterId).ModeValue <> ModeValue OrElse _
               (WrittenMode > 0 AndAlso ModeValue <> WrittenMode) OrElse WorkLeft < 0 Then
                FailureText = "parameter-loop original definition is inconsistent": Exit Do
            End If
            Dim As String DeclarationText = Schema27Value(DeclarationRow, 4)
            Dim As LongInt DeclarationId
            If FblintParseSemanticInteger(DeclarationText, DeclarationId) = 0 OrElse DeclarationId < 0 OrElse _
               DeclarationText <> LTrim(Str(DeclarationId)) Then
                FailureText = "parameter-loop original declaration is invalid": Exit Do
            End If
            Dim As LongInt OccurrenceRow = Schema27Find("DCL", DeclarationText)
            If DeclarationId > 0 Then
                If Schema27Value(OccurrenceRow, 2) <> IdentityText OrElse _
                   Schema27Value(OccurrenceRow, 3) <> "parameter-" + RoleText Then
                    FailureText = "parameter-loop original declaration disagrees with its role": Exit Do
                End If
            ElseIf Schema27Value(KindRow, 4) <> "generated" Then
                FailureText = "physical parameter-loop formal lacks its declaration": Exit Do
            End If
            If RoleText = "definition" AndAlso ModeValue < 4 Then
                Dim As LongInt VariableId = Slots(ParameterId).VariableId
                If HasBody(OwnerId) = 0 OrElse VariableId < 1 OrElse Slots(ParameterId).OwnerId <> OwnerId Then
                    FailureText = "parameter-loop definition lacks its actual body slot": Exit Do
                End If
                If WrittenFormal(VariableId) = 0 Then
                    WrittenFormal(VariableId) = -1
                    VariableNext(VariableId) = OwnerHeads(OwnerId): OwnerHeads(OwnerId) = VariableId
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As LongInt MaximumStatementId
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        Dim As LongInt StatementId = Schema27Number(RowIndex, 1)
        If StatementId > PARAMETER_LOOP_ID_LIMIT OrElse WorkLeft < 0 Then
            FailureText = "parameter-loop statement identity limit exceeded": Exit Do
        End If
        If StatementId > MaximumStatementId Then MaximumStatementId = StatementId
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As LongInt Counters()
    ReDim Counters(0 To MaximumStatementId)
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "parameter-loop observation budget exceeded": Exit Do
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        If Left(KeyText, 12) = "for-counter:" Then
            Dim As String StatementText = Mid(KeyText, 13), KindText = Schema27Value(RowIndex, 4)
            Dim As LongInt StatementId, VariableId = Schema27Number(RowIndex, 2)
            If FblintParseSemanticInteger(StatementText, StatementId) = 0 OrElse StatementId < 1 OrElse _
               StatementId > MaximumStatementId OrElse StatementText <> LTrim(Str(StatementId)) OrElse _
               Schema27Value(RowIndex, 1) <> "symbol" OrElse VariableId < 1 OrElse VariableId > SymbolCount OrElse _
               (KindText <> "local" AndAlso KindText <> "existing") Then
                FailureText = "parameter-loop counter observation is invalid": Exit Do
            End If
            Dim As LongInt StatementRow = Schema27Find("ST", StatementText)
            Dim As LongInt VariableRow = Schema27Subject("symbol", LTrim(Str(VariableId)))
            If Counters(StatementId) <> 0 OrElse Schema27Number(StatementRow, 9) <> PARAMETER_LOOP_TOKEN_FOR OrElse _
               Schema27Number(VariableRow, 3) <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
               Schema27Rows(RowIndex).ModuleOrdinal <> Schema27Rows(StatementRow).ModuleOrdinal Then
                FailureText = "parameter-loop counter lacks unique native statement ownership": Exit Do
            End If
            Counters(StatementId) = VariableId
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT), Messages()
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount, PendingCount
    Dim As FormalSpanFinding Pending()
    ReDim Pending(0 To Schema27Count("ST")): ReDim Messages(0 To Schema27Count("ST"))
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "parameter-loop matching budget exceeded": Exit Do
        ' Aggregate members can use this keyword without opening a loop.
        ' The accepted parser dispatch supplies the executable statement role.
        If Schema27Number(RowIndex, 9) = PARAMETER_LOOP_TOKEN_FOR AndAlso _
           Schema27Value(Schema27Find("STE", Schema27Value(RowIndex, 1)), 2) = "compound" Then
            Dim As String StatementText = Schema27Value(RowIndex, 1)
            Dim As LongInt StatementId = Schema27Number(RowIndex, 1), CounterId = Counters(StatementId)
            If CounterId = 0 OrElse Schema27Value(Schema27Find("STE", StatementText), 3) <> "parsed" Then
                FailureText = "accepted FOR lacks its complete counter observation": Exit Do
            End If
            Dim As LongInt OwnerId = NamedFormalCanonicalId(Schema27Number(RowIndex, 4), AliasLinks(), WorkLeft)
            Dim As LongInt CounterRow = Schema27Subject("symbol", LTrim(Str(CounterId)))
            Dim As LongInt CounterOwner = ParameterLoopProcedure(Schema27Number(CounterRow, 11), AliasLinks(), WorkLeft)
            Dim As String CounterName = UCase(Schema27Value(CounterRow, 2))
            If WorkLeft < 0 Then FailureText = "parameter-loop scope budget exceeded": Exit Do
            Dim As String CounterKind = Schema27Value(Schema27Find("K", "symbol", LTrim(Str(CounterId)), "for-counter:" + StatementText), 4)
            If (CounterKind = "local" AndAlso (CounterOwner <> OwnerId OrElse WrittenFormal(CounterId))) OrElse _
               (WrittenFormal(CounterId) AndAlso CounterOwner <> OwnerId) Then
                FailureText = "parameter-loop counter scope disagrees with its accepted declaration": Exit Do
            End If
            Dim As LongInt ParameterVariable
            If CounterOwner = OwnerId AndAlso OwnerId > 0 AndAlso OwnerId <= SymbolCount Then
                ParameterVariable = OwnerHeads(OwnerId)
                Do While ParameterVariable > 0
                    WorkLeft -= 1
                    If WorkLeft < 0 Then FailureText = "parameter-loop argument budget exceeded": Exit Do
                    Dim As String ParameterName = UCase(Schema27Value(Schema27Subject("symbol", LTrim(Str(ParameterVariable))), 2))
                    If ParameterVariable = CounterId OrElse ParameterName = CounterName Then Exit Do
                    ParameterVariable = VariableNext(ParameterVariable)
                Loop
            End If
            If ParameterVariable > 0 AndAlso Len(FailureText) = 0 Then
                Pending(PendingCount).NameText = CounterName
                Dim As LongInt LocationRow = Schema27Find("LOC", "statement", StatementText, "for-counter")
                Dim As LongInt OriginRow = Schema27Find("MR", "statement", StatementText, "for-counter")
                Dim As LongInt ExpansionId = Schema27Number(OriginRow, 3)
                If ExpansionId > 0 Then
                    LocationRow = 0
                    If DeniedApiMacroSite(ExpansionId, LocationRow, Pending(PendingCount).NameText, WorkLeft, FailureText, -1) = 0 Then Exit Do
                End If
                If DeniedNameAtLocation(LocationRow, PendingCount, Pending(), SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                If ParameterVariable = CounterId Then
                    Messages(PendingCount) = "FOR counter " + CounterName + " reuses the definition's caller-supplied parameter variable. Review using a separate counter; no calling-convention change is proposed."
                Else
                    Messages(PendingCount) = "FOR counter " + CounterName + " hides a caller-supplied parameter with a distinct scoped variable. The argument is unchanged; review a separate counter name."
                End If
                PendingCount += 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount > 0 AndAlso PendingCount > WorkLeft \ _
       (CLngInt(FindingHashMaximumBucketCount) + PendingCount) Then
        RecordAnalysisFailure "fb-linter: parameter-loop publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Slot As Integer = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            "FBL-DATA-009", Messages(Slot), "data-flow"
    Next Slot
End Sub

#EndIf
' end of fb_linter_parameter_loops.bi
