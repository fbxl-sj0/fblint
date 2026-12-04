' Project: fb-linter
' File: fb_linter_native_redeclarations.bi
' Purpose: Review the parser's original accepted declaration-repeat decisions.
' Responsibilities: Canonical identity, contract refinements and macro policy.
' This file intentionally does NOT normalize signatures or remove declarations.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_NATIVE_REDECLARATIONS_BI
#Define FB_LINTER_NATIVE_REDECLARATIONS_BI

Sub RunNativeRedeclarationChecks(ByRef RootPath As String)
    If (Options.Profile <> "style" AndAlso SelectedRuleCount = 0) OrElse _
       RuleIsEnabled("FBL-DECL-030", "decl") = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse Schema27Count("M") <> 1 OrElse ContractFactsComplete = 0 Then
        If Options.RequireSemantic OrElse SelectedRuleCount > 0 Then _
            RecordAnalysisFailure "fb-linter: accepted redeclaration observations unavailable for " + RootPath
        Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "declaration-repetition-inputs"), 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: declaration repetition inputs unavailable for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = ORIGINAL_NAME_WORK_LIMIT, ByteCount
    Dim As Integer FileCount, PendingCount
    Dim As String FailureText, SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Aliases(Any), PreviousRows(Any), PreviousMacros(Any)
    ReDim Aliases(0 To UBound(ContractSymbols)): ReDim PreviousRows(0 To UBound(ContractSymbols))
    ReDim PreviousMacros(0 To UBound(ContractSymbols))
    Dim As FormalSpanFinding Pending(Any)
    Dim As String Messages(Any)
    ReDim Pending(0 To 63): ReDim Messages(0 To 63)
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "redeclaration alias budget exceeded": Exit Do
        If Schema27Value(RowIndex, 5) = "canonical-symbol" Then _
            Aliases(Schema27Number(RowIndex, 2)) = Schema27Number(RowIndex, 4)
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "redeclaration work budget exceeded": Exit Do
        Dim As String RoleText = Schema27Value(RowIndex, 3)
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(RoleText, 20) = "redeclaration-input:" Then
            Dim As LongInt SymbolId = NamedFormalCanonicalId(Schema27Number(RowIndex, 2), Aliases(), WorkLeft)
            Dim As String Payload = Schema27Value(RowIndex, 4)
            Dim As String StatementId = FblintTsvField(Payload, 0), KindText = FblintTsvField(Payload, 1)
            Dim As String Repeated = FblintTsvField(Payload, 2), SourceId = FblintTsvField(Payload, 3)
            Dim As LongInt StatementRow = Schema27Find("ST", StatementId), SourceRow = Schema27Find("SRC", SourceId)
            Dim As LongInt OriginRow = Schema27Find("MR", "symbol", Schema27Value(RowIndex, 2), RoleText)
            Dim As LongInt MacroId = Schema27Number(OriginRow, 3)
            If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) OrElse StatementRow = 0 OrElse SourceRow = 0 OrElse _
               Schema27Value(StatementRow, 5) <> SourceId OrElse Schema27Value(Schema27Find("STE", StatementId), 3) <> "parsed" OrElse _
               FblintTsvField(Payload, 4) <> "" OrElse (Repeated <> "0" AndAlso Repeated <> "1") Then
                FailureText = "accepted redeclaration identity or statement is unavailable": Exit Do
            End If
            Select Case KindText
            Case "extern"
                If ContractSymbols(SymbolId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR Then FailureText = "extern repeat identity is invalid"
            Case "typedef"
                If ContractSymbols(SymbolId).ClassId <> CONTRACT_SYMBOL_TYPEDEF Then FailureText = "type-alias repeat identity is invalid"
            Case "prototype"
                If ContractSymbols(SymbolId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then FailureText = "prototype repeat identity is invalid"
            Case Else: FailureText = "unknown accepted redeclaration kind"
            End Select
            If Len(FailureText) Then Exit Do
            If Repeated = "1" AndAlso PreviousRows(SymbolId) = 0 Then
                FailureText = "repeated declaration lacks its preceding accepted occurrence": Exit Do
            End If
            ' A false repetition receipt records a first declaration or an
            ' accepted contract refinement, such as filling unknown array bounds.
            ' Neither the final symbol nor a textual signature can recover that.
            If Repeated = "1" AndAlso (Options.RedundantDeclarationsIgnoreMacros = 0 OrElse _
               (MacroId <= 0 AndAlso PreviousMacros(SymbolId) = 0)) Then
                PendingCount += 1
                If PendingCount > UBound(Pending) Then
                    ReDim Preserve Pending(0 To (UBound(Pending) * 2) + 1)
                    ReDim Preserve Messages(0 To UBound(Pending))
                End If
                Dim As LongInt LocationRow = Schema27Find("LOC", "source-context", SourceId, RoleText)
                Pending(PendingCount).NameText = ContractSymbols(SymbolId).NameText
                If MacroId > 0 Then
                    If DeniedApiMacroSite(MacroId, LocationRow, Pending(PendingCount).NameText, WorkLeft, FailureText) = 0 Then Exit Do
                End If
                If LocationRow = 0 OrElse DeniedNameAtLocation(LocationRow, PendingCount, Pending(), SourceBytes(), _
                    VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then
                    If Len(FailureText) = 0 Then FailureText = "accepted redeclaration source receipt is unavailable"
                    Exit Do
                End If
                Dim As LongInt PreviousRow = PreviousRows(SymbolId)
                Dim As String PreviousRole = Schema27Value(PreviousRow, 3)
                Dim As String PreviousPayload = Schema27Value(PreviousRow, 4)
                Dim As LongInt PreviousLocation = Schema27Find("LOC", "source-context", FblintTsvField(PreviousPayload, 3), PreviousRole)
                Dim As FormalSpanFinding PreviousSite(0 To 0)
                PreviousSite(0).NameText = ContractSymbols(SymbolId).NameText
                If PreviousMacros(SymbolId) > 0 Then
                    If DeniedApiMacroSite(PreviousMacros(SymbolId), PreviousLocation, PreviousSite(0).NameText, WorkLeft, FailureText) = 0 Then Exit Do
                End If
                If PreviousLocation = 0 OrElse DeniedNameAtLocation(PreviousLocation, 0, PreviousSite(), SourceBytes(), _
                    VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then
                    If Len(FailureText) = 0 Then FailureText = "preceding redeclaration source receipt is unavailable"
                    Exit Do
                End If
                Messages(PendingCount) = "Compiler accepted a redundant " + KindText + " declaration of '" + _
                    ContractSymbols(SymbolId).NameText + "', previously declared at " + PreviousSite(0).Path + ":" + _
                    LTrim(Str(PreviousSite(0).LineNumber)) + "; review the redundant declaration, not an automatic removal."
            End If
            PreviousRows(SymbolId) = RowIndex: PreviousMacros(SymbolId) = IIf(MacroId > 0, MacroId, 0)
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
    Else
        ContractSourceSuppressionCount = 0
        ReDim ContractSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
        ReDim ContractSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
        For Index As Integer = 1 To PendingCount
            ContractReportAt RootPath, Pending(Index).Path, Pending(Index).LineNumber, _
                Pending(Index).ColumnNumber - 1, "FBL-DECL-030", "decl", Messages(Index)
        Next Index
        ContractSourceSuppressionCount = 0
        Erase ContractSuppressionSources: Erase ContractSourceSuppressions
    End If
End Sub

#EndIf
' end of fb_linter_native_redeclarations.bi
