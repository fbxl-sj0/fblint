' Project: fb-linter configured builtin policy
' File: fb_linter_builtin_policy.bi
' Purpose: Review compiler-selected uses of project-disallowed builtin forms.
' Responsibilities: Closed native observations, real identities and physical sites.
' This file intentionally does NOT guess calls from text, ban Python names by
' default, infer execution, follow pointer aliases or rewrite builtin calls.
#Ifndef FB_LINTER_BUILTIN_POLICY_BI
#Define FB_LINTER_BUILTIN_POLICY_BI
#Include Once "fb_linter_denied_api.bi"

' One synchronous accepted-model epoch owns all arrays. No state is retained
' across roots and no source parser or global points-to cache is introduced.
Const BUILTIN_POLICY_WORK_LIMIT As LongInt = 64000000
Const BUILTIN_POLICY_SITE_LIMIT As LongInt = 100000
Const BUILTIN_POLICY_EVENT_LIMIT As LongInt = 1000000

' -------------------------------------------------------------------------
' Explicit native-name policy, with no copied Python default blacklist
' -------------------------------------------------------------------------

Function ParseBadBuiltinList(ByRef OptionName As String, ByRef ValueText As String) As String
    Dim As String Normalized = ParseDeniedApiList(OptionName, ValueText), FailureText, RuleId = "configuration"
    Dim As DeniedApiEntry Entries()
    ReDim Entries(0 To 15)
    Dim As Integer Count
    If DeniedApiEntries(Normalized, RuleId, Entries(), Count, FailureText) = 0 Then
        ' Fatal CLI validation must reach the user. FB-LINTER: DISABLE-NEXT-LINE FBL012
        Print "fb-linter: "; OptionName; " "; FailureText: End 2
    End If
    For Index As Integer = 0 To Count - 1
        If InStr(Entries(Index).PathText, ".") Then
            ' Builtins are selected by native leaf identity, not a user API path.
            ' FB-LINTER: DISABLE-NEXT-LINE FBL012
            Print "fb-linter: "; OptionName; " requires unqualified native builtin names": End 2
        End If
    Next Index
    Return Normalized
End Function

Private Function BuiltinPolicyNumber(ByRef Text As String, ByVal Minimum As LongInt, _
    ByRef Value As LongInt, ByVal SignedValue As Integer = 0) As Integer
    If Schema20Decimal(Text, SignedValue) = 0 Then Return 0
    If SignedValue Then
        If FblintParseSemanticSignedInteger(Text, Value) = 0 Then Return 0
    Else
        If FblintParseSemanticInteger(Text, Value) = 0 Then Return 0
    End If
    If Value < Minimum OrElse Value > 2147483647 Then Return 0
    Return Text = LTrim(Str(Value))
End Function

Private Function BuiltinPolicyMessage(ByRef Entry As DeniedApiEntry) As String
    Dim As String MessageText = "Use of configured disallowed builtin '" + Entry.PathText + "'."
    If Len(Entry.ReasonText) Then MessageText += " " + Entry.ReasonText
    If Len(Entry.ReplacementText) Then MessageText += " Review replacement: " + Entry.ReplacementText + "."
    Return MessageText + " No automatic replacement."
End Function

' -------------------------------------------------------------------------
' Original B/MR identities, never an enclosing call's inherited location
' -------------------------------------------------------------------------

