' Project: fb-linter nominal API deprecation
' File: fb_linter_deprecated_types.bi
' Purpose: Review deprecated UDT references, including accepted typedef spellings.
' Responsibilities: Nominal identity, alias proof, fresh physical sites and bounds.
' This file intentionally does NOT compare layouts, inherit deprecation or rewrite types.
#Ifndef FB_LINTER_DEPRECATED_TYPES_BI
#Define FB_LINTER_DEPRECATED_TYPES_BI
#Include Once "fb_linter_denied_types.bi"
#Include Once "fb_linter_type_alias_inputs.bi"

Const DEPRECATED_TYPE_WORK_LIMIT As LongInt = 64000000
Const DEPRECATED_TYPE_SITE_LIMIT As LongInt = 100000
Const DEPRECATED_TYPE_SCRATCH_LIMIT As LongInt = 128 * 1024 * 1024

Private Function DeprecatedTypePolicies(ByRef ValueText As String, Entries() As DeniedApiEntry, _
    ByRef EntryCount As Integer, ByRef FailureText As String) As Integer
    Dim As String RuleId = "FBL-API-053"
    If DeniedApiEntries(ValueText, RuleId, Entries(), EntryCount, FailureText) = 0 Then Return 0
    For Slot As Integer = 0 To EntryCount - 1
        If Entries(Slot).AllowInvalid Then
            FailureText = "deprecated types use type|reason|replacement; unknown APIs are already allowed": Return 0
        End If
    Next Slot
    Return -1
End Function

Function ParseDeprecatedTypes(ByRef OptionName As String, ByRef ValueText As String) As String
    Dim As DeniedApiEntry Entries(Any)
    ReDim Entries(0 To 15)
    Dim As Integer EntryCount
    Dim As String FailureText, Result
    If DeprecatedTypePolicies(ValueText, Entries(), EntryCount, FailureText) = 0 Then
        ' fblint: disable-next-line FBL012 reason: user-facing configuration validation follows existing API policy diagnostics
        Print "fb-linter: "; OptionName; " "; FailureText
        End 2
    End If
    For Slot As Integer = 0 To EntryCount - 1
        If Slot > 0 Then Result += ";"
        With Entries(Slot)
            Result += .PathText
            If Len(.ReasonText) OrElse Len(.ReplacementText) Then Result += "|" + .ReasonText + "|" + .ReplacementText
        End With
    Next Slot
    Return Result
End Function

