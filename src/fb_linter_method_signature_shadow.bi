' Project: fb-linter method interface policies
' File: fb_linter_method_signature_shadow.bi
' Purpose: Review changed inherited virtual interfaces from native declarations.
' Responsibilities: Written overload choices, native ancestry and fresh source sites.
' This file intentionally does NOT guess override intent or rewrite declarations.
#Ifndef FB_LINTER_METHOD_SIGNATURE_SHADOW_BI
#Define FB_LINTER_METHOD_SIGNATURE_SHADOW_BI

Const METHOD_SHADOW_WORK_LIMIT As LongInt = 32000000
Const METHOD_SHADOW_OVERLOAD_PREFIX As String = "procedure-header-written-overload:"

Private Function MethodShadowHeaders(Headers() As ProcedureTypeInput, ByRef HeaderCount As LongInt, _
    WrittenOverload() As UByte, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If IndexProcedureTypes(Headers(), HeaderCount) = 0 Then FailureText = "method header inputs are incomplete": Return 0
    Dim As Long HeaderSlots()
    Dim As UByte Marked()
    ReDim HeaderSlots(0 To Schema27RowCount), Marked(0 To HeaderCount), WrittenOverload(0 To HeaderCount)
    For Slot As LongInt = 1 To HeaderCount
        HeaderSlots(Headers(Slot).StatementRow) = CLng(Slot)
    Next Slot
    Dim As LongInt RowIndex = Schema27First("K"), SeenCount
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        If Left(KeyText, Len(METHOD_SHADOW_OVERLOAD_PREFIX)) = METHOD_SHADOW_OVERLOAD_PREFIX Then
            Dim As LongInt StatementId
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse _
               DeclarationInputInteger(Mid(KeyText, Len(METHOD_SHADOW_OVERLOAD_PREFIX) + 1), StatementId) = 0 Then
                FailureText = "written overload header identity is malformed": Return 0
            End If
            Dim As LongInt StatementRow = Schema27Find("ST", LTrim(Str(StatementId)))
            Dim As LongInt Slot = HeaderSlots(StatementRow)
            If StatementRow = 0 OrElse Slot = 0 OrElse Marked(Slot) OrElse _
               Schema27Value(RowIndex, 2) <> Schema27Value(Headers(Slot).PropertyRow, 2) OrElse _
               Schema27Rows(RowIndex).ModuleOrdinal <> Schema27Rows(StatementRow).ModuleOrdinal OrElse _
               Schema20Flag(Schema27Value(RowIndex, 4)) = 0 Then
                FailureText = "written overload observation disagrees with its native header": Return 0
            End If
            Marked(Slot) = 1: SeenCount += 1
            WrittenOverload(Slot) = (Schema27Value(RowIndex, 4) = "1")
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If SeenCount <> HeaderCount Then FailureText = "written overload header coverage is incomplete": Return 0
    Return WorkLeft >= 0
End Function

Private Function MethodShadowAncestor(ByVal ProcedureId As LongInt, Heads() As LongInt, Links() As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As LongInt
    Dim As LongInt TypeId = ContractSymbols(ProcedureId).OwnerId
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If HierarchyDowncastType(TypeId, FailureText) = 0 Then Return 0
        Dim As LongInt NextId = ContractSymbols(TypeId).BaseTypeId
        If NextId = 0 Then Return 0
        If NextId = TypeId Then FailureText = "method ancestry is cyclic": Return 0
        TypeId = NextId
        If HierarchyDowncastType(TypeId, FailureText) = 0 Then Return 0
        Dim As LongInt BaseId = Heads(TypeId)
        Do While BaseId > 0
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            With ContractSymbols(BaseId)
                If (.ProcedureAttributes And FBLINT_SEMANTIC_PROC_ATTRIB_VIRTUAL) AndAlso _
                   .VisibilityText <> "private" AndAlso .ProcedureKind = ContractSymbols(ProcedureId).ProcedureKind AndAlso _
                   UCase(.NameText) = UCase(ContractSymbols(ProcedureId).NameText) Then Return BaseId
            End With
            BaseId = Links(BaseId)
        Loop
    Next Depth
    FailureText = "method ancestry depth exceeded": Return 0
End Function

Sub RunMethodSignatureShadowChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled("FBL-API-051", "api") = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: method interfaces require complete native contracts for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String Features(0 To 2) = {"procedure-typing-inputs", "written-procedure-overload-inputs", "statement-opening-tokens"}
        For Slot As Integer = 0 To UBound(Features)
            If ExpressionReceiptCapability(ModuleOrdinal, Features(Slot)) = 0 Then
                RecordAnalysisFailure "fb-linter: method interfaces require " + Features(Slot) + " for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    Dim As ProcedureTypeInput Headers()
    Dim As UByte WrittenOverload()
    Dim As LongInt HeaderCount, WorkLeft = METHOD_SHADOW_WORK_LIMIT, ByteCount
    Dim As String FailureText, SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT), KeywordNames(Any)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If MethodShadowHeaders(Headers(), HeaderCount, WrittenOverload(), WorkLeft, FailureText) = 0 OrElse _
       DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 OrElse _
       EmptyBodyKeywordNames(KeywordNames()) = 0 Then
        If Len(FailureText) = 0 Then FailureText = "method declaration source inputs are incomplete"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    WorkLeft += ByteCount * 8
    Dim As LongInt Heads(), Links()
    ReDim Heads(0 To UBound(ContractSymbols)), Links(0 To UBound(ContractSymbols))
    For ProcedureId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        With ContractSymbols(ProcedureId)
            If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
               (.ProcedureAttributes And FBLINT_SEMANTIC_PROC_ATTRIB_METHOD) = 0 OrElse _
               .OwnerId < 1 OrElse .OwnerId > UBound(Heads) Then Continue For
            Links(ProcedureId) = Heads(.OwnerId): Heads(.OwnerId) = ProcedureId
        End With
    Next ProcedureId
    Dim As FormalSpanFinding Pending(Any)
    Dim As String Messages(Any)
    Dim As Integer PendingCount
    ReDim Pending(0 To 31), Messages(0 To 31)
    For Slot As LongInt = 1 To HeaderCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        With Headers(Slot)
            If .RoleText <> "prototype" OrElse .IsExported OrElse _
               Schema20Choice(.KindText, "|sub|function|property|") = 0 Then Continue For
            Dim As LongInt ProcedureId = Schema27Number(.PropertyRow, 2)
            If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then FailureText = "method declaration identity is unavailable": Exit For
            If ContractSymbols(ProcedureId).OriginText <> "source" OrElse _
               (ContractSymbols(ProcedureId).ProcedureAttributes And FBLINT_SEMANTIC_PROC_ATTRIB_METHOD) = 0 Then Continue For
            ' Resolved overrides, including optional/default changes, retain
            ' their existing API-014 owner. This policy reviews new overloads.
            If ContractSymbols(ProcedureId).OverrideId > 0 OrElse WrittenOverload(Slot) Then Continue For
            Dim As LongInt BaseId = MethodShadowAncestor(ProcedureId, Heads(), Links(), WorkLeft, FailureText)
            Dim As String MessageText
            If BaseId > 0 Then MessageText = "Derived method " + ContractSymbols(ProcedureId).NameText + " introduces a different interface alongside an inherited virtual member without a written Overload declaration. Review override or deliberate overload intent."
            If Len(FailureText) OrElse WorkLeft < 0 Then Exit For
            If Len(MessageText) = 0 Then Continue For
            If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2): ReDim Preserve Messages(0 To UBound(Pending))
            Dim As LongInt OriginRow = Schema27Find("MR", "statement", Schema27Value(.StatementRow, 1), "start"), LocationRow
            If OriginRow > 0 Then
                If DeniedApiMacroSite(Schema27Number(OriginRow, 3), LocationRow, Pending(PendingCount).NameText, WorkLeft, FailureText) = 0 OrElse _
                   DeniedNameAtLocation(LocationRow, PendingCount, Pending(), SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
            Else
                LocationRow = ParsedKeywordLocation(.StatementRow, FailureText)
                Dim As LongInt TokenId = Schema27Number(.StatementRow, 9)
                If TokenId < 1 OrElse TokenId > UBound(KeywordNames) Then FailureText = "method opening keyword is unavailable": Exit For
                If Len(KeywordNames(TokenId)) = 0 Then FailureText = "method opening keyword is unavailable": Exit For
                If LegacyKeywordAtLocation(LocationRow, KeywordNames(TokenId), Pending(PendingCount), SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
            End If
            Messages(PendingCount) = MessageText: PendingCount += 1
        End With
    Next Slot
    If WorkLeft < 0 OrElse Len(FailureText) Then
        If Len(FailureText) = 0 Then FailureText = "method interface work budget exceeded"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    BeginFindingPublicationPlan WorkLeft
    For Slot As Integer = 0 To PendingCount - 1
        If PlanFindingPublication(Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            "FBL-API-051", Messages(Slot)) = 0 Then Exit For
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: method interface publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As Integer = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            "FBL-API-051", Messages(Slot), "api"
    Next Slot
End Sub

#EndIf
' end of fb_linter_method_signature_shadow.bi
