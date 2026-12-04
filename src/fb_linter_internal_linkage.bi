' Project: fb-linter linkage analysis
' File: fb_linter_internal_linkage.bi
' Purpose: Review public procedures whose observed use is local to one module.
' Responsibilities: Complete-root aggregation, ABI exclusions and safe reporting.
' This file intentionally does NOT rewrite linkage or infer an omitted build root.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.

#Ifndef FB_LINTER_INTERNAL_LINKAGE_BI
#Define FB_LINTER_INTERNAL_LINKAGE_BI

' -------------------------------------------------------------------------
' Bounded project state
' -------------------------------------------------------------------------

Const INTERNAL_LINKAGE_BUCKET_COUNT As LongInt = 4093
Const INTERNAL_LINKAGE_GROUP_LIMIT As LongInt = 100000
Const INTERNAL_LINKAGE_FINDING_LIMIT As LongInt = 10000
Const INTERNAL_LINKAGE_TEXT_LIMIT As LongInt = 32 * 1024 * 1024

Type InternalLinkageGroup
    KeyText As String
    FirstRootKey As String
    CandidateCount As LongInt
    MultipleRoots As Integer
    HasNonRootDeclaration As Integer
    HasExternalContract As Integer
    HasMacroUse As Integer
    HasUnsafeReference As Integer
    NextHash As LongInt
End Type

Type InternalLinkageCandidate
    GroupIndex As LongInt
    Site As FormalSpanFinding
End Type

Dim Shared As LongInt InternalLinkageBuckets(0 To INTERNAL_LINKAGE_BUCKET_COUNT - 1)
Dim Shared InternalLinkageGroups() As InternalLinkageGroup
Dim Shared InternalLinkageCandidates() As InternalLinkageCandidate
Dim Shared As LongInt InternalLinkageGroupCount
Dim Shared As LongInt InternalLinkageCandidateCount
Dim Shared As LongInt InternalLinkageExpectedRoots
Dim Shared As LongInt InternalLinkageAcceptedRoots
Dim Shared As LongInt InternalLinkageTextBytes
Dim Shared As Integer InternalLinkageFailed
Dim Shared As String InternalLinkageFailureText

Function InternalLinkageRunEnabled() As Integer
    Return SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-LINK-001", "design")
End Function

Private Sub InternalLinkageFail(ByRef FailureText As String)
    If InternalLinkageFailed = 0 Then InternalLinkageFailureText = FailureText
    InternalLinkageFailed = -1
End Sub

Private Function InternalLinkageHash(ByRef KeyText As String) As LongInt
    Dim As ULong HashValue = 2166136261u
    For Index As LongInt = 1 To Len(KeyText)
        HashValue Xor= Asc(Mid(KeyText, Index, 1))
        HashValue *= 16777619u
    Next Index
    Return CLng(HashValue Mod INTERNAL_LINKAGE_BUCKET_COUNT)
End Function

Private Function InternalLinkageGroupFor(ByRef KeyText As String, ByRef RootKey As String, _
    ByRef WorkLeft As LongInt) As LongInt
    WorkLeft -= Len(KeyText) + Len(RootKey) + 1
    If WorkLeft < 0 Then Return 0
    Dim As LongInt Bucket = InternalLinkageHash(KeyText)
    Dim As LongInt GroupIndex = InternalLinkageBuckets(Bucket)
    Do While GroupIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 OrElse GroupIndex > InternalLinkageGroupCount Then Return 0
        With InternalLinkageGroups(GroupIndex - 1)
            If .KeyText = KeyText Then
                If .FirstRootKey <> RootKey Then .MultipleRoots = -1
                Return GroupIndex
            End If
            GroupIndex = .NextHash
        End With
    Loop
    If InternalLinkageGroupCount >= INTERNAL_LINKAGE_GROUP_LIMIT OrElse _
       InternalLinkageTextBytes > INTERNAL_LINKAGE_TEXT_LIMIT - Len(KeyText) - Len(RootKey) Then Return 0
    If InternalLinkageGroupCount > UBound(InternalLinkageGroups) Then
        ReDim Preserve InternalLinkageGroups(0 To (UBound(InternalLinkageGroups) + 1) * 2 - 1)
    End If
    GroupIndex = InternalLinkageGroupCount + 1
    With InternalLinkageGroups(InternalLinkageGroupCount)
        .KeyText = KeyText
        .FirstRootKey = RootKey
        .NextHash = InternalLinkageBuckets(Bucket)
    End With
    InternalLinkageBuckets(Bucket) = GroupIndex
    InternalLinkageGroupCount += 1
    InternalLinkageTextBytes += Len(KeyText) + Len(RootKey)
    Return GroupIndex