Private Function BuiltinPolicyReference(ByVal SymbolId As LongInt, ByVal Reference As LongInt, _
    ByVal ModuleOrdinal As LongInt, BindingRows() As LongInt, Seen() As UByte, ByRef LocationRow As LongInt, _
    ByRef NameText As String, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt ReferenceRow, ExpansionId
    Dim As String SymbolText = LTrim(Str(SymbolId))
    If Reference > 0 Then
        If Reference > UBound(BindingRows) Then FailureText = "builtin source binding is unavailable": Return 0
        ReferenceRow = BindingRows(Reference)
        If Schema27Value(ReferenceRow, 1) <> SymbolText OrElse Schema27Value(ReferenceRow, 2) <> "reference" Then
            FailureText = "builtin source binding selects a different symbol": Return 0
        End If
        Dim As String ReferenceText = LTrim(Str(Reference))
        LocationRow = Schema27Find("LOC", "binding", ReferenceText, "range")
        ExpansionId = Schema27Number(Schema27Find("MR", "binding", ReferenceText, "name"), 3)
    ElseIf Reference < 0 Then
        ReferenceRow = Schema27Find("MR", "symbol", SymbolText, "reference-" + LTrim(Str(-Reference)))
        ExpansionId = Schema27Number(ReferenceRow, 3)
        If ExpansionId < 1 Then FailureText = "builtin macro reference is unavailable": Return 0
    Else
        FailureText = "builtin source identity is zero": Return 0
    End If
    If ReferenceRow = 0 OrElse Schema27Rows(ReferenceRow).ModuleOrdinal <> ModuleOrdinal Then
        FailureText = "builtin source reference crosses modules": Return 0
    End If
    If Seen(ReferenceRow) Then FailureText = "builtin source reference is observed twice": Return 0
    Seen(ReferenceRow) = 1
    NameText = UCase(ContractSymbols(SymbolId).NameText)
    If ExpansionId > 0 Then
        If DeniedApiMacroSite(ExpansionId, LocationRow, NameText, WorkLeft, FailureText, -1) = 0 Then Return 0
    End If
    Return -1
End Function

Sub RunBuiltinPolicyChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-BUILTIN-001"
    If Len(Options.BadBuiltins) = 0 OrElse Options.SemanticAnalysis = 0 OrElse _
       RuleIsEnabled(RuleId, "builtin-policy") = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: builtin policy requires complete compiler ownership for " + RootPath: Exit Sub
    End If
    Dim As LongInt ModuleCount = Schema27Count("M")
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        If ExpressionReceiptCapability(ModuleOrdinal, "counted-builtin-function-uses") = 0 Then
            RecordAnalysisFailure "fb-linter: builtin policy requires counted-builtin-function-uses for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As DeniedApiEntry Entries()
    ReDim Entries(0 To 15)
    Dim As Integer EntryCount
    Dim As String FailureText
    If DeniedApiEntries(Options.BadBuiltins, RuleId, Entries(), EntryCount, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: builtin policy configuration " + FailureText: Exit Sub
    End If
    If EntryCount = 0 Then Exit Sub
    Dim As LongInt WorkLeft = BUILTIN_POLICY_WORK_LIMIT, ByteCount
    Dim As LongInt Closed(), Observed(), Policies(), BindingRows()
    Dim As UByte Seen()
    ReDim Closed(0 To ModuleCount), Observed(0 To ModuleCount)
    ReDim Policies(0 To UBound(ContractSymbols))
    ReDim BindingRows(0 To Schema27Count("B"))
    ReDim Seen(0 To Schema27RowCount)
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        Closed(ModuleOrdinal) = -1
    Next ModuleOrdinal
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "builtin policy identity budget exceeded": Exit For
        With ContractSymbols(SymbolId)
            If .OriginText <> "runtime" AndAlso .OriginText <> "compiler" Then Continue For
            Dim As String NativeName = UCase(.NameText)
            For Index As Integer = 0 To EntryCount - 1
                WorkLeft -= Len(NativeName) + Len(Entries(Index).PathText)
                If NativeName = Entries(Index).PathText Then Policies(SymbolId) = Index + 1
            Next Index
        End With
    Next SymbolId
    Dim As LongInt RowIndex = Schema27First("B"), BindingOrdinal
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "builtin policy binding index budget exceeded": Exit Do
        BindingOrdinal += 1: BindingRows(BindingOrdinal) = RowIndex
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    Dim As LongInt PendingCount
    Dim As FormalSpanFinding Pending()
    Dim As Integer PendingPolicies()
    ReDim Pending(0 To 31): ReDim PendingPolicies(0 To 31)
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText
    Const CountPrefix As String = "builtin-function-use-count:"
    Const UsePrefix As String = "builtin-function-use:"
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "builtin policy observation budget exceeded": Exit Do
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        Dim As Integer IsCount = Left(KeyText, Len(CountPrefix)) = CountPrefix
        Dim As Integer IsUse = Left(KeyText, Len(UsePrefix)) = UsePrefix
        If IsCount OrElse IsUse Then
            Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
            Dim As LongInt OwnerRow = Schema27Find("S", Schema27Value(RowIndex, 2))
            If ModuleOrdinal < 1 OrElse ModuleOrdinal > ModuleCount OrElse Schema27Value(RowIndex, 1) <> "symbol" OrElse _
               Schema27Rows(RowIndex).AliasIndex <> 0 OrElse Schema27Number(OwnerRow, 3) <> 8 OrElse _
               Schema27Number(OwnerRow, 11) <> 0 OrElse Schema27Rows(OwnerRow).ModuleOrdinal <> ModuleOrdinal Then
                FailureText = "builtin observation has no unique module-global owner": Exit Do
            End If
            Dim As String Payload = Schema27Value(RowIndex, 4), ModuleText = LTrim(Str(ModuleOrdinal))
            If IsCount Then
                If Mid(KeyText, Len(CountPrefix) + 1) <> ModuleText OrElse Closed(ModuleOrdinal) >= 0 OrElse _
                   BuiltinPolicyNumber(Payload, 0, Closed(ModuleOrdinal)) = 0 OrElse Closed(ModuleOrdinal) > BUILTIN_POLICY_EVENT_LIMIT Then
                    FailureText = "builtin observation closure is invalid": Exit Do
                End If
            Else
                Dim As String Prefix = UsePrefix + ModuleText + ":"
                Dim As LongInt Ordinal, SymbolId, Reference
                Dim As String OrdinalText = Mid(KeyText, Len(Prefix) + 1)
                If Left(KeyText, Len(Prefix)) <> Prefix OrElse BuiltinPolicyNumber(OrdinalText, 1, Ordinal) = 0 OrElse _
                   Ordinal <> Observed(ModuleOrdinal) + 1 OrElse Ordinal > BUILTIN_POLICY_EVENT_LIMIT OrElse FblintTsvFieldCount(Payload) <> 3 Then
                    FailureText = "builtin observation sequence is incomplete or invalid": Exit Do
                End If
                Observed(ModuleOrdinal) = Ordinal
                Dim As String KindText = FblintTsvField(Payload, 0), SymbolText = FblintTsvField(Payload, 1)
                Dim As String ReferenceText = FblintTsvField(Payload, 2)
                If BuiltinPolicyNumber(SymbolText, 1, SymbolId) = 0 OrElse SymbolId > UBound(Policies) OrElse _
                   BuiltinPolicyNumber(ReferenceText, -2147483647, Reference, -1) = 0 OrElse Reference = 0 Then
                    FailureText = "builtin observation identity is invalid": Exit Do
                End If
                Dim As LongInt SymbolRow = Schema27Find("T", SymbolText)
                Dim As String SymbolKind = Schema27Value(SymbolRow, 3), OriginText = Schema27Value(SymbolRow, 18)
                If (KindText = "intrinsic" AndAlso SymbolKind = "keyword" AndAlso OriginText = "compiler") OrElse _
                   (KindText = "runtime" AndAlso SymbolKind = "procedure" AndAlso OriginText = "runtime") Then
                    Dim As LongInt LocationRow
                    Dim As String NameText
                    If BuiltinPolicyReference(SymbolId, Reference, ModuleOrdinal, BindingRows(), Seen(), _
                        LocationRow, NameText, WorkLeft, FailureText) = 0 Then Exit Do
                    Dim As Integer PolicyIndex = CInt(Policies(SymbolId)) - 1
                    If PolicyIndex >= 0 Then
                        If PendingCount >= BUILTIN_POLICY_SITE_LIMIT Then FailureText = "builtin policy site limit exceeded": Exit Do
                        If PendingCount > UBound(Pending) Then
                            ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
                            ReDim Preserve PendingPolicies(0 To UBound(Pending))
                        End If
                        Pending(PendingCount).NameText = NameText
                        If DeniedNameAtLocation(LocationRow, PendingCount, Pending(), SourceBytes(), Files(), _
                            FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                        PendingPolicies(PendingCount) = PolicyIndex: PendingCount += 1
                    End If
                Else
                    FailureText = "builtin observation disagrees with selected compiler identity": Exit Do
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) = 0 Then
        For ModuleOrdinal As LongInt = 1 To ModuleCount
            If Closed(ModuleOrdinal) <> Observed(ModuleOrdinal) Then
                FailureText = "builtin observation coverage is incomplete: module " + LTrim(Str(ModuleOrdinal)) + _
                    " expected " + LTrim(Str(Closed(ModuleOrdinal))) + " observed " + LTrim(Str(Observed(ModuleOrdinal)))
                Exit For
            End If
        Next ModuleOrdinal
    End If
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        Dim As String MessageText = BuiltinPolicyMessage(Entries(PendingPolicies(Slot)))
        If PlanFindingPublication(Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, RuleId, MessageText) = 0 Then Exit For
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: builtin publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        Dim As String MessageText = BuiltinPolicyMessage(Entries(PendingPolicies(Slot)))
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, RuleId, MessageText, "builtin-policy"
    Next Slot
End Sub

#EndIf
' end of fb_linter_builtin_policy.bi
