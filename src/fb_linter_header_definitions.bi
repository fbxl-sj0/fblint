' Project: fb-linter header definition analysis
' File: fb_linter_header_definitions.bi
' Purpose: Find externally linked definitions emitted by several compilation roots.
' Responsibilities: Complete-root aggregation, linkage filtering and atomic reporting.
' This file intentionally does NOT move definitions or infer an omitted build root.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.

#Ifndef FB_LINTER_HEADER_DEFINITIONS_BI
#Define FB_LINTER_HEADER_DEFINITIONS_BI

' -------------------------------------------------------------------------
' Bounded project state
' -------------------------------------------------------------------------

Const HEADER_DEFINITION_BUCKET_COUNT As LongInt = 4093
Const HEADER_DEFINITION_GROUP_LIMIT As LongInt = 100000
Const HEADER_DEFINITION_FINDING_LIMIT As LongInt = 10000
Const HEADER_DEFINITION_TEXT_LIMIT As LongInt = 32 * 1024 * 1024
Const HEADER_DEFINITION_COMMON_ATTRIBUTE As LongInt = &H8
Const HEADER_DEFINITION_REFERENCE_ATTRIBUTE As LongInt = &H40000

Type HeaderDefinitionGroup
    KeyText As String
    LastRootKey As String
    RootCount As LongInt
    KindText As String
    NameText As String
    Site As FormalSpanFinding
    NextHash As LongInt
End Type

Dim Shared As LongInt HeaderDefinitionBuckets(0 To HEADER_DEFINITION_BUCKET_COUNT - 1)
Dim Shared HeaderDefinitionGroups() As HeaderDefinitionGroup
Dim Shared As LongInt HeaderDefinitionGroupCount
Dim Shared As LongInt HeaderDefinitionExpectedRoots
Dim Shared As LongInt HeaderDefinitionAcceptedRoots
Dim Shared As LongInt HeaderDefinitionTextBytes
Dim Shared As LongInt HeaderDefinitionStartingErrors
Dim Shared As Integer HeaderDefinitionFailed
Dim Shared As String HeaderDefinitionFailureText

Function HeaderDefinitionRunEnabled() As Integer
    Return SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-INC-023", "inc")
End Function

Private Sub HeaderDefinitionFail(ByRef FailureText As String)
    If HeaderDefinitionFailed = 0 Then HeaderDefinitionFailureText = FailureText
    HeaderDefinitionFailed = -1
End Sub

Private Function HeaderDefinitionHash(ByRef KeyText As String) As LongInt
    Dim As ULong HashValue = 2166136261u
    For Index As LongInt = 1 To Len(KeyText)
        HashValue Xor= Asc(Mid(KeyText, Index, 1))
        HashValue *= 16777619u
    Next Index
    Return CLng(HashValue Mod HEADER_DEFINITION_BUCKET_COUNT)
End Function

Private Function HeaderDefinitionGroupFor(ByRef KeyText As String, ByRef RootKey As String, _
    ByRef KindText As String, ByRef NameText As String, ByRef Site As FormalSpanFinding, _
    ByRef WorkLeft As LongInt) As LongInt
    WorkLeft -= Len(KeyText) + Len(RootKey) + Len(KindText) + Len(NameText) + 1
    If WorkLeft < 0 Then Return 0
    Dim As LongInt Bucket = HeaderDefinitionHash(KeyText)
    Dim As LongInt GroupIndex = HeaderDefinitionBuckets(Bucket)
    Do While GroupIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 OrElse GroupIndex > HeaderDefinitionGroupCount Then Return 0
        With HeaderDefinitionGroups(GroupIndex - 1)
            If .KeyText = KeyText Then
                If .LastRootKey <> RootKey Then
                    .LastRootKey = RootKey
                    .RootCount += 1
                End If
                Return GroupIndex
            End If
            GroupIndex = .NextHash
        End With
    Loop
    Dim As LongInt AddedBytes = Len(KeyText) + Len(RootKey) + Len(KindText) + Len(NameText) + _
        Len(Site.Path) + Len(Site.NameText)
    If HeaderDefinitionGroupCount >= HEADER_DEFINITION_GROUP_LIMIT OrElse _
       AddedBytes > HEADER_DEFINITION_TEXT_LIMIT - HeaderDefinitionTextBytes Then Return 0
    If HeaderDefinitionGroupCount > UBound(HeaderDefinitionGroups) Then
        ReDim Preserve HeaderDefinitionGroups(0 To (UBound(HeaderDefinitionGroups) + 1) * 2 - 1)
    End If
    GroupIndex = HeaderDefinitionGroupCount + 1
    With HeaderDefinitionGroups(HeaderDefinitionGroupCount)
        .KeyText = KeyText
        .LastRootKey = RootKey
        .RootCount = 1
        .KindText = KindText
        .NameText = NameText
        .Site = Site
        .NextHash = HeaderDefinitionBuckets(Bucket)
    End With
    HeaderDefinitionBuckets(Bucket) = GroupIndex
    HeaderDefinitionGroupCount += 1
    HeaderDefinitionTextBytes += AddedBytes
    Return GroupIndex
