' Project: fb-linter module policy
' File: fb_linter_shared_state_rules.bi
' Purpose: Review ownership documentation for actual mutable Shared storage.
' Responsibilities: Native declarations, namespace ownership and fresh comment sites.
' This file intentionally does NOT recognize Shared declarations from source words.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SHARED_STATE_RULES_BI
#Define FB_LINTER_SHARED_STATE_RULES_BI

Private Function SharedStateBoundaryComment(ByRef CommentUpper As String) As Integer
    If InStr(CommentUpper, "GLOBAL") <> 0 Then Return -1
    If InStr(CommentUpper, "MODULE STATE") <> 0 Then Return -1
    If InStr(CommentUpper, "MODULE BOUNDARY") <> 0 Then Return -1
    If InStr(CommentUpper, "SHARED") <> 0 And InStr(CommentUpper, "STATE") <> 0 Then Return -1
    If InStr(CommentUpper, "PROCESS STATE") <> 0 Then Return -1
    If InStr(CommentUpper, "COMPILER STATE") <> 0 Then Return -1
    If InStr(CommentUpper, "CONTEXT") <> 0 And InStr(CommentUpper, "STATE") <> 0 Then Return -1
    If InStr(CommentUpper, "FIXED-CAPACITY") <> 0 And InStr(CommentUpper, "PROCESS STACK") <> 0 Then Return -1
    If InStr(CommentUpper, "FIXED CAPACITY") <> 0 And InStr(CommentUpper, "PROCESS STACK") <> 0 Then Return -1
    If InStr(CommentUpper, "THREAD-OWNED") <> 0 Or InStr(CommentUpper, "THREAD OWNED") <> 0 Then Return -1
    If InStr(CommentUpper, "MODULE OWNS") <> 0 Or InStr(CommentUpper, "MODULE-OWNED") <> 0 Then Return -1
    If InStr(CommentUpper, "BOUNDARY-OWNED") <> 0 Or InStr(CommentUpper, "BOUNDARY OWNED") <> 0 Then Return -1
    If InStr(CommentUpper, "BACKEND-LOCAL") <> 0 Then Return -1
    Return 0
End Function

Private Function SharedStateMutable(ByVal SymbolId As LongInt, ByRef OwnerId As LongInt) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse .OriginText <> "source" OrElse _
           (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED) = 0 OrElse _
           (.Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP)) <> 0 Then Return 0
        ' FBC typeIsConst tests bit 9 at the outermost type level. Const on a
        ' pointer's pointee occupies a different bit and leaves storage mutable.
        If (.DataTypeId And &H200) <> 0 Then Return 0
        OwnerId = .OwnerId
        If OwnerId < 1 OrElse OwnerId > UBound(ContractSymbols) Then Return 0
        If BindingScopeModuleProcedure(OwnerId) Then OwnerId = ContractSymbols(OwnerId).OwnerId
        If OwnerId < 1 OrElse OwnerId > UBound(ContractSymbols) Then Return 0
        Return ContractSymbols(OwnerId).ClassId = 8
    End With
End Function

Sub RunSemanticSharedStateChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse RuleIsEnabled("FBL301", "symbols") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "declaration-typing-inputs"), 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: shared-state declarations are unavailable for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As DeclarationInputGroup Groups()
    Dim As DeclarationTypeInput Inputs()
    Dim As LongInt GroupCount, InputCount
    If IndexDeclarationTypes(Groups(), GroupCount, Inputs(), InputCount) = 0 Then
        RecordAnalysisFailure "fb-linter: shared-state declaration coverage is incomplete for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = FormalSpanWorkBudget(), ByteCount
    Dim As String FailureText, SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As String Headers(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Long FileSlots()
    ReDim FileSlots(0 To Schema27RowCount)
    For Slot As Integer = 1 To FileCount
        FileSlots(VerifiedFiles(Slot)) = Slot
        Dim As String FilePath = Schema27Value(VerifiedFiles(Slot), 2)
        If FileDocumentationHeader(FilePath, WorkLeft, Headers(Slot), FailureText) = 0 Then Exit For
    Next Slot
    Dim As PrivateUseFinding Pending()
    Dim As LongInt PendingCount
    ReDim Pending(0 To 31)
    Dim As Long ReportedOwners()
    ReDim ReportedOwners(0 To UBound(ContractSymbols))
    For Slot As LongInt = 1 To InputCount
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        Dim As LongInt SymbolId = Schema27Number(Inputs(Slot).SymbolRow, 1), OwnerId
        If SharedStateMutable(SymbolId, OwnerId) = 0 Then Continue For
        Dim As LongInt SourceRow = Schema27Find("SRC", LTrim(Str(Inputs(Slot).SourceId)))
        Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
        Dim As Integer FileSlot = FileSlots(FileRow)
        If FileSlot < 1 Then FailureText = "shared-state source identity is missing": Exit For
        Dim As String FilePath = Schema27Value(FileRow, 2)
        If ProjectIndexPathIsSystemInclude(FilePath) Then Continue For
        ' Standalone smoke naming and manual-extract comments are explicit
        ' documentation conventions retained from the original policy.
        Dim As String FileUpper = UCase(FileNameOnly(FilePath))
        If Right(FileUpper, Len("SMOKE.BAS")) = "SMOKE.BAS" OrElse _
           InStr(Headers(FileSlot), "EXAMPLE EXTRACTED FROM THE FREEBASIC MANUAL") OrElse _
           SharedStateBoundaryComment(Headers(FileSlot)) Then Continue For
        If ReportedOwners(OwnerId) Then Continue For
        Dim As AssignmentStorage Origin
        Origin.LocationRow = Schema27Find("LOC", "source-context", LTrim(Str(Inputs(Slot).SourceId)), Schema27Value(Inputs(Slot).PropertyRow, 3))
        Origin.MacroOriginRow = Schema27Find("MR", "symbol", Schema27Value(Inputs(Slot).PropertyRow, 2), Schema27Value(Inputs(Slot).PropertyRow, 3))
        Dim As FormalSpanFinding Site
        If SelfAssignmentSite(Origin, Site, WorkLeft, FailureText) = 0 Then Exit For
        Dim As String RuleId = "FBL301"
        Dim As String MessageText = "Mutable Shared storage belongs to this compiler namespace; document its module ownership boundary."
        PrivateUseAppend Pending(), PendingCount, Site, RuleId, MessageText, WorkLeft
        ReportedOwners(OwnerId) = 1
    Next Slot
    If WorkLeft < 0 Then FailureText = "shared-state traversal work budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: shared-state publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText, "symbols"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_shared_state_rules.bi
