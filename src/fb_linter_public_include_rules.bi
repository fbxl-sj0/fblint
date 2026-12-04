' Project: fb-linter public include policies
' File: fb_linter_public_include_rules.bi
' Purpose: Review accepted header contents and source occurrence protection.
' Responsibilities: Guards, execution, storage, access and namespace ownership.
' This file intentionally does NOT classify declarations or calls from source lines.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_PUBLIC_INCLUDE_RULES_BI
#Define FB_LINTER_PUBLIC_INCLUDE_RULES_BI

Type PublicIncludeFile
    FileRow As LongInt
    IsHeader As Integer
    Guarded As Integer
End Type

' PPB/PPT/ML/PPE preserve the actual conditional, tested name, definition and
' closing directive. An arbitrary IFNDEF within a header is not a whole-file
' guard. All accepted statements and include/macro actions must be inside it.
Private Function PublicIncludeGuards(Guarded() As UByte, ByRef WorkLeft As LongInt) As Integer
    ReDim Guarded(0 To Schema27RowCount)
    Dim As Long Candidates(), Endings()
    Dim As UByte GuardDefined(), Invalid()
    Dim As String Names()
    ReDim Candidates(0 To Schema27RowCount), Endings(0 To Schema27RowCount)
    ReDim GuardDefined(0 To Schema27RowCount), Invalid(0 To Schema27RowCount), Names(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("PPB")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(RowIndex, 4))
        If SourceRow > 0 AndAlso Candidates(SourceRow) = 0 Then
            Candidates(SourceRow) = CLng(RowIndex)
            Dim As LongInt ParentRow = Schema27Find("PPB", Schema27Value(RowIndex, 2))
            ' Include nesting depth may include a conditional in the caller.
            ' ParentRow identifies a real outer condition in this same file.
            If Schema27Value(RowIndex, 7) <> "ifndef" OrElse _
               (ParentRow > 0 AndAlso Schema27Value(ParentRow, 4) = Schema27Value(RowIndex, 4)) Then
                Invalid(SourceRow) = 1
            Else
                Endings(SourceRow) = CLng(Schema27Find("PPE", Schema27Value(RowIndex, 3)))
                If Endings(SourceRow) = 0 Then Invalid(SourceRow) = 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("PPT")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(RowIndex, 3))
        If SourceRow > 0 AndAlso Candidates(SourceRow) > 0 AndAlso _
           Schema27Value(RowIndex, 2) = Schema27Value(Candidates(SourceRow), 1) Then Names(SourceRow) = UCase(Schema27Value(RowIndex, 5))
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For RowIndex As LongInt = 1 To Schema27RowCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String Tag = FblintTsvField(Schema27LineText(RowIndex), 0)
        Dim As LongInt SourceRow
        Select Case Tag
        Case "ST": SourceRow = Schema27Find("SRC", Schema27Value(RowIndex, 5))
        Case "ML": SourceRow = Schema27Find("SRC", Schema27Value(RowIndex, 4))
        Case "INC": SourceRow = Schema27Find("SRC", Schema27Value(RowIndex, 2))
        Case "K"
            If Left(Schema27Value(RowIndex, 3), Len(HEADER_LIBRARY_PREFIX)) = HEADER_LIBRARY_PREFIX Then _
                SourceRow = Schema27Find("SRC", FblintTsvField(Schema27Value(RowIndex, 4), 0))
        End Select
        If SourceRow = 0 OrElse Candidates(SourceRow) = 0 OrElse Invalid(SourceRow) Then Continue For
        If RowIndex <= Candidates(SourceRow) OrElse RowIndex >= Endings(SourceRow) Then
            Invalid(SourceRow) = 1
        ElseIf Tag = "ML" AndAlso Schema27Value(RowIndex, 3) = "define" AndAlso _
               UCase(Schema27Value(RowIndex, 6)) = Names(SourceRow) AndAlso Len(Names(SourceRow)) Then
            GuardDefined(SourceRow) = 1
        End If
    Next RowIndex
    RowIndex = Schema27First("SRC")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Guarded(RowIndex) = (GuardDefined(RowIndex) AndAlso Invalid(RowIndex) = 0)
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Private Function PublicIncludeModuleProcedure(ByVal SymbolId As LongInt) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse .OriginText <> "compiler" OrElse _
           .OwnerId < 1 OrElse .OwnerId > UBound(ContractSymbols) Then Return 0
        Return ContractSymbols(.OwnerId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_NAMESPACE
    End With
End Function

Private Function PublicIncludeCamelPrefix(ByRef FilePath As String, _
    ByRef NameText As String) As String
    Dim As String PathText = LCase(FilePath)
    If Len(NameText) > 0 AndAlso _
        Right(PathText, Len(NameText) + 3) = LCase(NameText) + ".bi" Then _
        Return LCase(NameText)
    For CandidateLength As Integer = Len(NameText) To 4 Step -1
        Dim As String Candidate = LCase(Left(NameText, CandidateLength))
        If InStr(PathText, Candidate) > 0 Then Return Candidate
    Next CandidateLength
    ' Keep a real CamelCase prefix even when it is shorter than the header
    ' name, so the common-prefix and module-suffix checks can judge it.
    For Boundary As Integer = 2 To Len(NameText)
        Dim As Integer CharacterCode = Asc(Mid(NameText, Boundary, 1))
        If CharacterCode >= Asc("A") AndAlso CharacterCode <= Asc("Z") Then
            If Boundary > 2 Then Return LCase(Left(NameText, Boundary - 1))
            Exit For
        End If
    Next Boundary
    Return ""
End Function

Private Function PublicIncludePrefixMatchesPath(ByRef FilePath As String, _
    ByRef PrefixText As String) As Integer
    Dim As String PathText = LCase(FilePath)
    Dim As String Prefix = LCase(PrefixText)
    If Len(Prefix) = 0 Then Return 0
    If InStr(PathText, Prefix) > 0 Then Return -1
    ' A source file may expose sibling widget families such as
    ' directorylistbox_ and filelistbox_; their common leaf still names the
    ' module family even when their full prefixes differ.
    For SuffixLength As Integer = Len(Prefix) To 4 Step -1
        If InStr(PathText, Right(Prefix, SuffixLength)) > 0 Then Return -1
    Next SuffixLength
    Return 0
End Function

Private Function PublicIncludePrefixSetMatchesPath(ByRef FilePath As String, _
    ByRef PrefixSet As String) As Integer
    Dim As Integer PrefixStart = 2
    Dim As Integer PrefixCount = 0
    Dim As Integer AllPrefixesMatch = -1
    Dim As String CommonPrefix
    If Len(PrefixSet) = 0 Then Return 0
    Do While PrefixStart <= Len(PrefixSet)
        Dim As Integer PrefixEnd = InStr(PrefixStart, PrefixSet, "|")
        If PrefixEnd = 0 Then Return 0
        Dim As String PrefixText = Mid(PrefixSet, PrefixStart, PrefixEnd - PrefixStart)
        If PrefixCount = 0 Then
            CommonPrefix = PrefixText
        Else
            Do While Len(CommonPrefix) > 0 AndAlso _
                Left(PrefixText, Len(CommonPrefix)) <> CommonPrefix
                CommonPrefix = Left(CommonPrefix, Len(CommonPrefix) - 1)
            Loop
        End If
        If PublicIncludePrefixMatchesPath(FilePath, PrefixText) = 0 Then _
            AllPrefixesMatch = 0
        PrefixCount += 1
        PrefixStart = PrefixEnd + 1
    Loop
    If AllPrefixesMatch Then Return -1
    ' Shared prefixes can name a module even when individual families differ.
    If Len(CommonPrefix) >= 2 AndAlso _
        PublicIncludePrefixMatchesPath(FilePath, CommonPrefix) Then Return -1
    Return 0
End Function

Private Function PublicIncludeStatementSite(ByVal StatementRow As LongInt, ByRef Site As FormalSpanFinding, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As AssignmentStorage Origin
    Origin.LocationRow = Schema27Find("LOC", "statement", Schema27Value(StatementRow, 1), "opening-token")
    Origin.MacroOriginRow = Schema27Find("MR", "statement", Schema27Value(StatementRow, 1), "start")
    Return SelfAssignmentSite(Origin, Site, WorkLeft, FailureText)
End Function

Sub RunSemanticPublicIncludeChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 Then Exit Sub
    Dim As Integer Enabled(1 To 10), AnyEnabled
    Dim As Integer CheckLegacyHeader = (Options.EnableLibrary OrElse SelectedRuleCount > 0) AndAlso RuleIsEnabled("FBL900", "preprocessor")
    AnyEnabled = CheckLegacyHeader
    For Number As Integer = 1 To 10
        If Number = 2 OrElse Number = 3 OrElse Number = 4 Then Continue For
        Dim As String RuleId = "FBL-INC-" + Right("00" + LTrim(Str(Number)), 3)
        Enabled(Number) = RuleIsEnabled(RuleId, "inc"): AnyEnabled Or= Enabled(Number)
    Next Number
    If AnyEnabled = 0 Then Exit Sub
    Dim As String FailureText
    If ContractFactsComplete = 0 OrElse Schema27CurrentProducerAvailable() = 0 Then FailureText = "complete header facts are unavailable"
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "source-header-policy-inputs"), 3) <> "available" Then _
            FailureText = "accepted source header policies are unavailable"
    Next ModuleOrdinal
    If Len(FailureText) Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As SourceHeaderPolicy Policies()
    Dim As UByte Guarded()
    Dim As LongInt WorkLeft = FormalSpanWorkBudget()
    If IndexSourceHeaderPolicies(Policies()) = 0 OrElse PublicIncludeGuards(Guarded(), WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: header policy coverage is incomplete for " + RootPath: Exit Sub
    End If
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As PublicIncludeFile Files(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer PrefixKnown(Any, Any), PrefixMismatch(Any, Any)
    Dim As String PrefixText(Any, Any), PrefixSet(Any, Any)
    Dim As FormalSpanFinding PrefixFirstApi(Any, Any)
    ' Variables, constants, procedures and enum values can each have a
    ' deliberate prefix. Keep their conventions separate; PascalCase types
    ' are not compared with value or procedure names.
    ReDim PrefixKnown(0 To FileCount, 1 To 4)
    ReDim PrefixMismatch(0 To FileCount, 1 To 4)
    ReDim PrefixText(0 To FileCount, 1 To 4)
    ReDim PrefixSet(0 To FileCount, 1 To 4)
    ReDim PrefixFirstApi(0 To FileCount, 1 To 4)
    Dim As Long FileSlots(), SourceSlots(), Executable()
    Dim As UByte Imported()
    Dim As UByte SeenSymbols()
    Dim As UByte SeenSharedStorage()
    ReDim FileSlots(0 To Schema27RowCount), SourceSlots(0 To Schema27RowCount), Executable(0 To Schema27RowCount)
    ReDim Imported(0 To Schema27RowCount)
    ReDim SeenSymbols(0 To UBound(ContractSymbols))
    ReDim SeenSharedStorage(0 To UBound(ContractSymbols))
    For Slot As Integer = 1 To FileCount
        WorkLeft -= Len(SourceBytes(Slot)) + 1: If WorkLeft < 0 Then Exit For
        Dim As LongInt FileRow = VerifiedFiles(Slot)
        Dim As String FilePath = Schema27Value(FileRow, 2), HeaderText
        Files(Slot).FileRow = FileRow: FileSlots(FileRow) = Slot
        Files(Slot).IsHeader = (FileExtensionLower(FilePath) = ".bi" OrElse FileExtensionLower(FilePath) = ".inc") AndAlso _
            ProjectIndexPathIsSystemInclude(FilePath) = 0 AndAlso CompIncludeLooksPrivateImplementation(FilePath, HeaderText) = 0
        If NativeIncludeSourceNote(SourceBytes(Slot), Schema27Value(FileRow, 5), "PRIVATE IMPLEMENTATION INCLUDE") Then Files(Slot).IsHeader = 0
    Next Slot
    Dim As LongInt RowIndex = Schema27First("SRC")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(RowIndex, 3))
        Dim As Integer Slot = FileSlots(FileRow)
        SourceSlots(RowIndex) = Slot
        If Slot > 0 AndAlso (Policies(RowIndex).OnceFlag OrElse Guarded(RowIndex)) Then Files(Slot).Guarded = -1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As String Key = Schema27Value(RowIndex, 3)
        If Left(Key, Len(HEADER_IMPORT_PREFIX)) = HEADER_IMPORT_PREFIX Then
            Dim As LongInt RecipientRow = Schema27Subject("symbol", FblintTsvField(Schema27Value(RowIndex, 4), 1))
            Dim As LongInt StatementRow = Schema27Find("ST", Mid(Key, Len(HEADER_IMPORT_PREFIX) + 1))
            ' The parser can import into the root namespace from a procedure.
            ' Named namespace recipients contain the import within that API.
            If Schema27Number(RecipientRow, 11) = 0 Then Imported(StatementRow) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As PrivateUseFinding Pending()
    Dim As LongInt PendingCount
    ReDim Pending(0 To 31)
    For Slot As Integer = 1 To FileCount
        If Files(Slot).IsHeader = 0 OrElse Files(Slot).Guarded OrElse (Enabled(1) = 0 AndAlso CheckLegacyHeader = 0) Then Continue For
        Dim As FormalSpanFinding Site
        Site.Path = Schema27Value(Files(Slot).FileRow, 2): Site.LineNumber = 1: Site.ColumnNumber = 1
        If Enabled(1) Then _
            PrivateUseAppend Pending(), PendingCount, Site, "FBL-INC-001", "Public include has no observed whole-file guard or #Pragma Once.", WorkLeft
        If CheckLegacyHeader Then _
            PrivateUseAppend Pending(), PendingCount, Site, "FBL900", "Public header has no observed whole-file guard or #Pragma Once.", WorkLeft
    Next Slot
    ' Compiler module procedures hold actual include-scope execution. Source
    ' procedure bodies and lowered declaration initialization stay distinct.
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        With ContractNodes(NodeId)
            If PublicIncludeModuleProcedure(.OwnerId) = 0 OrElse .BodyScaffold Then Continue For
            Select Case .ClassId
            Case 2, 7, 8, 9, 28, 35
                If .InitializationFlag Then Continue For
                Dim As LongInt OwnerRow = Schema27Find("OWN", "node", LTrim(Str(NodeId)))
                Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(OwnerRow, 3))
                If StatementRow = 0 Then Continue For
                If Schema27Value(Schema27Find("STE", Schema27Value(StatementRow, 1)), 2) <> "declaration" Then Executable(StatementRow) = -1
            End Select
        End With
    Next NodeId
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(RowIndex, 5))
        Dim As Integer Slot = SourceSlots(SourceRow)
        If Slot > 0 AndAlso Files(Slot).IsHeader AndAlso Files(Slot).Guarded Then
            If (Executable(RowIndex) AndAlso Enabled(5)) OrElse (Imported(RowIndex) AndAlso Enabled(10)) Then
                Dim As FormalSpanFinding Site
                If PublicIncludeStatementSite(RowIndex, Site, WorkLeft, FailureText) = 0 Then Exit Do
                If Executable(RowIndex) AndAlso Enabled(5) Then _
                    PrivateUseAppend Pending(), PendingCount, Site, "FBL-INC-005", "Public include executes work at include scope.", WorkLeft
                If Imported(RowIndex) AndAlso Enabled(10) Then _
                    PrivateUseAppend Pending(), PendingCount, Site, "FBL-INC-010", "Public include imports a namespace into the including scope.", WorkLeft
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As LongInt BindingOrdinal
    RowIndex = Schema27First("B")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: BindingOrdinal += 1
        If Schema27Value(RowIndex, 2) = "declaration" Then
            Dim As LongInt DeclarationSymbolId = Schema27Number(RowIndex, 1)
            If DeclarationSymbolId < 1 OrElse DeclarationSymbolId > UBound(ContractSymbols) Then Exit Do
            Dim As LongInt SymbolId = ContractSymbols(DeclarationSymbolId).CanonicalId
            If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Exit Do
            If ContractSymbols(SymbolId).OriginText <> "source" Then GoTo NextHeaderBinding
            Dim As Integer FirstSymbol = SeenSymbols(SymbolId) = 0
            SeenSymbols(SymbolId) = 1
            Dim As LongInt OwnerRow = Schema27Find("OWN", "binding", LTrim(Str(BindingOrdinal)))
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(OwnerRow, 3))
            Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(StatementRow, 5))
            Dim As Integer Slot = SourceSlots(SourceRow)
            If Slot < 1 OrElse Files(Slot).IsHeader = 0 OrElse Files(Slot).Guarded = 0 Then GoTo NextHeaderBinding
            With ContractSymbols(SymbolId)
                If .OwnerId < 1 OrElse .OwnerId > UBound(ContractSymbols) Then GoTo NextHeaderBinding
                If ContractSymbols(.OwnerId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_NAMESPACE Then GoTo NextHeaderBinding
                ' Canonical ids merge extern declarations with their module definition.
                ' Inspect the original binding to distinguish a declaration from storage.
                Dim As Integer Mutable = ContractSymbols(DeclarationSymbolId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso _
                    (ContractSymbols(DeclarationSymbolId).Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED) <> 0 AndAlso _
                    (ContractSymbols(DeclarationSymbolId).Attributes And _
                        (FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP)) = 0
                ' The dtype const mask follows pointer-depth bits 5..8. The
                ' qualifier at the current depth describes the storage itself.
                Dim As LongInt ConstBit = &H200ll Shl _
                    ((ContractSymbols(DeclarationSymbolId).DataTypeId And &H1E0ll) Shr 5)
                Mutable And= ((ContractSymbols(DeclarationSymbolId).DataTypeId And ConstBit) = 0)
                Dim As Integer FirstSharedStorage = Mutable AndAlso Enabled(6) AndAlso _
                    SeenSharedStorage(SymbolId) = 0
                If FirstSharedStorage Then SeenSharedStorage(SymbolId) = 1
                Dim As Integer PrivateItem = FirstSymbol AndAlso _
                    (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_PRIVATE) <> 0
                Dim As Integer GlobalApi = FirstSymbol AndAlso PrivateItem = 0 AndAlso _
                    ContractSymbols(.OwnerId).OriginText = "compiler" AndAlso _
                    Len(ContractSymbols(.OwnerId).NameText) = 0 AndAlso _
                    Schema20Choice(LTrim(Str(.ClassId)), "|1|2|3|13|")
                If FirstSharedStorage OrElse (PrivateItem AndAlso Enabled(8)) OrElse _
                    (GlobalApi AndAlso Enabled(9)) Then
                    Dim As AssignmentStorage Origin
                    Origin.LocationRow = Schema27Find("LOC", "binding", LTrim(Str(BindingOrdinal)), "range")
                    If Origin.LocationRow = 0 Then
                        Origin.LocationRow = Schema27Find("LOC", "statement", Schema27Value(StatementRow, 1), "opening-token")
                        Origin.MacroOriginRow = Schema27Find("MR", "statement", Schema27Value(StatementRow, 1), "start")
                    End If
                    Dim As FormalSpanFinding Site
                    If SelfAssignmentSite(Origin, Site, WorkLeft, FailureText) = 0 Then Exit Do
                    If FirstSharedStorage Then _
                        PrivateUseAppend Pending(), PendingCount, Site, "FBL-INC-006", "Public include defines shared mutable storage.", WorkLeft
                    If PrivateItem AndAlso Enabled(8) Then _
                        PrivateUseAppend Pending(), PendingCount, Site, "FBL-INC-008", "Private namespace declaration is introduced by a public include.", WorkLeft
                    If GlobalApi AndAlso Enabled(9) Then
                        Dim As Integer PrefixGroup
                        Select Case .ClassId
                        Case 1: PrefixGroup = 1
                        Case 2: PrefixGroup = 2
                        Case 3: PrefixGroup = 3
                        Case 13: PrefixGroup = 4
                        End Select
                        Dim As Integer Separator = InStr(.NameText, "_")
                        Dim As String NamePrefix
                        If Separator > 1 Then
                            NamePrefix = LCase(Left(.NameText, Separator - 1))
                        ElseIf PrefixGroup > 0 Then
                            NamePrefix = PublicIncludeCamelPrefix( _
                                Schema27Value(Files(Slot).FileRow, 2), .NameText)
                        End If
                        If PrefixGroup > 0 Then
                            If PrefixKnown(Slot, PrefixGroup) = 0 Then
                                PrefixKnown(Slot, PrefixGroup) = -1
                                PrefixText(Slot, PrefixGroup) = NamePrefix
                                PrefixSet(Slot, PrefixGroup) = "|" + NamePrefix + "|"
                                PrefixFirstApi(Slot, PrefixGroup) = Site
                            ElseIf NamePrefix <> PrefixText(Slot, PrefixGroup) Then
                                PrefixMismatch(Slot, PrefixGroup) = -1
                            End If
                            If InStr(PrefixSet(Slot, PrefixGroup), _
                                "|" + NamePrefix + "|") = 0 Then _
                                PrefixSet(Slot, PrefixGroup) += NamePrefix + "|"
                        End If
                    End If
                End If
            End With
        End If
NextHeaderBinding:
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As Integer = 1 To FileCount
        If Enabled(9) Then
            For PrefixGroup As Integer = 1 To 4
                If PrefixKnown(Slot, PrefixGroup) AndAlso _
                    (Len(PrefixText(Slot, PrefixGroup)) = 0 OrElse _
                    (PrefixMismatch(Slot, PrefixGroup) AndAlso _
                    PublicIncludePrefixSetMatchesPath( _
                        Schema27Value(Files(Slot).FileRow, 2), _
                        PrefixSet(Slot, PrefixGroup)) = 0)) Then
                    PrivateUseAppend Pending(), PendingCount, PrefixFirstApi(Slot, PrefixGroup), _
                        "FBL-INC-009", _
                        "Public global API has neither namespace ownership nor a consistent name prefix.", WorkLeft
                    Exit For
                End If
            Next PrefixGroup
        End If
    Next Slot
    ' Actual library directives are separate from ABI library declarations.
    ' Both are parser facts, including active conditional and macro contexts.
    RowIndex = Schema27First("K")
    Do While Enabled(7) AndAlso RowIndex > 0 AndAlso WorkLeft >= 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        Dim As String Key = Schema27Value(RowIndex, 3)
        If Left(Key, Len(HEADER_LIBRARY_PREFIX)) = HEADER_LIBRARY_PREFIX Then
            Dim As String Payload = Schema27Value(RowIndex, 4)
            Dim As LongInt SourceRow = Schema27Find("SRC", FblintTsvField(Payload, 0))
            Dim As Integer Slot = SourceSlots(SourceRow)
            If Slot > 0 AndAlso Files(Slot).IsHeader AndAlso Files(Slot).Guarded = 0 Then
                Dim As AssignmentStorage Origin
                Origin.LocationRow = Schema27Find("LOC", "source-context", FblintTsvField(Payload, 0), Key)
                Origin.MacroOriginRow = Schema27Find("MR", "source-context", FblintTsvField(Payload, 0), Key)
                Dim As FormalSpanFinding Site
                If SelfAssignmentSite(Origin, Site, WorkLeft, FailureText) = 0 Then Exit Do
                PrivateUseAppend Pending(), PendingCount, Site, "FBL-INC-007", "Unguarded include introduces a library or library search path.", WorkLeft
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Enabled(7) AndAlso Len(FailureText) = 0 Then
        Dim As AbiPolicyInput Headers()
        Dim As LongInt HeaderCount
        If IndexAbiPolicyInputs(Headers(), HeaderCount) = 0 Then
            FailureText = "header library declaration coverage is incomplete"
        Else
            For Index As LongInt = 1 To HeaderCount
                WorkLeft -= 1: If WorkLeft < 0 Then Exit For
                With Headers(Index).Header
                    Dim As Integer Slot = SourceSlots(Schema27Find("SRC", LTrim(Str(.SourceId))))
                    If .HasLibrary = 0 OrElse Slot < 1 OrElse Files(Slot).IsHeader = 0 OrElse Files(Slot).Guarded Then Continue For
                    Dim As AssignmentStorage Origin
                    Origin.LocationRow = Schema27Find("LOC", "source-context", LTrim(Str(.SourceId)), Schema27Value(.PropertyRow, 3))
                    Origin.MacroOriginRow = Schema27Find("MR", "symbol", Schema27Value(.PropertyRow, 2), Schema27Value(.PropertyRow, 3))
                    Dim As FormalSpanFinding Site
                    If SelfAssignmentSite(Origin, Site, WorkLeft, FailureText) = 0 Then Exit For
                    PrivateUseAppend Pending(), PendingCount, Site, "FBL-INC-007", "Unguarded include declares an external library dependency.", WorkLeft
                End With
            Next Index
        End If
    End If
    If WorkLeft < 0 Then FailureText = "public include traversal budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount Then
        BeginFindingPublicationPlan WorkLeft
        For Index As LongInt = 0 To PendingCount - 1
            With Pending(Index)
                If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText) = 0 Then Exit For
            End With
        Next Index
        If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: public include publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Index As LongInt = 0 To PendingCount - 1
        With Pending(Index)
            Dim As String CategoryText = IIf(.RuleId = "FBL900", "preprocessor", "inc")
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText, CategoryText
        End With
    Next Index
End Sub

#EndIf
' end of fb_linter_public_include_rules.bi
