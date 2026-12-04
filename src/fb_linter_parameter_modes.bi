' Project: fb-linter original formal policies
' File: fb_linter_parameter_modes.bi
' Purpose: Review omitted passing words on accepted procedure definitions.
' Responsibilities: Original parser choices, complete receipts and fresh sites.
' This file intentionally does NOT parse headers, infer defaults or rewrite ABI.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_PARAMETER_MODES_BI
#Define FB_LINTER_PARAMETER_MODES_BI

Function UniqueFormalModeReceipts(ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As UByte SeenProperties()
    ReDim SeenProperties(0 To Schema27Count("S"))
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "formal-mode property budget exceeded": Return 0
        ' Four bits represent the independent accepted, written, occurrence
        ' and role receipts. Unlike generic refreshable K metadata, each is
        ' a single observation of this original parser parameter.
        Dim As Integer PropertyBit
        Select Case Schema27Value(RowIndex, 3)
        Case "formal-accepted-mode": PropertyBit = 1
        Case "formal-written-mode": PropertyBit = 2
        Case "formal-declaration": PropertyBit = 4
        Case "formal-role": PropertyBit = 8
        Case Else: RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
        End Select
        Dim As LongInt ParameterId = Schema27Number(RowIndex, 2)
        If Schema27Value(RowIndex, 1) <> "symbol" OrElse ParameterId < 1 OrElse ParameterId > UBound(SeenProperties) OrElse _
           (SeenProperties(ParameterId) And PropertyBit) <> 0 Then
            FailureText = "original formal has invalid or duplicate mode receipts": Return 0
        End If
        SeenProperties(ParameterId) Or= CByte(PropertyBit)
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

' Original parser parameters precede canonical G/H signature merging. Their
' explicit receipts survive even when a generated name cannot produce DCL.
' formal-span-kind supplies independent membership of the written grammar;
' compiler-created receivers do not have it and cannot become findings.
Sub RunParameterModeChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled("FBL-API-002", "api") = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: parameter modes require complete compiler declarations for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "formal-passing-modes"), 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: original formal passing-mode receipts are unavailable for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    If Schema27Count("S") > EMPTY_BODY_STATEMENT_LIMIT Then
        RecordAnalysisFailure "fb-linter: formal-mode identity limit exceeded for " + RootPath: Exit Sub
    End If
    Dim As FormalSpanFinding Pending()
    Dim As String Messages(), SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    ReDim Pending(0 To Schema27Count("S")): ReDim Messages(0 To Schema27Count("S"))
    Dim As LongInt WorkLeft = FormalSpanWorkBudget(), ByteCount
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer PendingCount, FileCount, SourcesReady
    Dim As String FailureText
    If UniqueFormalModeReceipts(WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As LongInt AliasLinks(), CanonicalModes()
    Dim As Integer HasBody()
    ReDim AliasLinks(0 To Schema27Count("S"))
    ReDim CanonicalModes(0 To Schema27Count("S"))
    ReDim HasBody(0 To Schema27Count("S"))
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 5) = "canonical-symbol" Then
            Dim As LongInt OriginalId = Schema27Number(RowIndex, 2), ReplacementId = Schema27Number(RowIndex, 4)
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse Schema27Value(RowIndex, 3) <> "symbol" OrElse _
               OriginalId < 1 OrElse OriginalId > UBound(AliasLinks) OrElse ReplacementId < 1 OrElse ReplacementId > UBound(AliasLinks) Then
                FailureText = "formal-mode canonical identity is invalid": Exit Do
            End If
            AliasLinks(OriginalId) = ReplacementId
        End If
        If WorkLeft < 0 Then FailureText = "formal-mode alias budget exceeded": Exit Do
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
        If ParameterId < 1 OrElse ParameterId > UBound(CanonicalModes) OrElse ModeValue = 0 OrElse WorkLeft < 0 Then
            FailureText = "formal-mode canonical slot is invalid": Exit Do
        End If
        If CanonicalModes(ParameterId) <> 0 AndAlso CanonicalModes(ParameterId) <> ModeValue Then
            FailureText = "formal-mode canonical slots disagree": Exit Do
        End If
        CanonicalModes(ParameterId) = ModeValue
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("P")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        Dim As LongInt ProcedureId = NamedFormalCanonicalId(Schema27Number(RowIndex, 1), AliasLinks(), WorkLeft)
        If ProcedureId < 1 OrElse ProcedureId > UBound(HasBody) OrElse WorkLeft < 0 Then
            FailureText = "formal-mode body ownership is invalid": Exit Do
        End If
        HasBody(ProcedureId) = -1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("S")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "formal-mode identity budget exceeded": Exit Do
        Dim As String IdentityText = Schema27Value(RowIndex, 1)
        Dim As LongInt KindRow = Schema27Find("K", "symbol", IdentityText, "formal-span-kind")
        Dim As LongInt ModeRow = Schema27Find("K", "symbol", IdentityText, "formal-accepted-mode")
        Dim As LongInt WrittenRow = Schema27Find("K", "symbol", IdentityText, "formal-written-mode")
        Dim As LongInt DeclarationRow = Schema27Find("K", "symbol", IdentityText, "formal-declaration")
        Dim As LongInt RoleRow = Schema27Find("K", "symbol", IdentityText, "formal-role")
        If KindRow > 0 OrElse ModeRow > 0 OrElse WrittenRow > 0 OrElse DeclarationRow > 0 OrElse RoleRow > 0 Then
            If KindRow = 0 OrElse ModeRow = 0 OrElse WrittenRow = 0 OrElse DeclarationRow = 0 OrElse RoleRow = 0 Then
                FailureText = "formal lacks complete original passing-mode receipts": Exit Do
            End If
            Dim As LongInt AcceptedMode, WrittenMode, DeclarationId
            Dim As String ModeText = Schema27Value(ModeRow, 4), WrittenText = Schema27Value(WrittenRow, 4)
            Dim As String DeclarationText = Schema27Value(DeclarationRow, 4), RoleText = Schema27Value(RoleRow, 4)
            Dim As LongInt OwnerRow = Schema27Subject("symbol", Schema27Value(RowIndex, 11))
            If FblintParseSemanticInteger(ModeText, AcceptedMode) = 0 OrElse _
               FblintParseSemanticInteger(WrittenText, WrittenMode) = 0 OrElse _
               FblintParseSemanticInteger(DeclarationText, DeclarationId) = 0 OrElse DeclarationId < 0 OrElse _
               DeclarationText <> LTrim(Str(DeclarationId)) OrElse AcceptedMode < 1 OrElse AcceptedMode > 4 OrElse _
               WrittenMode < 0 OrElse WrittenMode > 2 OrElse (WrittenMode > 0 AndAlso AcceptedMode <> WrittenMode) OrElse _
               (RoleText <> "prototype" AndAlso RoleText <> "definition") OrElse _
               Schema27Number(RowIndex, 3) <> FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM OrElse _
               Schema27Number(OwnerRow, 3) <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then
                FailureText = "formal-mode receipt or original procedure owner is invalid": Exit Do
            End If
            Dim As LongInt CanonicalId = NamedFormalCanonicalId(Schema27Number(RowIndex, 1), AliasLinks(), WorkLeft)
            Dim As LongInt OwnerId = NamedFormalCanonicalId(Schema27Number(RowIndex, 11), AliasLinks(), WorkLeft)
            If CanonicalId < 1 OrElse CanonicalId > UBound(CanonicalModes) OrElse OwnerId < 1 OrElse OwnerId > UBound(HasBody) OrElse _
               WorkLeft < 0 OrElse CanonicalModes(CanonicalId) <> AcceptedMode OrElse (RoleText = "definition" AndAlso HasBody(OwnerId) = 0) Then
                FailureText = "original formal mode disagrees with the accepted signature/body": Exit Do
            End If
            Dim As LongInt OccurrenceRow = Schema27Find("DCL", DeclarationText)
            If DeclarationId > 0 Then
                If OccurrenceRow = 0 OrElse Schema27Value(OccurrenceRow, 2) <> IdentityText OrElse _
                   Schema27Value(OccurrenceRow, 3) <> "parameter-" + RoleText OrElse _
                   Schema27Rows(OccurrenceRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then
                    FailureText = "formal-mode occurrence disagrees with original declaration": Exit Do
                End If
            ElseIf Schema27Value(KindRow, 4) <> "generated" Then
                FailureText = "physical formal lacks an original declaration": Exit Do
            End If
            ' A descriptor rejects either explicit word. Ellipses, anonymous
            ' callback signatures and prototypes are not scalar/ref body policy.
            If RoleText = "definition" AndAlso WrittenMode = 0 AndAlso AcceptedMode <= 2 Then
                If SourcesReady = 0 Then
                    DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
                    If Len(FailureText) Then Exit Do
                    SourcesReady = -1
                End If
                Dim As LongInt LocationRow = Schema27Find("LOC", "declaration", DeclarationText, "range")
                Dim As LongInt OriginRow = Schema27Find("MR", "symbol", IdentityText, "formal-name")
                Dim As LongInt ExpansionId = Schema27Number(OriginRow, 3)
                Dim As String NameText = Schema27Value(Schema27Find("K", "symbol", IdentityText, "declaration-name"), 4)
                If Len(NameText) = 0 Then FailureText = "definition formal lacks its original name": Exit Do
                Pending(PendingCount).NameText = UCase(NameText)
                If ExpansionId > 0 Then
                    If Schema27Value(Schema27Find("CAP", LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal)), "macro-reference-origins"), 3) <> "available" Then
                        FailureText = "formal-mode macro origins are unavailable": Exit Do
                    End If
                    LocationRow = 0
                    If DeniedApiMacroSite(ExpansionId, LocationRow, Pending(PendingCount).NameText, WorkLeft, FailureText, -1) = 0 Then Exit Do
                ElseIf DeclarationId = 0 Then
                    FailureText = "generated formal lacks its observed invocation": Exit Do
                End If
                If DeniedNameAtLocation(LocationRow, PendingCount, Pending(), SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                Messages(PendingCount) = "Original parameter " + NameText + " omits a passing modifier; the compiler accepts " + _
                    IIf(AcceptedMode = 1, "BYVAL", "BYREF") + ". State that mode explicitly where compatibility permits; no ABI change is proposed."
                PendingCount += 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount > 0 AndAlso PendingCount > WorkLeft \ _
       (CLngInt(FindingHashMaximumBucketCount) + PendingCount) Then
        RecordAnalysisFailure "fb-linter: formal-mode publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Slot As Integer = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            "FBL-API-002", Messages(Slot), "api"
    Next Slot
End Sub

#EndIf
' end of fb_linter_parameter_modes.bi
