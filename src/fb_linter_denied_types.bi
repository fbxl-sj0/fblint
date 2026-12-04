' Project: fb-linter configured type policy
' File: fb_linter_denied_types.bi
' Purpose: Review compiler-bound uses of configured named and primitive types.
' Responsibilities: Exact qualified identity, alias separation and source proof.
' This file intentionally does NOT guess primitive keyword occurrences, expand
' aliases to their underlying types, or rewrite a project's type choices.
#Ifndef FB_LINTER_DENIED_TYPES_BI
#Define FB_LINTER_DENIED_TYPES_BI
#Include Once "fb_linter_denied_api.bi"
#Include Once "fb_linter_primitive_type_inputs.bi"

Const DENIED_TYPE_SITE_LIMIT As LongInt = 30000

Private Function DeniedTypeQualifiedName(ByVal SymbolId As LongInt, ByRef QualifiedName As String, _
    ByRef WorkLeft As LongInt) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        ' Compiler classes: ENUM=9, UDT=10, TYPEDEF=13. A typedef is its own
        ' configured identity, not every other spelling of its destination.
        If .ClassId <> 9 AndAlso .ClassId <> 10 AndAlso .ClassId <> CONTRACT_SYMBOL_TYPEDEF Then Return 0
        QualifiedName = UCase(.NameText)
        If DeniedApiPath(QualifiedName) = 0 Then Return 0
        Dim As String OwnerName
        If .OwnerId > 0 Then
            If AncestorQualifiedName(.OwnerId, OwnerName, WorkLeft, -1) = 0 Then
                WorkLeft = -1: Return 0
            End If
            If Len(OwnerName) Then QualifiedName = UCase(OwnerName) + "." + QualifiedName
        End If
    End With
    Return -1
End Function

Private Function DeniedTypeMessage(ByRef Entry As DeniedApiEntry) As String
    Dim As String MessageText = "Use of configured forbidden type '" + Entry.PathText + "'."
    If Len(Entry.ReasonText) Then MessageText += " " + Entry.ReasonText
    If Len(Entry.ReplacementText) Then MessageText += " Review replacement: " + Entry.ReplacementText + "."
    Return MessageText
End Function

