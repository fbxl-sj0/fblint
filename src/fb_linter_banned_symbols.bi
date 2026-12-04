' Project: fb-linter configured symbol policy
' File: fb_linter_banned_symbols.bi
' Purpose: Review actual compiler-bound uses of project-banned API symbols.
' Responsibilities: Full declaration ownership, policy specificity and source proof.
' This file intentionally does NOT resolve names from source, expand typedefs,
' infer indirect callees or claim that a suggested replacement is equivalent.
#Ifndef FB_LINTER_BANNED_SYMBOLS_BI
#Define FB_LINTER_BANNED_SYMBOLS_BI
#Include Once "fb_linter_denied_api.bi"

' A pass owns its arrays for one synchronous accepted-model epoch. The reader
' and symbol table are not shared with another root while this pass is active.
Const BANNED_SYMBOL_WORK_LIMIT As LongInt = 32000000
Const BANNED_SYMBOL_SITE_LIMIT As LongInt = 100000

' -------------------------------------------------------------------------
' Native declaration identity, including namespaces and enum-owned constants
' -------------------------------------------------------------------------

Private Function BannedSymbolQualifiedName(ByVal SymbolId As LongInt, ByRef QualifiedName As String, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    Dim As LongInt OwnerId, Visits
    With ContractSymbols(SymbolId)
        Select Case .ClassId
        Case FBLINT_SEMANTIC_SYMBOL_CLASS_PROC, FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD, 1, 2, 8, 9, 10, CONTRACT_SYMBOL_TYPEDEF
            QualifiedName = UCase(.NameText): OwnerId = .OwnerId
            If .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then
                Select Case .ProcedureKind
                Case "procedure-pointer": Return 0
                Case "constructor": QualifiedName = "CONSTRUCTOR"
                Case "destructor": QualifiedName = "DESTRUCTOR"
                Case "operator": QualifiedName = "OPERATOR." + UCase(.OperatorText)
                End Select
            End If
        Case Else: Return 0
        End Select
    End With
    If DeniedApiPath(QualifiedName) = 0 Then Return 0
    Do While OwnerId > 0
        WorkLeft -= 1: Visits += 1
        If WorkLeft < 0 OrElse OwnerId > UBound(ContractSymbols) OrElse Visits > UBound(ContractSymbols) Then
            FailureText = "banned API declaration ownership is invalid or cyclic": Return 0
        End If
        Dim As String PartText
        With ContractSymbols(OwnerId)
            Select Case .ClassId
            Case 8, 9, FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT, FBLINT_SEMANTIC_SYMBOL_CLASS_CLASS
                PartText = UCase(.NameText)
            Case FBLINT_SEMANTIC_SYMBOL_CLASS_PROC
                ' A local has no externally addressable qualified API path.
                ' In particular a namespace ban must not diagnose the local
                ' implementation variables of a procedure declared there.
                Return 0
            Case 15
                ' Anonymous lexical scopes do not introduce a qualified name.
            Case Else
                FailureText = "banned API declaration has an unsupported owner": Return 0
            End Select
            OwnerId = .OwnerId
        End With
        If Len(PartText) Then QualifiedName = PartText + "." + QualifiedName
        If Len(QualifiedName) > DENIED_API_MAX_CHARS Then
            FailureText = "banned API qualified name exceeds its bound": Return 0
        End If
    Loop
    Return -1
End Function

Private Function BannedSymbolEntries(ByRef BaseText As String, ByRef ExtensionText As String, _
    Entries() As DeniedApiEntry, ByRef EntryCount As Integer, ByRef FailureText As String) As Integer
    Dim As String RuleId = "FBL-API-043"
    If DeniedApiEntries(BaseText, RuleId, Entries(), EntryCount, FailureText) = 0 Then Return 0
    Dim As DeniedApiEntry Extension()
    ReDim Extension(0 To 15)
    Dim As Integer ExtensionCount
    If DeniedApiEntries(ExtensionText, RuleId, Extension(), ExtensionCount, FailureText) = 0 Then Return 0
    For Index As Integer = 0 To ExtensionCount - 1
        Dim As Integer Target = 0
        Do While Target < EntryCount
            If Entries(Target).PathText = Extension(Index).PathText Then Exit Do
            Target += 1
        Loop
        If Target = EntryCount Then
            If EntryCount >= DENIED_API_MAX_ENTRIES Then FailureText = "combined banned API policy exceeds 128 entries": Return 0
            If EntryCount > UBound(Entries) Then ReDim Preserve Entries(0 To (UBound(Entries) + 1) * 2 - 1)
            EntryCount += 1
        End If
        ' The extension is a project override by exact key, not a second ban
        ' that would emit a duplicate diagnostic with an obsolete reason.
        Entries(Target) = Extension(Index)
    Next Index
    Return -1
End Function

Private Function BannedSymbolMessage(ByRef Entry As DeniedApiEntry) As String
    Dim As String MessageText = "Use of project-banned API '" + Entry.PathText + "'."
    If Len(Entry.ReasonText) Then MessageText += " " + Entry.ReasonText
    If Len(Entry.ReplacementText) Then MessageText += " Review replacement: " + Entry.ReplacementText + "."
    Return MessageText
End Function

' -------------------------------------------------------------------------
' Exact symbols, namespace descendants and longest applicable project policy
' -------------------------------------------------------------------------

Sub RunBannedSymbolChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-API-043"
    If (Len(Options.BannedApis) = 0 AndAlso Len(Options.ExtendedBannedApis) = 0) OrElse _
       Options.SemanticAnalysis = 0 OrElse RuleIsEnabled(RuleId, "api") = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: banned API policy requires complete compiler ownership for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If ExpressionReceiptCapability(ModuleOrdinal, "macro-reference-origins") = 0 Then
            RecordAnalysisFailure "fb-linter: banned API policy requires macro-reference-origins for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As DeniedApiEntry Entries()
    ReDim Entries(0 To 15)
    Dim As Integer EntryCount
    Dim As String FailureText
    If BannedSymbolEntries(Options.BannedApis, Options.ExtendedBannedApis, Entries(), EntryCount, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: banned API configuration " + FailureText: Exit Sub
    End If
    If EntryCount = 0 Then Exit Sub
    Dim As LongInt WorkLeft = BANNED_SYMBOL_WORK_LIMIT, ByteCount
    Dim As LongInt Aliases(), PolicyBySymbol()
    Dim As String Names()
    Dim As UByte NamespacePolicies()
    ReDim Aliases(0 To UBound(ContractSymbols))
    ReDim PolicyBySymbol(0 To UBound(ContractSymbols))
    ReDim Names(0 To UBound(ContractSymbols))
    ReDim NamespacePolicies(0 To EntryCount - 1)
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "banned API canonical identity budget exceeded": Exit Do
        If Schema27Value(RowIndex, 5) = "canonical-symbol" Then
            Aliases(Schema27Number(RowIndex, 2)) = Schema27Number(RowIndex, 4)
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        If Len(FailureText) Then Exit For
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "banned API name budget exceeded": Exit For
        If BannedSymbolQualifiedName(SymbolId, Names(SymbolId), WorkLeft, FailureText) = 0 Then
            Names(SymbolId) = ""
            If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "banned API name ownership is unavailable"
            Continue For
        End If
        For PolicyIndex As Integer = 0 To EntryCount - 1
            WorkLeft -= Len(Names(SymbolId)) + Len(Entries(PolicyIndex).PathText)
            If WorkLeft < 0 Then FailureText = "banned API policy budget exceeded": Exit For
            If Names(SymbolId) = Entries(PolicyIndex).PathText Then
                If ContractSymbols(SymbolId).ClassId = 8 Then NamespacePolicies(PolicyIndex) = 1
            End If
        Next PolicyIndex
    Next SymbolId
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        If Len(FailureText) Then Exit For
        If Len(Names(SymbolId)) = 0 Then Continue For
        Dim As Integer BestLength
        For PolicyIndex As Integer = 0 To EntryCount - 1
            WorkLeft -= Len(Names(SymbolId)) + Len(Entries(PolicyIndex).PathText)
            If WorkLeft < 0 Then FailureText = "banned API selection budget exceeded": Exit For
            Dim As Integer PathLength = Len(Entries(PolicyIndex).PathText), Matched
            If Names(SymbolId) = Entries(PolicyIndex).PathText Then
                Matched = -1
            ElseIf NamespacePolicies(PolicyIndex) Then
                Matched = Left(Names(SymbolId), PathLength + 1) = Entries(PolicyIndex).PathText + "."
            End If
            If Matched AndAlso PathLength > BestLength Then
                PolicyBySymbol(SymbolId) = PolicyIndex + 1: BestLength = PathLength
            End If
        Next PolicyIndex
    Next SymbolId
    ' A project policy can name APIs from optional or target-specific libraries.
    ' Their absence in this translation unit is normal, not a declaration error.
    ' A declared namespace bans its descendants; other paths remain exact.
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    Dim As LongInt PendingCount
    Dim As FormalSpanFinding Pending()
    Dim As Integer PendingPolicies()
    ReDim Pending(0 To 31): ReDim PendingPolicies(0 To 31)
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText
    Dim As LongInt BindingOrdinal, CallOrdinal
    For Pass As Integer = 0 To 2
        Dim As String TagText
        Select Case Pass
        Case 0: TagText = "B"
        Case 1: TagText = "MR"
        Case 2: TagText = "I"
        End Select
        RowIndex = Schema27First(TagText)
        Do While RowIndex > 0 AndAlso Len(FailureText) = 0
            WorkLeft -= 1
            If WorkLeft < 0 Then FailureText = "banned API reference budget exceeded": Exit Do
            Dim As LongInt SymbolId, ExpansionId, LocationRow
            Dim As String CoordinateText
            If Pass = 0 Then
                BindingOrdinal += 1
                If Schema27Value(RowIndex, 2) = "reference" Then SymbolId = Schema27Number(RowIndex, 1)
            ElseIf Pass = 1 Then
                Dim As String KindText = Schema27Value(RowIndex, 4)
                If Schema27Value(RowIndex, 1) = "symbol" AndAlso _
                   (Left(KindText, 10) = "reference-" OrElse Left(KindText, 13) = "construction-") Then
                    SymbolId = Schema27Number(RowIndex, 2): ExpansionId = Schema27Number(RowIndex, 3)
                End If
            Else
                CallOrdinal += 1
                If InStr(Schema27Value(RowIndex, 4), "constructor") Then SymbolId = Schema27Number(RowIndex, 2)
            End If
            If SymbolId > 0 Then
                SymbolId = DeniedApiCanonical(SymbolId, Aliases(), WorkLeft)
                If SymbolId = 0 Then FailureText = "banned API reference identity is unavailable": Exit Do
                Dim As Integer PolicyIndex = CInt(PolicyBySymbol(SymbolId)) - 1
                If PolicyIndex >= 0 Then
                    If PendingCount >= BANNED_SYMBOL_SITE_LIMIT Then FailureText = "banned API site limit exceeded": Exit Do
                    If PendingCount > UBound(Pending) Then
                        ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
                        ReDim Preserve PendingPolicies(0 To UBound(Pending))
                    End If
                    Dim As String NameText = UCase(ContractSymbols(SymbolId).NameText)
                    If Pass = 0 Then
                        ExpansionId = Schema27Number(Schema27Find("MR", "binding", LTrim(Str(BindingOrdinal)), "name"), 3)
                        LocationRow = Schema27Find("LOC", "binding", LTrim(Str(BindingOrdinal)), "range")
                    ElseIf Pass = 2 Then
                        Dim As String TargetText = Schema27Value(RowIndex, 2), OrdinalText = LTrim(Str(CallOrdinal))
                        If ExpressionReceiptCapability(Schema27Rows(RowIndex).ModuleOrdinal, "implicit-call-coordinates") = 0 Then
                            FailureText = "banned API constructor coordinates are unavailable": Exit Do
                        End If
                        Dim As LongInt CoordinateRow = Schema27Find("K", "symbol", TargetText, "implicit-call-coordinate-" + OrdinalText)
                        Dim As LongInt OriginRow = Schema27Find("K", "symbol", TargetText, "implicit-call-origin-" + OrdinalText)
                        If CoordinateRow = 0 OrElse OriginRow = 0 Then FailureText = "banned API constructor receipt is missing": Exit Do
                        CoordinateText = Schema27Value(CoordinateRow, 4)
                        Dim As String OriginText = Schema27Value(OriginRow, 4)
                        If FblintParseSemanticInteger(OriginText, ExpansionId) = 0 Then
                            FailureText = "banned API constructor origin is invalid": Exit Do
                        End If
                    End If
                    If ExpansionId > 0 Then
                        If DeniedApiMacroSite(ExpansionId, LocationRow, NameText, WorkLeft, FailureText, -1) = 0 Then Exit Do
                    End If
                    If Pass = 2 AndAlso ExpansionId = 0 Then
                        If DeniedApiConstructionSite(CoordinateText, Pending(PendingCount), Files(), SourceBytes(), _
                            FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                    Else
                        Pending(PendingCount).NameText = NameText
                        If DeniedNameAtLocation(LocationRow, PendingCount, Pending(), SourceBytes(), Files(), _
                            FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                    End If
                    PendingPolicies(PendingCount) = PolicyIndex: PendingCount += 1
                End If
            End If
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
    Next Pass
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        Dim As String MessageText = BannedSymbolMessage(Entries(PendingPolicies(Slot)))
        If PlanFindingPublication(Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, RuleId, MessageText) = 0 Then Exit For
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: banned API publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        Dim As String MessageText = BannedSymbolMessage(Entries(PendingPolicies(Slot)))
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, RuleId, MessageText, "api"
    Next Slot
End Sub

#EndIf
' end of fb_linter_banned_symbols.bi
