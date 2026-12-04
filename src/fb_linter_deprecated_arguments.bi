' Project: fb-linter configured API policy
' File: fb_linter_deprecated_arguments.bi
' Purpose: Review explicitly supplied deprecated native API arguments.
' Responsibilities: Selected formals, original-input closure and atomic source sites.
' This file intentionally does NOT infer API age, parse calls or rewrite arguments.
#Ifndef FB_LINTER_DEPRECATED_ARGUMENTS_BI
#Define FB_LINTER_DEPRECATED_ARGUMENTS_BI
#Include Once "fb_linter_deprecated_argument_policy.bi"

Const DEPRECATED_ARGUMENT_WORK_LIMIT As LongInt = 64000000
Const DEPRECATED_ARGUMENT_SITE_LIMIT As LongInt = 100000
Const DEPRECATED_ARGUMENT_SCRATCH_LIMIT As LongInt = 128 * 1024 * 1024

' The producer counts original ARG inputs independently of its K/H inventories.
' Check that closure even for unmatched APIs: deleting both input inventories
' must not turn an explicitly supplied argument into an omitted default.
Private Function DeprecatedArgumentInputs(SourceInputs() As UByte, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As LongInt ModuleCount = Schema27Count("M"), Closed(), Seen()
    ReDim Closed(0 To ModuleCount), Seen(0 To ModuleCount)
    ReDim SourceInputs(0 To UBound(ContractNodes))
    For Slot As LongInt = 1 To ModuleCount
        Closed(Slot) = -1
    Next Slot
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "deprecated argument closure budget exceeded": Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
        If Left(KeyText, Len("parsed-call-argument-count:")) = "parsed-call-argument-count:" Then
            Dim As LongInt ModuleRow = Schema27Find("M", Mid(KeyText, Len("parsed-call-argument-count:") + 1))
            Dim As LongInt NamespaceRow = Schema27Find("S", Schema27Value(RowIndex, 2)), CountValue
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse Schema27Number(NamespaceRow, 3) <> 8 OrElse _
               ModuleRow = 0 OrElse Schema27Rows(ModuleRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Closed(ModuleOrdinal) <> -1 OrElse _
               FblintParseSemanticInteger(Schema27Value(RowIndex, 4), CountValue) = 0 OrElse CountValue < 0 Then
                FailureText = "deprecated argument input count is invalid or repeated": Return 0
            End If
            Closed(ModuleOrdinal) = CountValue
        ElseIf KeyText = "call-argument-expression" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            Dim As LongInt NodeRow = Schema27Find("N", Schema27Value(RowIndex, 2)), InputRow = Schema27Find("E", Schema27Value(RowIndex, 4))
            If Schema27Value(RowIndex, 1) <> "node" OrElse NodeId < 1 OrElse NodeId > UBound(SourceInputs) OrElse _
               Schema27Number(NodeRow, 4) <> 22 OrElse InputRow = 0 OrElse SourceInputs(NodeId) OrElse _
               Schema27Rows(NodeRow).ModuleOrdinal <> ModuleOrdinal OrElse Schema27Rows(InputRow).ModuleOrdinal <> ModuleOrdinal Then
                FailureText = "deprecated argument original input is invalid or repeated": Return 0
            End If
            SourceInputs(NodeId) = 1: Seen(ModuleOrdinal) += 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As LongInt = 1 To ModuleCount
        If Closed(Slot) <> Seen(Slot) Then FailureText = "deprecated argument original-input closure is incomplete": Return 0
    Next Slot
    Return -1
End Function

Sub RunDeprecatedArgumentChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse Len(Options.DeprecatedArguments) = 0 OrElse _
       SelectedRuleCount = 0 OrElse RuleIsEnabled("FBL-API-052", "api") = 0 Then Exit Sub
    Dim As DeprecatedArgumentPolicy Entries(0 To DEPRECATED_ARGUMENT_MAX_ENTRIES - 1)
    Dim As Integer EntryCount
    Dim As String FailureText
    If DeprecatedArgumentPolicies(Options.DeprecatedArguments, Entries(), EntryCount, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: deprecated arguments " + FailureText: Exit Sub
    End If
    If EntryCount = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: deprecated arguments require complete native interfaces for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String Features(0 To 7) = {"lowered-ast", "selected-call-argument-inputs", _
            "source-call-bindings", "argument-default-origin", "procedure-typing-inputs", _
            "typed-source-expressions", "parsed-expression-origins", "macro-reference-origins"}
        For Slot As Integer = 0 To UBound(Features)
            If ExpressionReceiptCapability(ModuleOrdinal, Features(Slot)) = 0 Then
                RecordAnalysisFailure "fb-linter: deprecated arguments require " + Features(Slot) + " for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = DEPRECATED_ARGUMENT_WORK_LIMIT, ByteCount
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    WorkLeft += ByteCount * 8
    ' ParameterApiIndex owns three symbol indexes, Boolean flags and one
    ' parameter index. This check adds a symbol head and one flag per node.
    Dim As LongInt ScratchBytes = (CLngInt(UBound(ContractSymbols)) + 1) * _
        (3 * SizeOf(LongInt) + SizeOf(UByte) + SizeOf(Long)) + _
        (CLngInt(ContractParameterCount) + 1) * SizeOf(LongInt) + _
        (CLngInt(UBound(ContractNodes)) + 1) * SizeOf(UByte)
    If ScratchBytes > DEPRECATED_ARGUMENT_SCRATCH_LIMIT Then
        RecordAnalysisFailure "fb-linter: deprecated argument indexes exceed scratch limit for " + RootPath: Exit Sub
    End If
    Dim As ParameterApiIndex Context
    Dim As UByte SourceInputs()
    Dim As SemanticCallIndex Snapshot
    If IndexParameterApis(Context, 0, WorkLeft, FailureText, -1) = 0 OrElse _
       DeprecatedArgumentInputs(SourceInputs(), WorkLeft, FailureText) = 0 OrElse _
       SemanticCallIndexBuild(Snapshot, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As Long Heads()
    ReDim Heads(0 To UBound(ContractSymbols))
    For ProcedureId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "deprecated argument target budget exceeded": Exit For
        If ParameterApiProcedure(ProcedureId) = 0 OrElse ContractSymbols(ProcedureId).ExplicitCount = 0 Then Continue For
        Dim As String QualifiedName
        If DeniedApiQualifiedName(ProcedureId, QualifiedName, WorkLeft) = 0 Then
            If WorkLeft < 0 Then FailureText = "deprecated argument qualified target is unavailable": Exit For
            Continue For
        End If
        QualifiedName = UCase(QualifiedName)
        For Slot As Integer = 0 To EntryCount - 1
            WorkLeft -= Len(QualifiedName) + Len(Entries(Slot).PathText) + 1
            If WorkLeft < 0 Then FailureText = "deprecated argument policy matching budget exceeded": Exit For
            If QualifiedName = Entries(Slot).PathText Then Heads(ProcedureId) = Slot + 1: Exit For
        Next Slot
    Next ProcedureId
    Dim As DefaultCallFinding Pending()
    Dim As LongInt PendingCount
    ReDim Pending(0 To 31)
    For CallSlot As LongInt = 1 To Snapshot.NodeCount
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "deprecated argument call budget exceeded": Exit For
        If Len(FailureText) Then Exit For
        Dim As LongInt CallId = Schema27Number(Snapshot.Nodes(CallSlot).RowIndex, 1)
        If CallId < 1 OrElse CallId > UBound(ContractNodes) Then FailureText = "deprecated argument call identity is invalid": Exit For
        With ContractNodes(CallId)
            If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then Continue For
            Dim As LongInt ProcedureId
            Select Case .CallKind
            Case "direct": ProcedureId = .SymbolId
            Case "virtual": ProcedureId = .StaticTargetId
            Case Else: Continue For
            End Select
            If ProcedureId < 1 OrElse ProcedureId > UBound(Heads) Then FailureText = "deprecated argument selected target is unavailable": Exit For
            Dim As Integer EntrySlot = Heads(ProcedureId)
            If EntrySlot = 0 Then Continue For
            If Snapshot.Nodes(CallSlot).SourceAmbiguous Then FailureText = "deprecated argument call source is ambiguous": Exit For
            Dim As LongInt Inputs()
            If CallApiArguments(CallId, ProcedureId, Context, Inputs(), SourceInputs(), WorkLeft, FailureText) = 0 Then Exit For
            Do While EntrySlot > 0
                WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "deprecated argument policy traversal budget exceeded": Exit Do
                With Entries(EntrySlot - 1)
                    Dim As Integer Ordinal = .Ordinal - 1
                    If Ordinal < ContractSymbols(ProcedureId).ExplicitCount AndAlso Inputs(Ordinal) > 0 Then
                        Dim As LongInt FormalSlot = ContractParameterAt(ProcedureId, Ordinal)
                        If FormalSlot < 0 Then FailureText = "deprecated argument selected formal is unavailable": Exit Do
                        ' A variadic tail has no individually declared formal position.
                        If ContractParameters(FormalSlot).ModeText <> "vararg" Then
                            If PendingCount >= DEPRECATED_ARGUMENT_SITE_LIMIT Then FailureText = "deprecated argument finding limit exceeded": Exit Do
                            If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2)
                            Dim As String MessageText = "Call explicitly supplies configured deprecated argument " + LTrim(Str(.Ordinal)) + " of " + .PathText + "."
                            If Len(.ReasonText) Then MessageText += " " + .ReasonText
                            If Len(.ReplacementText) Then MessageText += " Review replacement: " + .ReplacementText + "."
                            MessageText += " No automatic rewrite."
                            Pending(PendingCount).MessageText = MessageText
                            If DefaultCallLocation(Snapshot, CallSlot, Pending(PendingCount).LocationRow, _
                                Pending(PendingCount).Generated, WorkLeft, FailureText) = 0 Then Exit Do
                            PendingCount += 1
                        End If
                    End If
                    EntrySlot = .NextEntry
                End With
            Loop
        End With
    Next CallSlot
    For Slot As LongInt = 0 To PendingCount - 1
        If Len(FailureText) Then Exit For
        Dim As String AnchorText
        If UnusedRoundingLocation(Pending(Slot).LocationRow, Pending(Slot).Site, AnchorText, _
            SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
    Next Slot
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "deprecated argument work budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, "FBL-API-052", .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: deprecated argument publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, "FBL-API-052", .MessageText, "api"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_deprecated_arguments.bi