Sub RunDisallowedTypeChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-API-030"
    If Len(Options.DisallowedTypes) = 0 OrElse Options.SemanticAnalysis = 0 OrElse _
       RuleIsEnabled(RuleId, "api") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: configured type policy requires complete compiler facts for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If ExpressionReceiptCapability(ModuleOrdinal, "macro-reference-origins") = 0 Then
            RecordAnalysisFailure "fb-linter: configured type policy requires macro references for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As DeniedApiEntry Entries()
    ReDim Entries(0 To 15)
    Dim As Integer EntryCount = 0
    Dim As String FailureText
    If DeniedApiEntries(Options.DisallowedTypes, RuleId, Entries(), EntryCount, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: configured types " + FailureText: Exit Sub
    End If
    Dim As LongInt WorkLeft = DENIED_API_WORK_LIMIT, PolicyBySymbol()
    ReDim PolicyBySymbol(0 To UBound(ContractSymbols))
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "configured type identity budget exceeded": Exit For
        Dim As String QualifiedName
        If DeniedTypeQualifiedName(SymbolId, QualifiedName, WorkLeft) = 0 Then
            If WorkLeft < 0 Then FailureText = "configured type ownership is unavailable": Exit For
            Continue For
        End If
        For Index As Integer = 0 To EntryCount - 1
            WorkLeft -= Len(QualifiedName) + Len(Entries(Index).PathText)
            If Entries(Index).PathText = QualifiedName Then
                PolicyBySymbol(SymbolId) = Index + 1: Entries(Index).FoundSymbol = -1
            End If
        Next Index
        If WorkLeft < 0 Then FailureText = "configured type identity budget exceeded": Exit For
    Next SymbolId
    Dim As String PrimitivePolicies()
    ReDim PrimitivePolicies(0 To EntryCount)
    Dim As Integer NeedsPrimitives = 0
    For Index As Integer = 0 To EntryCount - 1
        If Len(FailureText) Then Exit For
        If Entries(Index).FoundSymbol = 0 Then
            PrimitivePolicies(Index) = PrimitiveTypePolicyName(Entries(Index).PathText)
            If Len(PrimitivePolicies(Index)) Then
                Entries(Index).FoundSymbol = -1: NeedsPrimitives = -1
            End If
        End If
        If Entries(Index).FoundSymbol = 0 AndAlso Entries(Index).AllowInvalid = 0 Then
            FailureText = "configured named type is not declared: " + Entries(Index).PathText: Exit For
        End If
    Next Index
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount = 0
    Dim As Integer FileCount = 0, PendingCount = 0
    Dim As PrimitiveTypeInput PrimitiveInputs()
    Dim As LongInt PrimitiveCount = 0
    ReDim PrimitiveInputs(0 To 31)
    If NeedsPrimitives AndAlso Len(FailureText) = 0 Then PrimitiveTypeRead PrimitiveInputs(), PrimitiveCount, WorkLeft, FailureText
    Dim As FormalSpanFinding Pending()
    Dim As Integer PendingPolicies()
    ReDim Pending(0 To 31): ReDim PendingPolicies(0 To 31)
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    Dim As LongInt BindingOrdinal = 0
    For Pass As Integer = 0 To 1
        Dim As String TagText = IIf(Pass = 0, "B", "MR")
        Dim As LongInt RowIndex = Schema27First(TagText)
        Do While RowIndex > 0 AndAlso Len(FailureText) = 0
            WorkLeft -= 1
            If WorkLeft < 0 Then FailureText = "configured type reference budget exceeded": Exit Do
            Dim As LongInt SymbolId = 0, ExpansionId = 0, LocationRow = 0
            If Pass = 0 Then
                BindingOrdinal += 1
                If Schema27Value(RowIndex, 2) = "reference" Then SymbolId = Schema27Number(RowIndex, 1)
            ElseIf Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(Schema27Value(RowIndex, 4), 10) = "reference-" Then
                SymbolId = Schema27Number(RowIndex, 2): ExpansionId = Schema27Number(RowIndex, 3)
            End If
            If SymbolId > 0 Then
                If SymbolId > UBound(PolicyBySymbol) Then FailureText = "configured type reference identity is invalid": Exit Do
                Dim As LongInt CanonicalId = ContractSymbols(SymbolId).CanonicalId
                If CanonicalId < 1 OrElse CanonicalId > UBound(PolicyBySymbol) Then
                    FailureText = "configured type canonical identity is invalid": Exit Do
                End If
                Dim As Integer PolicyIndex = CInt(PolicyBySymbol(CanonicalId)) - 1
                If PolicyIndex >= 0 Then
                    If PendingCount >= DENIED_TYPE_SITE_LIMIT Then FailureText = "configured type site limit exceeded": Exit Do
                    If PendingCount > UBound(Pending) Then
                        ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
                        ReDim Preserve PendingPolicies(0 To UBound(Pending))
                    End If
                    Dim As String NameText = UCase(ContractSymbols(CanonicalId).NameText)
                    If Pass = 0 Then
                        ExpansionId = Schema27Number(Schema27Find("MR", "binding", LTrim(Str(BindingOrdinal)), "name"), 3)
                        LocationRow = Schema27Find("LOC", "binding", LTrim(Str(BindingOrdinal)), "range")
                    End If
                    If ExpansionId > 0 Then
                        If DeniedApiMacroSite(ExpansionId, LocationRow, NameText, WorkLeft, FailureText, -1) = 0 Then Exit Do
                    End If
                    Pending(PendingCount).NameText = NameText
                    If DeniedNameAtLocation(LocationRow, PendingCount, Pending(), SourceBytes(), VerifiedFiles(), _
                        FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                    PendingPolicies(PendingCount) = PolicyIndex
                    PendingCount += 1
                End If
            End If
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
    Next Pass
    For InputIndex As LongInt = 0 To PrimitiveCount - 1
        If Len(FailureText) Then Exit For
        For PolicyIndex As Integer = 0 To EntryCount - 1
            WorkLeft -= 1
            If WorkLeft < 0 Then FailureText = "primitive type policy budget exceeded": Exit For
            If PrimitivePolicies(PolicyIndex) <> PrimitiveInputs(InputIndex).PolicyName Then Continue For
            If PendingCount >= DENIED_TYPE_SITE_LIMIT Then FailureText = "configured type site limit exceeded": Exit For
            If PendingCount > UBound(Pending) Then
                ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
                ReDim Preserve PendingPolicies(0 To UBound(Pending))
            End If
            Dim As LongInt LocationRow = PrimitiveInputs(InputIndex).LocationRow
            Dim As String NameText = PrimitiveInputs(InputIndex).WrittenName
            If PrimitiveInputs(InputIndex).MacroId > 0 Then
                If DeniedApiMacroSite(PrimitiveInputs(InputIndex).MacroId, LocationRow, NameText, WorkLeft, FailureText, -1) = 0 Then Exit For
            End If
            Pending(PendingCount).NameText = NameText
            If DeniedNameAtLocation(LocationRow, PendingCount, Pending(), SourceBytes(), VerifiedFiles(), _
                FileCount, WorkLeft, FailureText) = 0 Then Exit For
            PendingPolicies(PendingCount) = PolicyIndex: PendingCount += 1
        Next PolicyIndex
    Next InputIndex
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As Integer = 0 To PendingCount - 1
        Dim As String MessageText = DeniedTypeMessage(Entries(PendingPolicies(Slot)))
        If PlanFindingPublication(Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, RuleId, MessageText) = 0 Then Exit For
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: configured type publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As Integer = 0 To PendingCount - 1
        Dim As String MessageText = DeniedTypeMessage(Entries(PendingPolicies(Slot)))
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, RuleId, MessageText, "api"
    Next Slot
End Sub

#EndIf
' end of fb_linter_denied_types.bi
