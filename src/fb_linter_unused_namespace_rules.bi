' Project: fb-linter namespace import lifetime proof
' File: fb_linter_unused_namespace_rules.bi
' Purpose: Diagnose USING operands that supplied no applied native lookup candidates.
' Responsibilities: Complete import proof, current source sites and atomic publication.
' This file intentionally does NOT guess name use or remove imports automatically.
#Ifndef FB_LINTER_UNUSED_NAMESPACE_RULES_BI
#Define FB_LINTER_UNUSED_NAMESPACE_RULES_BI
#Include Once "fb_linter_namespace_visibility_inputs.bi"

Const UNUSED_NAMESPACE_SITE_LIMIT As LongInt = 100000
Type UnusedNamespaceFinding
    Site As FormalSpanFinding
    MessageText As String
End Type

' Header-level imports may deliberately expose names to an including module.
' A procedure or SCOPE inside that same header has a local lifetime and is not
' an export. Native lexical owners and statement parents decide that boundary.
Private Function UnusedNamespaceHeaderExport(ByRef ImportInput As UnusedNamespaceUsing) As Integer
    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(ImportInput.SourceRow, 3))
    Dim As String FilePath = Schema27Value(FileRow, 2)
    Dim As Integer IsHeader = (Schema27Number(ImportInput.SourceRow, 2) > 0 OrElse _
        HeaderPathHasExtension(FilePath, Options.GlobalImportHeaderExtensions))
    If IsHeader = 0 Then Return 0
    Dim As String Payload = Schema27Value(ImportInput.PropertyRow, 4)
    Dim As LongInt LexicalId
    If AssignmentInputDecimal(FblintTsvField(Payload, 3), 1, LexicalId) = 0 Then Return 0
    Dim As LongInt LexicalRow = Schema27Find("S", LTrim(Str(LexicalId)))
    Dim As LongInt LexicalClass = Schema27Number(LexicalRow, 3)
    ' Native namespace, struct and class owners expose imports to consumers.
    If LexicalClass = UNUSED_NAMESPACE_RAW_NAMESPACE OrElse LexicalClass = 10 OrElse LexicalClass = 11 Then Return -1
    Return Schema27Number(ImportInput.StatementRow, 2) = 0 AndAlso Schema27Number(ImportInput.StatementRow, 3) = 0
End Function

Private Function UnusedNamespaceQualifiedName(ByVal NamespaceId As LongInt, ByRef NameText As String, _
    ByRef WorkLeft As LongInt) As Integer
    NameText = ""
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If NamespaceId = 0 Then Return Len(NameText) > 0
        Dim As LongInt SymbolRow = Schema27Find("S", LTrim(Str(NamespaceId)))
        If SymbolRow = 0 OrElse Schema27Number(SymbolRow, 3) <> 8 Then Return 0
        Dim As String PartText = Schema27Value(SymbolRow, 2)
        If Len(PartText) Then
            If Len(NameText) Then NameText = PartText + "." + NameText Else NameText = PartText
        End If
        If Len(NameText) > DENIED_API_MAX_CHARS Then Return 0
        NamespaceId = Schema27Number(SymbolRow, 11)
    Next Depth
    Return 0
End Function