' Canonical merging and typedef selection are distinct operations. Accepted
' typedefs keep their own ID; their subtype identifies the actual nominal UDT.
' A pointer typedef still names that UDT. Callback signatures, enums, scalars,
' members of a containing UDT and base classes are not typedef destinations.
Private Function DeprecatedTypeNominal(ByVal SymbolId As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As LongInt
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then
            FailureText = "deprecated type identity is unavailable or exceeds its budget": Return 0
        End If
        Dim As LongInt CanonicalId = ContractSymbols(SymbolId).CanonicalId
        If CanonicalId < 1 OrElse CanonicalId > UBound(ContractSymbols) Then
            FailureText = "deprecated type canonical identity is unavailable": Return 0
        End If
        SymbolId = CanonicalId
        With ContractSymbols(SymbolId)
            If .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT Then Return SymbolId
            If .ClassId <> CONTRACT_SYMBOL_TYPEDEF Then Return 0
            Dim As LongInt TypeRow = Schema27Find("T", LTrim(Str(SymbolId)))
            Dim As LongInt OriginalRow = Schema27Find("S", LTrim(Str(SymbolId)))
            If TypeRow = 0 OrElse OriginalRow = 0 Then FailureText = "deprecated type alias snapshot is incomplete": Return 0
            Dim As LongInt OriginalTarget = Schema27Number(OriginalRow, 5), SelectedTarget = .SubTypeId
            If OriginalTarget = 0 AndAlso SelectedTarget = 0 Then Return 0
            If OriginalTarget < 1 OrElse OriginalTarget > UBound(ContractSymbols) OrElse _
               SelectedTarget < 1 OrElse SelectedTarget > UBound(ContractSymbols) Then
                FailureText = "deprecated type alias destination is unavailable": Return 0
            End If
            If ContractSymbols(OriginalTarget).CanonicalId <> ContractSymbols(SelectedTarget).CanonicalId Then
                FailureText = "deprecated type alias observations disagree": Return 0
            End If
            SelectedTarget = ContractSymbols(SelectedTarget).CanonicalId
            If SelectedTarget = SymbolId Then FailureText = "deprecated type alias destination is cyclic": Return 0
            SymbolId = SelectedTarget
        End With
    Next Depth
    FailureText = "deprecated type alias depth exceeded": Return 0
End Function

Private Function DeprecatedTypeMessage(ByRef Entry As DeniedApiEntry, ByVal UsedId As LongInt, _
    ByVal NominalId As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As String
    Dim As String MessageText = "Use of configured deprecated nominal type '" + Entry.PathText + "'."
    If UsedId <> NominalId Then
        Dim As String AliasName
        If DeniedTypeQualifiedName(UsedId, AliasName, WorkLeft) = 0 Then
            FailureText = "deprecated type alias name is unavailable": Return ""
        End If
        MessageText += " The compiler resolves typedef '" + AliasName + "' to that type."
    End If
    If Len(Entry.ReasonText) Then MessageText += " " + Entry.ReasonText
    If Len(Entry.ReplacementText) Then MessageText += " Review replacement: " + Entry.ReplacementText + "."
    Return MessageText + " No automatic rewrite."
End Function

Sub RunDeprecatedTypeChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse Len(Options.DeprecatedTypes) = 0 OrElse _
       RuleIsEnabled("FBL-API-053", "api") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: deprecated types require complete compiler facts for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String Features(0 To 2) = {"macro-reference-origins", "selected-type-alias-inputs", "type-alias-declaration-sites"}
        For Slot As Integer = 0 To UBound(Features)
            If ExpressionReceiptCapability(ModuleOrdinal, Features(Slot)) = 0 Then
                RecordAnalysisFailure "fb-linter: deprecated types require " + Features(Slot) + " for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    Dim As DeniedApiEntry Entries(Any)
    ReDim Entries(0 To 15)
    Dim As Integer EntryCount
    Dim As String FailureText
    If DeprecatedTypePolicies(Options.DeprecatedTypes, Entries(), EntryCount, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: deprecated types " + FailureText: Exit Sub
    End If
    If EntryCount = 0 Then Exit Sub
    Dim As LongInt WorkLeft = DEPRECATED_TYPE_WORK_LIMIT, ByteCount
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    WorkLeft += ByteCount * 8
    Dim As SelectedTypeAliasInput AliasInputs()
    Dim As LongInt AliasCount
    If IndexSelectedTypeAliasInputs(AliasInputs(), AliasCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As LongInt IndexBytes = (CLngInt(UBound(ContractSymbols)) + 1) * 2 * SizeOf(Long)
    If IndexBytes > DEPRECATED_TYPE_SCRATCH_LIMIT Then
        RecordAnalysisFailure "fb-linter: deprecated type indexes exceed scratch limit for " + RootPath: Exit Sub
    End If
    Dim As Long NominalIds(), PolicyBySymbol()
    ReDim NominalIds(0 To UBound(ContractSymbols)), PolicyBySymbol(0 To UBound(ContractSymbols))
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        Dim As LongInt ClassId = ContractSymbols(SymbolId).ClassId
        If ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT AndAlso ClassId <> CONTRACT_SYMBOL_TYPEDEF AndAlso _
           ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_ENUM Then Continue For
        If ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_ENUM Then NominalIds(SymbolId) = CLng(DeprecatedTypeNominal(SymbolId, WorkLeft, FailureText))
        Dim As String QualifiedName
        If DeniedTypeQualifiedName(SymbolId, QualifiedName, WorkLeft) = 0 Then
            If WorkLeft < 0 Then FailureText = "deprecated type qualified identity is unavailable": Exit For
            Continue For
        End If
        For Slot As Integer = 0 To EntryCount - 1
            WorkLeft -= Len(QualifiedName) + Len(Entries(Slot).PathText) + 1
            If WorkLeft < 0 Then Exit For
            If QualifiedName <> Entries(Slot).PathText Then Continue For
            If ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT Then
                FailureText = "deprecated type selector must name a nominal UDT: " + QualifiedName: Exit For
            End If
            PolicyBySymbol(SymbolId) = Slot + 1
        Next Slot
    Next SymbolId
    ' Validate selected aliases even when their retained T snapshot is absent.
    ' The independent alias inventory must not become an unknown quiet use.
    For Slot As LongInt = 1 To AliasCount
        If Len(FailureText) OrElse WorkLeft < 0 Then Exit For
        Dim As LongInt AliasId = Schema27Number(AliasInputs(Slot).AliasRow, 1)
        If AliasId < 1 OrElse AliasId > UBound(NominalIds) OrElse ContractSymbols(AliasId).ClassId <> CONTRACT_SYMBOL_TYPEDEF Then
            FailureText = "deprecated type selected alias is unavailable": Exit For
        End If
        DeprecatedTypeNominal AliasId, WorkLeft, FailureText
    Next Slot
    Dim As FormalSpanFinding Pending(Any)
    Dim As String Messages(Any)
    Dim As LongInt PendingCount, BindingOrdinal, PendingBytes
    ReDim Pending(0 To 31), Messages(0 To 31)
    For Pass As Integer = 0 To 1
        Dim As LongInt RowIndex = Schema27First(IIf(Pass = 0, "B", "MR"))
        Do While RowIndex > 0 AndAlso Len(FailureText) = 0
            WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
            Dim As LongInt SymbolId, ExpansionId, LocationRow
            If Pass = 0 Then
                BindingOrdinal += 1
                If Schema27Value(RowIndex, 2) = "reference" Then SymbolId = Schema27Number(RowIndex, 1)
            ElseIf Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(Schema27Value(RowIndex, 4), 10) = "reference-" Then
                SymbolId = Schema27Number(RowIndex, 2): ExpansionId = Schema27Number(RowIndex, 3)
            End If
            If SymbolId > 0 Then
                If SymbolId > UBound(NominalIds) Then FailureText = "deprecated type reference is unavailable": Exit Do
                SymbolId = ContractSymbols(SymbolId).CanonicalId
                If SymbolId < 1 OrElse SymbolId > UBound(NominalIds) Then FailureText = "deprecated type reference canonical identity is unavailable": Exit Do
                Dim As LongInt NominalId = NominalIds(SymbolId)
                If NominalId > 0 AndAlso PolicyBySymbol(NominalId) > 0 Then
                    If PendingCount >= DEPRECATED_TYPE_SITE_LIMIT Then FailureText = "deprecated type finding limit exceeded": Exit Do
                    If PendingCount > UBound(Pending) Then
                        ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
                        ReDim Preserve Messages(0 To UBound(Pending))
                    End If
                    Dim As String NameText = ContractSymbols(SymbolId).NameText
                    If Pass = 0 Then
                        ExpansionId = Schema27Number(Schema27Find("MR", "binding", LTrim(Str(BindingOrdinal)), "name"), 3)
                        LocationRow = Schema27Find("LOC", "binding", LTrim(Str(BindingOrdinal)), "range")
                    End If
                    If ExpansionId > 0 Then
                        If DeniedApiMacroSite(ExpansionId, LocationRow, NameText, WorkLeft, FailureText, -1) = 0 Then Exit Do
                    End If
                    Pending(PendingCount).NameText = NameText
                    If DeniedNameAtLocation(LocationRow, PendingCount, Pending(), SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                    Messages(PendingCount) = DeprecatedTypeMessage(Entries(PolicyBySymbol(NominalId) - 1), SymbolId, NominalId, WorkLeft, FailureText)
                    ' A short policy can match many sites. Charge retained text
                    ' independently of the finding count before accumulating it.
                    PendingBytes += Len(Pending(PendingCount).Path) + Len(Pending(PendingCount).NameText) + _
                        Len(Messages(PendingCount)) + SizeOf(FormalSpanFinding) + SizeOf(String)
                    WorkLeft -= Len(Messages(PendingCount))
                    If PendingBytes > DEPRECATED_TYPE_SCRATCH_LIMIT - IndexBytes Then
                        FailureText = "deprecated type finding storage exceeds its scratch limit": Exit Do
                    End If
                    PendingCount += 1
                End If
            End If
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
    Next Pass
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "deprecated type work budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        If PlanFindingPublication(Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, "FBL-API-053", Messages(Slot)) = 0 Then Exit For
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: deprecated type publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, "FBL-API-053", Messages(Slot), "api"
    Next Slot
End Sub

#EndIf
' end of fb_linter_deprecated_types.bi