End Function

' -------------------------------------------------------------------------
' Compiler-owned procedure identity
' -------------------------------------------------------------------------

Private Function InternalLinkageProcedureKey(ByVal ProcedureId As LongInt, _
    ByRef KeyText As String, ByRef WorkLeft As LongInt) As Integer
    Dim As String QualifiedName
    If DeniedApiQualifiedName(ProcedureId, QualifiedName, WorkLeft) = 0 Then Return 0
    With ContractSymbols(ProcedureId)
        KeyText = UCase(QualifiedName) + Chr(9) + .ProcedureKind + Chr(9) + _
            .CallingConvention + Chr(9) + LTrim(Str(.ReturnByRef)) + Chr(9) + _
            .TypeText + Chr(9) + LTrim(Str(.ExplicitCount))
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

Private Function InternalLinkageObservableProcedure(ByVal ProcedureId As LongInt) As Integer
    If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(ProcedureId)
        If .CanonicalId <> ProcedureId OrElse .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
           .OriginText <> "source" OrElse (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_PRIVATE) <> 0 Then Return 0
        If .ProcedureKind <> "sub" AndAlso .ProcedureKind <> "function" Then Return 0
    End With
    Return -1
End Function

Private Function InternalLinkageCandidateProcedure(ByVal ProcedureId As LongInt) As Integer
    If InternalLinkageObservableProcedure(ProcedureId) = 0 Then Return 0
    With ContractSymbols(ProcedureId)
        If ((.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_PUBLIC) = 0 AndAlso .VisibilityText <> "public") OrElse _
           (.Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXPORT)) <> 0 OrElse Len(.AliasText) > 0 Then Return 0
        If (.ProcedureAttributes And (FBLINT_SEMANTIC_PROC_ATTRIB_OVERLOADED Or _
            FBLINT_SEMANTIC_PROC_ATTRIB_METHOD Or FBLINT_SEMANTIC_PROC_ATTRIB_CONSTRUCTOR Or _
            FBLINT_SEMANTIC_PROC_ATTRIB_DESTRUCTOR1 Or FBLINT_SEMANTIC_PROC_ATTRIB_OPERATOR Or _
            FBLINT_SEMANTIC_PROC_ATTRIB_PROPERTY Or FBLINT_SEMANTIC_PROC_ATTRIB_VIRTUAL Or _
            FBLINT_SEMANTIC_PROC_ATTRIB_ABSTRACT Or FBLINT_SEMANTIC_PROC_ATTRIB_DESTRUCTOR0)) <> 0 OrElse _
           .OverrideId <> 0 OrElse .VirtualSlot <> 0 Then Return 0
    End With
    Return -1
End Function