Private Function UnusedNamespaceStage(ByRef ImportInput As UnusedNamespaceUsing, ByRef Pending As UnusedNamespaceFinding, _
    SourceBytes() As String, VerifiedFiles() As LongInt, ByVal FileCount As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As String Payload = Schema27Value(ImportInput.PropertyRow, 4), ExpectedName, ActualText
    Dim As LongInt LocationRow
    If FblintTsvField(Payload, 8) = "written" Then
        Dim As LongInt BindingId
        If AssignmentInputDecimal(FblintTsvField(Payload, 7), 1, BindingId) = 0 Then Return 0
        LocationRow = Schema27Find("LOC", "binding", LTrim(Str(BindingId)), "range")
        ExpectedName = UCase(Schema27Value(Schema27Find("S", LTrim(Str(ImportInput.NamespaceId))), 2))
    Else
        Dim As String StatementId = Schema27Value(ImportInput.StatementRow, 1)
        LocationRow = Schema27Find("LOC", "statement", StatementId, "opening-token")
        Dim As LongInt MacroId = Schema27Number(Schema27Find("MR", "statement", StatementId, "start"), 3)
        If MacroId > 0 Then
            If DeniedApiMacroSite(MacroId, LocationRow, ExpectedName, WorkLeft, FailureText, -1) = 0 Then Return 0
        Else
            ExpectedName = "USING"
        End If
    End If
    If UnusedRoundingLocation(LocationRow, Pending.Site, ActualText, SourceBytes(), VerifiedFiles(), _
        FileCount, WorkLeft, FailureText) = 0 Then Return 0
    If UCase(ActualText) <> ExpectedName Then
        FailureText = "unused USING source bytes disagree with the native binding or invocation": Return 0
    End If
    Dim As String QualifiedName
    If UnusedNamespaceQualifiedName(ImportInput.NamespaceId, QualifiedName, WorkLeft) = 0 Then Return 0
    Pending.MessageText = "USING namespace '" + QualifiedName + "' is unused in this compilation unit; review whether it is needed."
    Return -1
End Function

' -------------------------------------------------------------------------
' Per-root policy, source freshness and atomic publication
' -------------------------------------------------------------------------

Sub RunUnusedNamespaceChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled("FBL-INC-024", "include") = 0 Then Exit Sub
    Dim As String FailureText = "unused USING requires a complete compiler model"
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As LongInt ModuleCount = Schema27Count("M")
    If ModuleCount < 1 OrElse ModuleCount > 4096 Then
        RecordAnalysisFailure "fb-linter: unused USING module count exceeds its budget for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        Dim As String Features(0 To 5) = {"applied-namespace-lookup-inputs", "native-name-lookups", _
            "namespace-import-observations", "source-header-policy-inputs", "macro-reference-origins", "namespace-import-recipient-inputs"}
        For Slot As Integer = 0 To UBound(Features)
            If ExpressionReceiptCapability(ModuleOrdinal, Features(Slot)) = 0 Then
                RecordAnalysisFailure "fb-linter: unused USING requires " + Features(Slot) + " for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = UNUSED_NAMESPACE_WORK_LIMIT, ByteCount
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    WorkLeft += ByteCount * 8
    Dim As LongInt SourceSlotsBytes = (CLngInt(FORMAL_SPAN_FILE_LIMIT) + 1) * (SizeOf(String) + SizeOf(LongInt))
    Dim As LongInt HeaderPeak = SourceSlotsBytes + ByteCount + (CLngInt(Schema27RowCount) + 1) * _
        (SizeOf(SourceHeaderPolicy) + 4 * SizeOf(Long) + SizeOf(LongInt)) + SCHEMA27_HASH_SIZE * SizeOf(Long)
    If HeaderPeak > UNUSED_NAMESPACE_SCRATCH_LIMIT Then
        RecordAnalysisFailure "fb-linter: unused USING source-policy index exceeds scratch limit for " + RootPath: Exit Sub
    End If
    Dim As SourceHeaderPolicy Policies()
    If IndexSourceHeaderPolicies(Policies()) = 0 Then
        RecordAnalysisFailure "fb-linter: unused USING source-policy closure is incomplete for " + RootPath: Exit Sub
    End If
    Erase Policies
    Dim As LongInt BaseBytes = SourceSlotsBytes + ByteCount + 1024 * SizeOf(Long) + CLngInt(Schema27RowCount + 1) + _
        (CLngInt(UBound(ContractSymbols)) + 1) * 7 * SizeOf(Long) + _
        (ModuleCount + 1) * (UNUSED_NAMESPACE_FAMILY_STRIDE + 2) * SizeOf(Long)
    If BaseBytes + 32 * SizeOf(UnusedNamespaceFinding) > UNUSED_NAMESPACE_SCRATCH_LIMIT Then
        RecordAnalysisFailure "fb-linter: unused USING indexes exceed scratch limit for " + RootPath: Exit Sub
    End If
    Dim As UByte Marks()
    Dim As Long Owners(), Families(), Targets(), Heads(), ReceiverHeads(), Cache(), BindingCounts(), ReverseMarks(), ForwardMarks(), Queue()
    ReDim Marks(0 To Schema27RowCount), Owners(0 To ModuleCount), BindingCounts(0 To ModuleCount)
    ReDim Families(0 To (ModuleCount + 1) * UNUSED_NAMESPACE_FAMILY_STRIDE - 1)
    ReDim Targets(0 To UBound(ContractSymbols)), Heads(0 To UBound(ContractSymbols)), Cache(0 To UBound(ContractSymbols))
    ReDim ReceiverHeads(0 To UBound(ContractSymbols)), ReverseMarks(0 To UBound(ContractSymbols)), _
        ForwardMarks(0 To UBound(ContractSymbols)), Queue(0 To UBound(ContractSymbols))
    FailureText = "unused USING observation indexes are incomplete or inconsistent"
    If UnusedNamespaceIndex(Owners(), Families(), Marks(), Targets(), WorkLeft) = 0 OrElse _
       UnusedNamespaceOperations(Marks(), Owners(), WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As LongInt RowIndex = Schema27First("B")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        BindingCounts(Schema27Rows(RowIndex).ModuleOrdinal) += 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As UnusedNamespaceFinding Pending()
    ReDim Pending(0 To 31)
    Dim As LongInt PendingCount
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        Dim As UnusedNamespaceUsing Inputs()
        If BindingCounts(ModuleOrdinal) <> Families(ModuleOrdinal * UNUSED_NAMESPACE_FAMILY_STRIDE + 8) Then
            FailureText = "unused USING binding-scope observations are incomplete": Exit For
        End If
        Dim As LongInt ProofBytes = BaseBytes + (UBound(Pending) + 1) * SizeOf(UnusedNamespaceFinding)
        If UnusedNamespaceModule(ModuleOrdinal, Owners(ModuleOrdinal), Families(), Marks(), Targets(), Heads(), ReceiverHeads(), Cache(), _
            ReverseMarks(), ForwardMarks(), Queue(), Inputs(), ProofBytes, WorkLeft, FailureText) = 0 Then Exit For
        FailureText = ""
        For UsingId As LongInt = 1 To UBound(Inputs)
            WorkLeft -= 1: If WorkLeft < 0 Then Exit For
            If Inputs(UsingId).WasUsed OrElse UnusedNamespaceHeaderExport(Inputs(UsingId)) Then Continue For
            If PendingCount >= UNUSED_NAMESPACE_SITE_LIMIT Then FailureText = "unused USING site limit exceeded": Exit For
            If PendingCount > UBound(Pending) Then
                Dim As LongInt Capacity = (UBound(Pending) + 1) * 2
                If Capacity > UNUSED_NAMESPACE_SITE_LIMIT Then Capacity = UNUSED_NAMESPACE_SITE_LIMIT
                If BaseBytes + (UBound(Inputs) + 1) * SizeOf(UnusedNamespaceUsing) + _
                    Capacity * SizeOf(UnusedNamespaceFinding) > UNUSED_NAMESPACE_SCRATCH_LIMIT Then
                    FailureText = "unused USING publication exceeds scratch limit": Exit For
                End If
                ReDim Preserve Pending(0 To Capacity - 1)
            End If
            FailureText = "unused USING physical source site is incomplete"
            If UnusedNamespaceStage(Inputs(UsingId), Pending(PendingCount), SourceBytes(), VerifiedFiles(), FileCount, _
                WorkLeft, FailureText) = 0 Then Exit For
            PendingCount += 1: FailureText = ""
        Next UsingId
        If Len(FailureText) OrElse WorkLeft < 0 Then Exit For
    Next ModuleOrdinal
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Marks(RowIndex) = 1 Then FailureText = "unused USING journal does not cover every namespace observation": Exit Do
        If (Marks(RowIndex) And 32) AndAlso (Marks(RowIndex) And 64) = 0 Then _
            FailureText = "unused USING has an applied lookup outside its lifetime closure": Exit Do
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If (Marks(RowIndex) And 8) AndAlso (Marks(RowIndex) And 16) = 0 Then
            FailureText = "accepted USING statement has no namespace operands": Exit Do
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "unused USING proof exceeded its work budget"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    ' Verify again after proof and staging, including a quiet result. A changed
    ' source must not turn a stale no-import model into silent acceptance.
    FileCount = 0: ByteCount = 0
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    If PendingCount Then
        BeginFindingPublicationPlan WorkLeft
        For Slot As LongInt = 0 To PendingCount - 1
            If PlanFindingPublication(Pending(Slot).Site.Path, Pending(Slot).Site.LineNumber, Pending(Slot).Site.ColumnNumber, _
                "FBL-INC-024", Pending(Slot).MessageText) = 0 Then Exit For
        Next Slot
        If FinishFindingPublicationPlan() = 0 Then
            RecordAnalysisFailure "fb-linter: unused USING publication budget exceeded for " + RootPath: Exit Sub
        End If
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Site.Path, Pending(Slot).Site.LineNumber, Pending(Slot).Site.ColumnNumber, _
            "FBL-INC-024", Pending(Slot).MessageText, "include"
    Next Slot
End Sub

#EndIf
' end of fb_linter_unused_namespace_rules.bi
