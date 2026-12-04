' Project: fb-linter global state design policies
' File: fb_linter_global_state_rules.bi
' Purpose: Review source-defined mutable global storage.
' Responsibilities: Bound storage ownership, qualifiers, file roles and sites.
' This file intentionally does NOT infer aliases or suggest automatic rewrites.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_GLOBAL_STATE_RULES_BI
#Define FB_LINTER_GLOBAL_STATE_RULES_BI

' Bound buffered advice for one selected root before publication.
Const GLOBAL_STATE_FINDING_LIMIT As LongInt = 100000
Const GLOBAL_STATE_MEMORY_LIMIT As LongInt = 64 * 1024 * 1024

Type GlobalStateFinding
    Site As FormalSpanFinding
End Type

' -------------------------------------------------------------------------
' Module-level mutable storage
' -------------------------------------------------------------------------

Sub RunGlobalStateChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse RuleIsEnabled("FBL-DESIGN-027", "design") = 0 Then Exit Sub
    Dim As String FailureText
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        FailureText = "global state checks require a complete current compiler model"
    Else
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "source-header-policy-inputs"), 3) <> "available" Then
                FailureText = "global storage declaration origins are unavailable": Exit For
            End If
        Next ModuleOrdinal
    End If
    If Len(FailureText) Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
            RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    Dim As LongInt WorkLeft = FormalSpanWorkBudget(), ByteCount
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If

    Dim As LongInt SymbolBound = UBound(ContractSymbols)
    If SymbolBound < 1 Then Exit Sub
    Dim As LongInt InitialFindingSlots = 32
    Dim As LongInt MaximumSymbolBound = GLOBAL_STATE_MEMORY_LIMIT - _
        InitialFindingSlots * SizeOf(GlobalStateFinding) - 1
    If SymbolBound > MaximumSymbolBound Then
        RecordAnalysisFailure "fb-linter: global state scratch memory limit exceeded for " + RootPath: Exit Sub
    End If
    Dim As LongInt AllocatedBytes = (SymbolBound + 1) * SizeOf(UByte) + _
        InitialFindingSlots * SizeOf(GlobalStateFinding)
    Dim As UByte SeenSymbols()
    ReDim SeenSymbols(0 To SymbolBound)
    Dim As GlobalStateFinding Pending()
    ReDim Pending(0 To InitialFindingSlots - 1)
    Dim As LongInt PendingCount, PendingTextBytes

    Dim As LongInt BindingOrdinal, RowIndex = Schema27First("B")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "global state binding budget exceeded": Exit Do
        BindingOrdinal += 1
        Dim As LongInt RawSymbolId = Schema27Number(RowIndex, 1)
        If Schema27Value(RowIndex, 2) = "declaration" Then
            If RawSymbolId < 1 OrElse RawSymbolId > SymbolBound Then
                FailureText = "global state declaration identity is invalid": Exit Do
            End If
            Dim As LongInt SymbolId = EnumCanonicalSymbolId(RawSymbolId)
            If SymbolId < 1 OrElse SymbolId > SymbolBound Then
                FailureText = "global state canonical identity is invalid": Exit Do
            End If
            With ContractSymbols(RawSymbolId)
                Dim As LongInt OwnerId = .OwnerId
                Dim As Integer NamespaceOwner
                If OwnerId > 0 AndAlso OwnerId <= SymbolBound Then _
                    NamespaceOwner = (ContractSymbols(OwnerId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_NAMESPACE)
                Dim As LongInt RejectedAttributes = FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or _
                    FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or _
                    FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT
                Dim As Integer GlobalStorage = Schema20Choice(.StorageText, "|global|shared|static|thread-local|")
                Dim As Integer Candidate = .CanonicalId = SymbolId AndAlso _
                    .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso .OriginText = "source" AndAlso _
                    GlobalStorage AndAlso (.Attributes And RejectedAttributes) = 0 AndAlso NamespaceOwner
                If Candidate AndAlso SeenSymbols(SymbolId) = 0 Then
                    Dim As LongInt SymbolRow = Schema27Find("S", LTrim(Str(RawSymbolId)))
                    If SymbolRow < 1 OrElse Schema27Rows(SymbolRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then
                        FailureText = "global state symbol ownership is incomplete": Exit Do
                    End If
                    ' The qualifier at the current pointer depth describes the stored object.
                    Dim As LongInt ConstBit = &H200ll Shl ((.DataTypeId And &H1E0ll) Shr 5)
                    If (.DataTypeId And ConstBit) = 0 Then
                        Dim As LongInt OwnerSymbolRow = Schema27Find("S", LTrim(Str(OwnerId)))
                        If OwnerSymbolRow < 1 OrElse _
                           Schema27Rows(OwnerSymbolRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then
                            FailureText = "global state namespace ownership is incomplete": Exit Do
                        End If
                        Dim As LongInt BindingOwner = Schema27Find("OWN", "binding", LTrim(Str(BindingOrdinal)))
                        If BindingOwner < 1 OrElse _
                           Schema27Rows(BindingOwner).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then
                            FailureText = "global state binding owner is missing": Exit Do
                        End If
                        Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(BindingOwner, 3))
                        If StatementRow < 1 Then FailureText = "global state declaration statement is missing": Exit Do
                        Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(StatementRow, 5))
                        If SourceRow < 1 Then FailureText = "global state declaration source is missing": Exit Do
                        Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
                        If FileRow < 1 OrElse _
                           Schema27Rows(RowIndex).ModuleOrdinal <> Schema27Rows(StatementRow).ModuleOrdinal Then
                            FailureText = "global state declaration ownership is incomplete": Exit Do
                        End If
                        Dim As String ExtensionText = FileExtensionLower(Schema27Value(FileRow, 2))
                        Dim As Integer SourceModule = (ExtensionText = ".bas")
                        Dim As Integer IncludeDefinition = (ExtensionText = ".bi" OrElse ExtensionText = ".inc")
                        Dim As Integer HeaderStorage = IncludeDefinition AndAlso GlobalStorage
                        ' FBL-INC-006 separately reviews shared storage exposed by guarded public headers.
                        If (SourceModule AndAlso GlobalStorage) OrElse HeaderStorage Then
                            Dim As LongInt LocationRow = Schema27Find("LOC", "binding", LTrim(Str(BindingOrdinal)), "range")
                            Dim As LongInt MacroRow = Schema27Find("MR", "binding", LTrim(Str(BindingOrdinal)), "start")
                            If LocationRow = 0 Then
                                LocationRow = Schema27Find("LOC", "statement", Schema27Value(StatementRow, 1), "opening-token")
                                MacroRow = Schema27Find("MR", "statement", Schema27Value(StatementRow, 1), "start")
                            End If
                            If LocationRow < 1 Then
                                FailureText = "global state declaration origin is missing": Exit Do
                            End If
                            Dim As AssignmentStorage Origin
                            Origin.LocationRow = LocationRow: Origin.MacroOriginRow = MacroRow
                            Dim As FormalSpanFinding Site
                            If SelfAssignmentSite(Origin, Site, WorkLeft, FailureText) = 0 Then
                                If Len(FailureText) = 0 Then FailureText = "global state declaration site is unavailable"
                                Exit Do
                            End If
                            WorkLeft -= Len(Site.Path) + SizeOf(FormalSpanFinding)
                            If WorkLeft < 0 Then FailureText = "global state finding budget exceeded": Exit Do
                            If PendingCount >= GLOBAL_STATE_FINDING_LIMIT Then
                                FailureText = "global state finding limit exceeded": Exit Do
                            End If
                            PendingTextBytes += Len(Site.Path) + 1
                            If AllocatedBytes + PendingTextBytes > GLOBAL_STATE_MEMORY_LIMIT Then
                                FailureText = "global state scratch memory limit exceeded": Exit Do
                            End If
                            If PendingCount > UBound(Pending) Then
                                Dim As LongInt OldCapacity = UBound(Pending) + 1
                                Dim As LongInt NewCapacity = OldCapacity * 2
                                If AllocatedBytes + PendingTextBytes + _
                                   (NewCapacity - OldCapacity) * SizeOf(GlobalStateFinding) > GLOBAL_STATE_MEMORY_LIMIT Then
                                    FailureText = "global state scratch memory limit exceeded": Exit Do
                                End If
                                ReDim Preserve Pending(0 To NewCapacity - 1)
                                AllocatedBytes += (NewCapacity - OldCapacity) * SizeOf(GlobalStateFinding)
                            End If
                            Pending(PendingCount).Site = Site
                            PendingCount += 1: SeenSymbols(SymbolId) = 1
                        End If
                    End If
                End If
            End With
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "global state work budget exceeded"
    If Len(FailureText) Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If

    Const RuleId As String = "FBL-DESIGN-027"
    Const MessageText As String = _
        "This mutable module-level storage persists beyond a procedure. Review whether it can be Const or owned behind a narrower interface; no automatic rewrite."
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot).Site
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: global state publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot).Site
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, MessageText, "design"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_global_state_rules.bi