Private Function InternalLinkageDefinitionSite(ByVal ProcedureId As LongInt, ByRef RootKey As String, _
    ByRef Site As FormalSpanFinding, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt DeclarationLink = ContractSymbols(ProcedureId).FirstDeclaration
    Dim As LongInt Visits
    Do While DeclarationLink > 0
        WorkLeft -= 1
        Visits += 1
        Dim As LongInt DeclarationIndex = DeclarationLink - 1
        If WorkLeft < 0 OrElse DeclarationIndex < 0 OrElse DeclarationIndex >= ContractDeclarationCount OrElse _
           Visits > ContractDeclarationCount Then Return 0
        With ContractDeclarations(DeclarationIndex)
            If ComparablePath(.SourcePath) = RootKey AndAlso _
               .LineNumber = ContractSymbols(ProcedureId).BodyStartLine Then
                Site.Path = .SourcePath
                Site.LineNumber = CInt(.LineNumber)
                Site.ColumnNumber = CInt(.StartColumn + 1)
                Site.NameText = ContractSymbols(ProcedureId).NameText
                Return (Site.LineNumber > 0 AndAlso Site.LineNumber <= CONSTRUCT_METRIC_POSITION_LIMIT AndAlso _
                    Site.ColumnNumber > 0 AndAlso Site.ColumnNumber < CONSTRUCT_METRIC_POSITION_LIMIT)
            End If
            DeclarationLink = .NextDeclaration
        End With
    Loop
    Return 0
End Function

' -------------------------------------------------------------------------
' Per-root collection
' -------------------------------------------------------------------------

Sub InternalLinkageBeginRun()
    For Bucket As LongInt = 0 To INTERNAL_LINKAGE_BUCKET_COUNT - 1
        InternalLinkageBuckets(Bucket) = 0
    Next Bucket
    ReDim InternalLinkageGroups(0 To 31)
    ReDim InternalLinkageCandidates(0 To 31)
    InternalLinkageGroupCount = 0
    InternalLinkageCandidateCount = 0
    InternalLinkageAcceptedRoots = 0
    InternalLinkageTextBytes = 0
    InternalLinkageFailed = 0
    InternalLinkageFailureText = ""
    InternalLinkageExpectedRoots = 0
    If InternalLinkageRunEnabled() = 0 Then Exit Sub
    If Len(Options.SemanticRoot) > 0 Then
        InternalLinkageExpectedRoots = 1
    Else
        For SourceIndex As LongInt = 0 To SourcePathCount - 1
            If FileExtensionLower(SourcePaths(SourceIndex)) = ".bas" Then InternalLinkageExpectedRoots += 1
        Next SourceIndex
    End If
    If InternalLinkageExpectedRoots < 1 Then
        Dim As String FailureText = "internal-linkage analysis has no supplied compilation root"
        InternalLinkageFail FailureText
    End If
End Sub

Sub RunInternalLinkageChecks(ByRef RootPath As String)
    If InternalLinkageRunEnabled() = 0 OrElse InternalLinkageFailed Then Exit Sub
    If FileExtensionLower(RootPath) <> ".bas" Then Exit Sub
    Dim As String RootKey = ComparablePath(RootPath)
    If ComparablePath(FblintSemanticAnalyzedFile) <> RootKey Then
        Dim As String FailureText = "internal-linkage model does not own supplied root " + RootPath
        InternalLinkageFail FailureText
        Exit Sub
    End If
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        Dim As String FailureText = "internal-linkage analysis requires a complete current compiler model"
        InternalLinkageFail FailureText
        Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String ModuleText = LTrim(Str(ModuleOrdinal))
        If Schema27Value(Schema27Find("CAP", ModuleText, "lowered-ast"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", ModuleText, "macro-reference-origins"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", ModuleText, "procedure-abi-policy-inputs"), 3) <> "available" Then
            Dim As String FailureText = "internal-linkage compiler observations are unavailable for " + RootPath
            InternalLinkageFail FailureText
            Exit Sub
        End If
    Next ModuleOrdinal

    Dim As LongInt WorkLeft = FormalSpanWorkBudget()
    Dim As Integer MacroReferences(), UnsafeReferences(), ExternalContracts()
    ReDim MacroReferences(0 To UBound(ContractSymbols))
    ReDim UnsafeReferences(0 To UBound(ContractSymbols))
    ReDim ExternalContracts(0 To UBound(ContractSymbols))
    UnusedArgumentCallbackTargets UnsafeReferences(), WorkLeft
    If WorkLeft < 0 Then
        Dim As String FailureText = "internal-linkage reference budget exceeded for " + RootPath
        InternalLinkageFail FailureText
        Exit Sub
    End If

    Dim As LongInt RowIndex = Schema27First("MR")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Do
        If Schema27Value(RowIndex, 1) = "symbol" Then
            Dim As LongInt SymbolId = Schema27Number(RowIndex, 2)
            If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then
                Dim As String FailureText = "internal-linkage macro identity is invalid for " + RootPath
                InternalLinkageFail FailureText
                Exit Sub
            End If
            SymbolId = ContractSymbols(SymbolId).CanonicalId
            If SymbolId > 0 AndAlso SymbolId <= UBound(ContractSymbols) Then MacroReferences(SymbolId) = -1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 Then
        Dim As String FailureText = "internal-linkage macro budget exceeded for " + RootPath
        InternalLinkageFail FailureText
        Exit Sub
    End If

    Dim As AbiPolicyInput Policies()
    Dim As LongInt PolicyCount
    If IndexAbiPolicyInputs(Policies(), PolicyCount) = 0 Then
        Dim As String FailureText = "internal-linkage ABI coverage is incomplete for " + RootPath
        InternalLinkageFail FailureText
        Exit Sub
    End If
    For PolicyIndex As LongInt = 1 To PolicyCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        With Policies(PolicyIndex)
            Dim As LongInt SymbolId = Schema27Number(.Header.SymbolRow, 1)
            If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then
                Dim As String FailureText = "internal-linkage ABI identity is invalid for " + RootPath
                InternalLinkageFail FailureText
                Exit Sub
            End If
            SymbolId = ContractSymbols(SymbolId).CanonicalId
            If SymbolId > 0 AndAlso SymbolId <= UBound(ExternalContracts) Then
                If .Header.HasLibrary OrElse .Header.HasAlias OrElse .HasWrittenConvention Then _
                    ExternalContracts(SymbolId) = -1
            End If
        End With
    Next PolicyIndex
    If WorkLeft < 0 Then
        Dim As String FailureText = "internal-linkage ABI budget exceeded for " + RootPath
        InternalLinkageFail FailureText
        Exit Sub
    End If

    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    For ProcedureId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        If InternalLinkageObservableProcedure(ProcedureId) = 0 Then Continue For
        Dim As String KeyText
        If InternalLinkageProcedureKey(ProcedureId, KeyText, WorkLeft) = 0 Then Exit For
        Dim As LongInt GroupIndex = InternalLinkageGroupFor(KeyText, RootKey, WorkLeft)
        If GroupIndex = 0 Then Exit For
        With InternalLinkageGroups(GroupIndex - 1)
            If MacroReferences(ProcedureId) Then .HasMacroUse = -1
            If UnsafeReferences(ProcedureId) Then .HasUnsafeReference = -1
            If ExternalContracts(ProcedureId) OrElse Len(ContractSymbols(ProcedureId).AliasText) OrElse _
               (ContractSymbols(ProcedureId).Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or _
                FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXPORT)) <> 0 Then .HasExternalContract = -1
            Dim As LongInt DeclarationLink = ContractSymbols(ProcedureId).FirstDeclaration
            Dim As LongInt DeclarationVisits
            Do While DeclarationLink > 0
                WorkLeft -= 1
                DeclarationVisits += 1
                Dim As LongInt DeclarationIndex = DeclarationLink - 1
                If WorkLeft < 0 OrElse DeclarationIndex < 0 OrElse DeclarationIndex >= ContractDeclarationCount OrElse _
                   DeclarationVisits > ContractDeclarationCount Then Exit Do
                Dim As String DeclarationPath = ContractDeclarations(DeclarationIndex).SourcePath
                If FileExtensionLower(DeclarationPath) <> ".bas" OrElse ComparablePath(DeclarationPath) <> RootKey Then _
                    .HasNonRootDeclaration = -1
                DeclarationLink = ContractDeclarations(DeclarationIndex).NextDeclaration
            Loop
        End With
        If WorkLeft < 0 Then Exit For
        If InternalLinkageCandidateProcedure(ProcedureId) = 0 Then Continue For
        If ComparablePath(ContractSymbols(ProcedureId).BodySourcePath) <> RootKey OrElse _
           ContractSymbols(ProcedureId).BodyStartLine < 1 OrElse ContractSymbols(ProcedureId).BodyHasOpaqueCode Then Continue For
        Dim As FormalSpanFinding Site
        If InternalLinkageDefinitionSite(ProcedureId, RootKey, Site, WorkLeft) = 0 Then Exit For
        Dim As LongInt FileRow = Schema27First("FILE")
        Do While FileRow > 0 AndAlso ComparablePath(Schema27Value(FileRow, 2)) <> ComparablePath(Site.Path)
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit Do
            FileRow = Schema27Rows(FileRow).NextTag
        Loop
        Dim As String FailureText
        If WorkLeft < 0 OrElse FileRow = 0 OrElse _
           VerifyFormalSpanFile(FileRow, VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then Exit For
        If InternalLinkageCandidateCount >= INTERNAL_LINKAGE_FINDING_LIMIT Then Exit For
        If InternalLinkageCandidateCount > UBound(InternalLinkageCandidates) Then
            ReDim Preserve InternalLinkageCandidates(0 To (UBound(InternalLinkageCandidates) + 1) * 2 - 1)
        End If
        InternalLinkageCandidates(InternalLinkageCandidateCount).GroupIndex = GroupIndex
        InternalLinkageCandidates(InternalLinkageCandidateCount).Site = Site
        InternalLinkageCandidateCount += 1
        InternalLinkageGroups(GroupIndex - 1).CandidateCount += 1
    Next ProcedureId
    If WorkLeft < 0 OrElse InternalLinkageCandidateCount >= INTERNAL_LINKAGE_FINDING_LIMIT Then
        Dim As String FailureText = "internal-linkage collection budget exceeded for " + RootPath
        InternalLinkageFail FailureText
        Exit Sub
    End If
    InternalLinkageAcceptedRoots += 1
End Sub

' -------------------------------------------------------------------------
' Atomic project publication
' -------------------------------------------------------------------------

Sub InternalLinkageFinishRun()
    If InternalLinkageRunEnabled() = 0 Then Exit Sub
    If InternalLinkageFailed OrElse InternalLinkageAcceptedRoots <> InternalLinkageExpectedRoots Then
        Dim As String FailureText = InternalLinkageFailureText
        If Len(FailureText) = 0 Then FailureText = "internal-linkage analysis did not accept every supplied compilation root"
        RecordAnalysisFailure "fb-linter: " + FailureText
        Exit Sub
    End If
    Dim As LongInt WorkLeft = 1000000 + InternalLinkageCandidateCount * 32
    Dim As String RuleId = "FBL-LINK-001"
    Dim As Integer PublishCandidate()
    ReDim PublishCandidate(0 To InternalLinkageCandidateCount)
    ConstantInitializeReporting
    For CandidateIndex As LongInt = 0 To InternalLinkageCandidateCount - 1
        Dim As LongInt GroupIndex = InternalLinkageCandidates(CandidateIndex).GroupIndex
        If GroupIndex < 1 OrElse GroupIndex > InternalLinkageGroupCount Then
            RecordAnalysisFailure "fb-linter: internal-linkage candidate identity is invalid"
            Exit Sub
        End If
        With InternalLinkageGroups(GroupIndex - 1)
            If .CandidateCount <> 1 OrElse .MultipleRoots OrElse .HasNonRootDeclaration OrElse _
               .HasExternalContract OrElse .HasMacroUse OrElse .HasUnsafeReference Then Continue For
        End With
        Dim As Integer SuppressionComplete
        With InternalLinkageCandidates(CandidateIndex).Site
            If ConstantIncludedSuppressed(.Path, .LineNumber, RuleId, @SuppressionComplete) = 0 Then _
                PublishCandidate(CandidateIndex) = -1
        End With
        If SuppressionComplete = 0 Then
            RecordAnalysisFailure "fb-linter: internal-linkage suppression source is unavailable"
            Exit Sub
        End If
    Next CandidateIndex
    If InternalLinkageCandidateCount > 0 Then
        BeginFindingPublicationPlan WorkLeft
        For CandidateIndex As LongInt = 0 To InternalLinkageCandidateCount - 1
            If PublishCandidate(CandidateIndex) = 0 Then Continue For
            Dim As LongInt GroupIndex = InternalLinkageCandidates(CandidateIndex).GroupIndex
            With InternalLinkageCandidates(CandidateIndex).Site
                Dim As String MessageText = "Public procedure '" + .NameText + _
                    "' is referenced only within its defining compilation unit in the supplied roots; " + _
                    "consider Private after confirming the build graph is complete."
                If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, MessageText) = 0 Then Exit For
            End With
        Next CandidateIndex
        If FinishFindingPublicationPlan() = 0 Then
            RecordAnalysisFailure "fb-linter: internal-linkage finding publication budget exceeded"
            Exit Sub
        End If
    End If
    For CandidateIndex As LongInt = 0 To InternalLinkageCandidateCount - 1
        If PublishCandidate(CandidateIndex) = 0 Then Continue For
        Dim As LongInt GroupIndex = InternalLinkageCandidates(CandidateIndex).GroupIndex
        With InternalLinkageCandidates(CandidateIndex).Site
            Dim As String MessageText = "Public procedure '" + .NameText + _
                "' is referenced only within its defining compilation unit in the supplied roots; " + _
                "consider Private after confirming the build graph is complete."
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, MessageText, "design"
        End With
    Next CandidateIndex
End Sub

#EndIf
' end of fb_linter_internal_linkage.bi