End Function

' -------------------------------------------------------------------------
' Compiler-owned definition identity
' -------------------------------------------------------------------------

Private Function HeaderDefinitionProcedureKey(ByVal ProcedureId As LongInt, _
    ByRef Site As FormalSpanFinding, ByRef KeyText As String, ByRef NameText As String, _
    ByRef WorkLeft As LongInt) As Integer
    With ContractSymbols(ProcedureId)
        If Len(.NameText) Then
            If DeniedApiQualifiedName(ProcedureId, NameText, WorkLeft) = 0 Then Return 0
        Else
            ' Constructors, destructors and operators have no ordinary symbol
            ' spelling. Their owning type and compiler procedure kind provide
            ' a stable diagnostic identity; attributes distinguish operators.
            If .ProcedureKind <> "constructor" AndAlso .ProcedureKind <> "destructor" AndAlso _
               .ProcedureKind <> "operator" Then Return 0
            If AncestorQualifiedName(.OwnerId, NameText, WorkLeft, -1) = 0 Then Return 0
            NameText += "." + .ProcedureKind
        End If
        KeyText = ComparablePath(Site.Path) + Chr(9) + LTrim(Str(Site.LineNumber)) + Chr(9) + _
            LTrim(Str(Site.ColumnNumber)) + Chr(9) + "procedure" + Chr(9) + UCase(NameText) + Chr(9) + _
            .ProcedureKind + Chr(9) + .CallingConvention + Chr(9) + LTrim(Str(.ReturnByRef)) + Chr(9) + _
            .TypeText + Chr(9) + LTrim(Str(.ExplicitCount)) + Chr(9) + LTrim(Str(.Attributes))
        Dim As LongInt ParameterIndex = .FirstParameter - 1
        Dim As LongInt ParameterVisits
        Do While ParameterIndex >= 0
            WorkLeft -= 1
            ParameterVisits += 1
            If WorkLeft < 0 OrElse ParameterIndex >= ContractParameterCount OrElse _
               ParameterVisits > ContractParameterCount Then Return 0
            With ContractParameters(ParameterIndex)
                If .SymbolId < 1 OrElse .SymbolId > UBound(ContractSymbols) Then Return 0
                KeyText += Chr(9) + LTrim(Str(.Ordinal)) + ":" + .ModeText + ":" + _
                    ContractSymbols(.SymbolId).TypeText
                ParameterIndex = .NextParameter - 1
            End With
        Loop
    End With
    WorkLeft -= Len(KeyText)
    Return (WorkLeft >= 0)
End Function

Private Function HeaderDefinitionVariableName(ByVal SymbolId As LongInt, _
    ByRef NameText As String, ByRef WorkLeft As LongInt) As Integer
    Dim As String OwnerName
    With ContractSymbols(SymbolId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse Len(.NameText) = 0 OrElse _
           DeniedApiPath(.NameText) = 0 Then Return 0
        NameText = .NameText
        If .OwnerId > 0 AndAlso AncestorQualifiedName(.OwnerId, OwnerName, WorkLeft, -1) = 0 Then
            WorkLeft = -1
            Return 0
        End If
    End With
    If Len(OwnerName) Then NameText = OwnerName + "." + NameText
    Return -1
End Function

Private Function HeaderDefinitionProcedureEligible(ByVal ProcedureId As LongInt) As Integer
    If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(ProcedureId)
        If .CanonicalId <> ProcedureId OrElse .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
           .OriginText <> "source" OrElse .ProcedureKind = "procedure-pointer" OrElse _
           .BodyStartLine < 1 OrElse HeaderPathHasExtension(.BodySourcePath, "bi;inc") = 0 Then Return 0
        If .OwnerId < 1 OrElse .OwnerId > UBound(ContractSymbols) Then Return 0
        ' PRIVATE controls module linkage for namespace procedures. A private
        ' member is only an access restriction; its out-of-type body still
        ' emits a strong external symbol and must remain eligible.
        If ContractSymbols(.OwnerId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_NAMESPACE AndAlso _
           (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_PRIVATE) <> 0 Then Return 0
    End With
    Return -1
End Function

Private Function HeaderDefinitionVariableEligible(ByVal SymbolId As LongInt) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        If .CanonicalId <> SymbolId OrElse .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
           .OriginText <> "source" OrElse .OwnerId < 1 OrElse .OwnerId > UBound(ContractSymbols) Then Return 0
        If ContractSymbols(.OwnerId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_NAMESPACE Then Return 0
        If (.Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PUBLIC)) <> _
            (FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PUBLIC) Then Return 0
        ' FBC marks every module-scope variable STATIC to describe storage
        ' duration. PUBLIC, rather than STATIC, distinguishes the externally
        ' linked definition from an ordinary module-local DIM SHARED.
        If (.Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_PRIVATE Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or _
            HEADER_DEFINITION_COMMON_ATTRIBUTE Or HEADER_DEFINITION_REFERENCE_ATTRIBUTE)) <> 0 Then Return 0
    End With
    Return -1
End Function

Private Function HeaderDefinitionDeclarationSite(ByVal SymbolId As LongInt, ByVal StatementId As LongInt, _
    ByRef BodyPath As String, ByVal BodyLine As LongInt, ByRef Site As FormalSpanFinding, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt DeclarationLink = ContractSymbols(SymbolId).FirstDeclaration
    Dim As LongInt Visits
    Do While DeclarationLink > 0
        WorkLeft -= 1
        Visits += 1
        Dim As LongInt DeclarationIndex = DeclarationLink - 1
        If WorkLeft < 0 OrElse DeclarationIndex < 0 OrElse DeclarationIndex >= ContractDeclarationCount OrElse _
           Visits > ContractDeclarationCount Then Return 0
        With ContractDeclarations(DeclarationIndex)
            If (StatementId = 0 OrElse .StatementId = StatementId) AndAlso _
               (Len(BodyPath) = 0 OrElse ComparablePath(.SourcePath) = ComparablePath(BodyPath)) AndAlso _
               (BodyLine = 0 OrElse .LineNumber = BodyLine) Then
                Site.Path = .SourcePath
                Site.LineNumber = CInt(.LineNumber)
                Site.ColumnNumber = CInt(.StartColumn + 1)
                Site.NameText = ContractSymbols(SymbolId).NameText
                Return (Site.LineNumber > 0 AndAlso Site.LineNumber <= CONSTRUCT_METRIC_POSITION_LIMIT AndAlso _
                    Site.ColumnNumber > 0 AndAlso Site.ColumnNumber < CONSTRUCT_METRIC_POSITION_LIMIT)
            End If
            DeclarationLink = .NextDeclaration
        End With
    Loop
    Return 0
End Function

Private Function HeaderDefinitionProcedureSite(ByVal SymbolId As LongInt, ByVal StatementRow As LongInt, _
    ByRef BodyPath As String, ByVal BodyLine As LongInt, ByRef Site As FormalSpanFinding, _
    ByRef WorkLeft As LongInt) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse StatementRow < 1 OrElse StatementRow > UBound(Schema27Rows) Then Return 0
    Dim As LongInt LocationRow = Schema27Find("LOC", "statement", _
        Schema27Value(StatementRow, 1), "opening-token")
    If Schema27Value(LocationRow, 11) <> "mapped" Then Return 0
    Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
    If FileRow < 1 OrElse FileRow > UBound(Schema27Rows) Then Return 0
    Site.Path = Schema27Value(FileRow, 2)
    Site.LineNumber = CInt(Schema27Number(LocationRow, 5))
    Site.ColumnNumber = CInt(Schema27Number(LocationRow, 6) + 1)
    Site.NameText = ContractSymbols(SymbolId).NameText
    If ComparablePath(Site.Path) <> ComparablePath(BodyPath) OrElse _
       Site.LineNumber <> BodyLine Then Return 0
    Return (Site.LineNumber > 0 AndAlso Site.LineNumber <= CONSTRUCT_METRIC_POSITION_LIMIT AndAlso _
        Site.ColumnNumber > 0 AndAlso Site.ColumnNumber < CONSTRUCT_METRIC_POSITION_LIMIT)
End Function

Private Function HeaderDefinitionMacroGenerated(ByVal SymbolId As LongInt, _
    ByVal StatementRow As LongInt, ByRef PropertyKey As String) As Integer
    Dim As String StatementText = Schema27Value(StatementRow, 1)
    If Schema27Find("MR", "statement", StatementText, "start") > 0 Then Return -1
    Return Schema27Find("MR", "symbol", LTrim(Str(SymbolId)), PropertyKey) > 0
End Function

Private Function HeaderDefinitionVerifySite(ByRef Site As FormalSpanFinding, _
    VerifiedFiles() As LongInt, ByRef FileCount As Integer, ByRef ByteCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt FileRow = Schema27First("FILE")
    Do While FileRow > 0 AndAlso ComparablePath(Schema27Value(FileRow, 2)) <> ComparablePath(Site.Path)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        FileRow = Schema27Rows(FileRow).NextTag
    Loop
    If FileRow = 0 Then FailureText = "header definition has no physical file receipt": Return 0
    Return VerifyFormalSpanFile(FileRow, VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText)
End Function

' -------------------------------------------------------------------------
' Run lifecycle and per-root collection
' -------------------------------------------------------------------------

Sub HeaderDefinitionBeginRun()
    For Bucket As LongInt = 0 To HEADER_DEFINITION_BUCKET_COUNT - 1
        HeaderDefinitionBuckets(Bucket) = 0
    Next Bucket
    ReDim HeaderDefinitionGroups(0 To 31)
    HeaderDefinitionGroupCount = 0
    HeaderDefinitionAcceptedRoots = 0
    HeaderDefinitionTextBytes = 0
    HeaderDefinitionFailed = 0
    HeaderDefinitionFailureText = ""
    HeaderDefinitionStartingErrors = OperationalErrorCount
    HeaderDefinitionExpectedRoots = 0
    If HeaderDefinitionRunEnabled() = 0 Then Exit Sub
    If Len(Options.SemanticRoot) > 0 Then
        HeaderDefinitionExpectedRoots = 1
    Else
        For SourceIndex As LongInt = 0 To SourcePathCount - 1
            If FileExtensionLower(SourcePaths(SourceIndex)) = ".bas" Then _
                HeaderDefinitionExpectedRoots += 1
        Next SourceIndex
    End If
    If HeaderDefinitionExpectedRoots < 1 Then
        Dim As String FailureText = "header-definition analysis has no supplied compilation root"
        HeaderDefinitionFail FailureText
    End If
End Sub

Sub RunHeaderDefinitionChecks(ByRef RootPath As String)
    If HeaderDefinitionRunEnabled() = 0 OrElse HeaderDefinitionFailed Then Exit Sub
    If FileExtensionLower(RootPath) <> ".bas" Then Exit Sub
    Dim As String RootKey = ComparablePath(RootPath)
    If ComparablePath(FblintSemanticAnalyzedFile) <> RootKey Then
        Dim As String FailureText = "header-definition model does not own supplied root " + RootPath
        HeaderDefinitionFail FailureText
        Exit Sub
    End If
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        Dim As String FailureText = "header-definition analysis requires a complete current compiler model"
        HeaderDefinitionFail FailureText
        Exit Sub
    End If
    Dim As String Capabilities(0 To 2) = {"procedure-typing-inputs", _
        "declaration-typing-inputs", "macro-reference-origins"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For CapabilityIndex As Integer = 0 To UBound(Capabilities)
            If ExpressionReceiptCapability(ModuleOrdinal, Capabilities(CapabilityIndex)) = 0 Then
                Dim As String FailureText = "header-definition compiler observations are unavailable for " + RootPath
                HeaderDefinitionFail FailureText
                Exit Sub
            End If
        Next CapabilityIndex
    Next ModuleOrdinal

    Dim As ProcedureTypeInput Headers()
    Dim As LongInt HeaderCount
    Dim As DeclarationInputGroup Groups()
    Dim As DeclarationTypeInput Inputs()
    Dim As LongInt GroupCount, InputCount
    If IndexProcedureTypes(Headers(), HeaderCount) = 0 OrElse _
       IndexDeclarationTypes(Groups(), GroupCount, Inputs(), InputCount) = 0 Then
        Dim As String FailureText = "header-definition declaration coverage is incomplete for " + RootPath
        HeaderDefinitionFail FailureText
        Exit Sub
    End If

    Dim As LongInt WorkLeft = FormalSpanWorkBudget(), ByteCount
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    Dim As String ScanFailureText
    For HeaderIndex As LongInt = 1 To HeaderCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        With Headers(HeaderIndex)
            If .RoleText <> "definition" Then Continue For
            Dim As LongInt ProcedureId = Schema27Number(.SymbolRow, 1)
            If HeaderDefinitionProcedureEligible(ProcedureId) = 0 Then Continue For
            Dim As String PropertyKey = Schema27Value(.PropertyRow, 3)
            Dim As String IdentityText = Mid(PropertyKey, Len("procedure-typing-input:") + 1)
            Dim As String MacroKey = "procedure-abi-input:" + IdentityText
            If HeaderDefinitionMacroGenerated(ProcedureId, .StatementRow, MacroKey) Then Continue For
            Dim As FormalSpanFinding Site
            ' Statement opening tokens cover ordinary and special procedures.
            ' Constructor, destructor and operator definitions do not have an
            ' ordinary declaration binding in the semantic model.
            If HeaderDefinitionProcedureSite(ProcedureId, .StatementRow, _
               ContractSymbols(ProcedureId).BodySourcePath, ContractSymbols(ProcedureId).BodyStartLine, _
               Site, WorkLeft) = 0 Then
                ScanFailureText = "header-definition procedure location is incomplete for " + RootPath
                Exit For
            End If
            If HeaderDefinitionVerifySite(Site, VerifiedFiles(), FileCount, ByteCount, _
               WorkLeft, ScanFailureText) = 0 Then Exit For
            Dim As String KeyText, NameText
            If HeaderDefinitionProcedureKey(ProcedureId, Site, KeyText, NameText, WorkLeft) = 0 Then
                ScanFailureText = "header-definition procedure identity is incomplete for " + RootPath
                Exit For
            End If
            Dim As String KindText = "procedure"
            If HeaderDefinitionGroupFor(KeyText, RootKey, KindText, NameText, Site, WorkLeft) = 0 Then
                ScanFailureText = "header-definition procedure storage limit reached for " + RootPath
                Exit For
            End If
        End With
    Next HeaderIndex
    If WorkLeft < 0 OrElse Len(ScanFailureText) Then
        If Len(ScanFailureText) = 0 Then ScanFailureText = "header-definition procedure budget exceeded for " + RootPath
        HeaderDefinitionFail ScanFailureText
        Exit Sub
    End If

    For InputIndex As LongInt = 1 To InputCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        With Inputs(InputIndex)
            If .GroupSlot < 1 OrElse .GroupSlot > GroupCount OrElse _
               Groups(.GroupSlot).KindText <> "dim" Then Continue For
            Dim As LongInt SymbolId = Schema27Number(.SymbolRow, 1)
            If HeaderDefinitionVariableEligible(SymbolId) = 0 Then Continue For
            Dim As String PropertyKey = Schema27Value(.PropertyRow, 3)
            If HeaderDefinitionMacroGenerated(SymbolId, Groups(.GroupSlot).StatementRow, PropertyKey) Then Continue For
            Dim As String EmptyPath
            Dim As FormalSpanFinding Site
            Dim As LongInt StatementId = Schema27Number(Groups(.GroupSlot).StatementRow, 1)
            If HeaderDefinitionDeclarationSite(SymbolId, StatementId, EmptyPath, 0, Site, WorkLeft) = 0 Then
                ScanFailureText = "header-definition data location is incomplete for " + RootPath
                Exit For
            End If
            If HeaderPathHasExtension(Site.Path, "bi;inc") = 0 Then Continue For
            If HeaderDefinitionVerifySite(Site, VerifiedFiles(), FileCount, ByteCount, _
               WorkLeft, ScanFailureText) = 0 Then Exit For
            Dim As String NameText
            If HeaderDefinitionVariableName(SymbolId, NameText, WorkLeft) = 0 Then
                ScanFailureText = "header-definition data identity is incomplete for " + RootPath
                Exit For
            End If
            Dim As String KeyText = ComparablePath(Site.Path) + Chr(9) + _
                LTrim(Str(Site.LineNumber)) + Chr(9) + LTrim(Str(Site.ColumnNumber)) + Chr(9) + _
                "variable" + Chr(9) + UCase(NameText) + Chr(9) + ContractSymbols(SymbolId).TypeText
            WorkLeft -= Len(KeyText)
            Dim As String KindText = "variable"
            If WorkLeft < 0 OrElse _
               HeaderDefinitionGroupFor(KeyText, RootKey, KindText, NameText, Site, WorkLeft) = 0 Then
                ScanFailureText = "header-definition data storage limit reached for " + RootPath
                Exit For
            End If
        End With
    Next InputIndex
    If WorkLeft < 0 OrElse Len(ScanFailureText) Then
        If Len(ScanFailureText) = 0 Then ScanFailureText = "header-definition data budget exceeded for " + RootPath
        HeaderDefinitionFail ScanFailureText
        Exit Sub
    End If
    HeaderDefinitionAcceptedRoots += 1
End Sub

' -------------------------------------------------------------------------
' Atomic project publication
' -------------------------------------------------------------------------

Sub HeaderDefinitionFinishRun()
    If HeaderDefinitionRunEnabled() = 0 Then Exit Sub
    If HeaderDefinitionFailed OrElse HeaderDefinitionAcceptedRoots <> HeaderDefinitionExpectedRoots Then
        Dim As String FailureText = HeaderDefinitionFailureText
        If Len(FailureText) = 0 Then FailureText = "header-definition analysis did not accept every supplied compilation root"
        RecordAnalysisFailure "fb-linter: " + FailureText
        Exit Sub
    End If
    ' Source and scan-cache final audits run before this function. Any new
    ' operational error means the project snapshot is not safe to publish.
    If OperationalErrorCount <> HeaderDefinitionStartingErrors Then Exit Sub

    Dim As LongInt FindingCount, WorkLeft = 1000000 + HeaderDefinitionGroupCount * 32
    For GroupIndex As LongInt = 0 To HeaderDefinitionGroupCount - 1
        If HeaderDefinitionGroups(GroupIndex).RootCount >= 2 Then FindingCount += 1
    Next GroupIndex
    If FindingCount > HEADER_DEFINITION_FINDING_LIMIT Then
        RecordAnalysisFailure "fb-linter: header-definition finding limit exceeded"
        Exit Sub
    End If
    Dim As UByte PublishGroup()
    ReDim PublishGroup(0 To HeaderDefinitionGroupCount)
    ConstantInitializeReporting
    For GroupIndex As LongInt = 0 To HeaderDefinitionGroupCount - 1
        With HeaderDefinitionGroups(GroupIndex)
            If .RootCount < 2 Then Continue For
            Dim As Integer SuppressionComplete
            If ConstantIncludedSuppressed(.Site.Path, .Site.LineNumber, "FBL-INC-023", _
               @SuppressionComplete) = 0 Then PublishGroup(GroupIndex) = 1
            If SuppressionComplete = 0 Then
                RecordAnalysisFailure "fb-linter: header-definition suppression source is unavailable"
                Exit Sub
            End If
        End With
    Next GroupIndex
    BeginFindingPublicationPlan WorkLeft
    For GroupIndex As LongInt = 0 To HeaderDefinitionGroupCount - 1
        If PublishGroup(GroupIndex) = 0 Then Continue For
        With HeaderDefinitionGroups(GroupIndex)
            Dim As String SubjectText = IIf(.KindText = "procedure", "Procedure", "Public shared variable")
            Dim As String MessageText = SubjectText + " '" + .NameText + _
                "' is defined in this header and emitted by " + LTrim(Str(.RootCount)) + _
                " supplied compilation roots; move the definition to one .bas module and keep only its declaration in the header."
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, _
               "FBL-INC-023", MessageText) = 0 Then Exit For
        End With
    Next GroupIndex
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: header-definition finding publication budget exceeded"
        Exit Sub
    End If
    For GroupIndex As LongInt = 0 To HeaderDefinitionGroupCount - 1
        If PublishGroup(GroupIndex) = 0 Then Continue For
        With HeaderDefinitionGroups(GroupIndex)
            Dim As String SubjectText = IIf(.KindText = "procedure", "Procedure", "Public shared variable")
            Dim As String MessageText = SubjectText + " '" + .NameText + _
                "' is defined in this header and emitted by " + LTrim(Str(.RootCount)) + _
                " supplied compilation roots; move the definition to one .bas module and keep only its declaration in the header."
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, _
                "FBL-INC-023", MessageText, "inc"
        End With
    Next GroupIndex
End Sub

#EndIf
' end of fb_linter_header_definitions.bi
