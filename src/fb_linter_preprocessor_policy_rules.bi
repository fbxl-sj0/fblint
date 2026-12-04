' Project: fb-linter preprocessor and portability policies
' File: fb_linter_preprocessor_policy_rules.bi
' Purpose: Review accepted substitutions, configuration inputs and target boundaries.
' Responsibilities: Macro argument calls, IF arm escape, endian values and native ASM.
' This file intentionally does NOT parse BASIC source or replay preprocessing.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_PREPROCESSOR_POLICY_RULES_BI
#Define FB_LINTER_PREPROCESSOR_POLICY_RULES_BI
#Include Once "fb_linter_semantic_if_arms.bi"

Const PREPROCESSOR_POLICY_SEEN_INITIAL_CAPACITY As LongInt = 64
' The table stays at most half full and caps its 32-bit index array at 64 MiB.
Const PREPROCESSOR_POLICY_SEEN_MAX_CAPACITY As LongInt = 16777216

Private Function PreprocessorPolicyKnownTarget(ByVal NameText As String) As Integer
    NameText = UCase(NameText)
    Return Schema20Choice(NameText, _
        "|__FB_WIN32__|__FB_LINUX__|__FB_DOS__|__FB_JS__|__FB_ANDROID__|__FB_WII__|__FB_XBOX__|__FB_NUTTX__|" + _
        "__FB_DARWIN__|__FB_FREEBSD__|__FB_DRAGONFLY__|__FB_OPENBSD__|__FB_NETBSD__|__FB_CYGWIN__|__FB_UNIX__|" + _
        "__FB_ARM__|__FB_X86__|__FB_X86_64__|__FB_64BIT__|__FB_32BIT__|__FB_BIGENDIAN__|__FB_LITTLEENDIAN__|" + _
        "__FB_DEBUG__|__FB_MT__|__FB_FPU__|__FB_GCC__|__FB_CLANG__|__FB_BACKEND__|__FB_OUT_EXE__|_WIN32_WINNT|" + _
        "WINVER|_WIN32|_WIN64|")
End Function

' Names are an explicit convention for actual configuration inputs, not
' evidence that an arbitrary source word is a target check.
Private Function PreprocessorPolicyTargetName(ByVal NameText As String) As Integer
    NameText = UCase(NameText)
    Dim As String Names = "WIN32,WINDOWS,LINUX,DOS,UNIX,DARWIN,FREEBSD,OPENBSD,NETBSD,DRAGONFLY,CYGWIN,ANDROID,NUTTX,ARM,X86,BIGENDIAN,LITTLEENDIAN,CPU,TARGET,PLATFORM,OPERATING_SYSTEM,64BIT,32BIT"
    Return LineContainsAny(NameText, Names)
End Function

Private Sub PreprocessorPolicyAppend(ByRef Site As FormalSpanFinding, ByRef RuleId As String, ByRef MessageText As String, _
    Pending() As PrivateUseFinding, ByRef PendingCount As LongInt, SeenSlots() As Long, _
    ByRef SeenCapacity As Long, ByRef SeenCount As Long, ByRef WorkLeft As LongInt)
    If CompilerPolicySdkSource(Site.Path) Then Exit Sub

    ' Hash the same rule/path/line key used by the old scan, so duplicate
    ' findings still keep the first source site while lookup remains bounded.
    WorkLeft -= Len(Site.Path) + Len(RuleId) + 1
    If WorkLeft < 0 Then Exit Sub
    If SeenCount + 1 > SeenCapacity \ 2 Then
        If SeenCapacity >= PREPROCESSOR_POLICY_SEEN_MAX_CAPACITY Then WorkLeft = -1: Exit Sub
        SeenCapacity *= 2
        ReDim SeenSlots(0 To SeenCapacity - 1)
        For ExistingSlot As LongInt = 0 To PendingCount - 1
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit Sub
            Dim As String EmptyMessage
            Dim As Long HashValue = FblintFindingHashBucket( _
                Pending(ExistingSlot).Site.Path, Pending(ExistingSlot).Site.LineNumber, _
                0, Pending(ExistingSlot).RuleId, EmptyMessage)
            Dim As Long Bucket = HashValue And (SeenCapacity - 1)
            Do While SeenSlots(Bucket) <> 0
                WorkLeft -= 1
                If WorkLeft < 0 Then Exit Sub
                Bucket = (Bucket + 1) And (SeenCapacity - 1)
            Loop
            SeenSlots(Bucket) = ExistingSlot + 1
        Next ExistingSlot
    End If

    Dim As String EmptyMessage
    Dim As Long HashValue = FblintFindingHashBucket( _
        Site.Path, Site.LineNumber, 0, RuleId, EmptyMessage)
    Dim As Long Bucket = HashValue And (SeenCapacity - 1)
    Do While SeenSlots(Bucket) <> 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Dim As LongInt ExistingSlot = SeenSlots(Bucket) - 1
        With Pending(ExistingSlot)
            If .RuleId = RuleId AndAlso .Site.Path = Site.Path AndAlso _
               .Site.LineNumber = Site.LineNumber Then Exit Sub
        End With
        Bucket = (Bucket + 1) And (SeenCapacity - 1)
    Loop

    Dim As LongInt PreviousCount = PendingCount
    PrivateUseAppend Pending(), PendingCount, Site, RuleId, MessageText, WorkLeft
    If PendingCount <> PreviousCount Then
        SeenSlots(Bucket) = PendingCount
        SeenCount += 1
    End If
End Sub

Private Function PreprocessorPolicySameExpansion(ByVal Candidate As LongInt, ByVal Invocation As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    For Depth As Integer = 1 To SEMANTIC_EXPRESSION_MACRO_DEPTH
        WorkLeft -= 1: If WorkLeft < 0 OrElse Candidate = 0 Then Return 0
        If Candidate = Invocation Then Return -1
        Candidate = Schema27Number(Schema27Find("MI", LTrim(Str(Candidate))), 2)
    Next Depth
    WorkLeft = -1: Return 0
End Function

Private Function PreprocessorPolicyInArm(ByVal StatementRow As LongInt, ByVal ConstructId As LongInt, _
    ByVal ArmOrdinal As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt StatementId = Schema27Number(StatementRow, 1), BlockId = Schema27Number(StatementRow, 3)
    Do While BlockId > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If BlockId = ConstructId Then
            Dim As LongInt MemberRow = Schema27Find("K", "symbol", Schema27Value(StatementRow, 4), "if-arm-statement:" + LTrim(Str(StatementId)))
            Dim As String Payload = Schema27Value(MemberRow, 4)
            Return ValLng(FblintTsvField(Payload, 0)) = ConstructId AndAlso ValLng(FblintTsvField(Payload, 1)) = ArmOrdinal
        End If
        Dim As LongInt BlockRow = Schema27Find("BLK", LTrim(Str(BlockId)))
        StatementId = Schema27Number(BlockRow, 3)
        StatementRow = Schema27Find("ST", LTrim(Str(StatementId)))
        BlockId = Schema27Number(BlockRow, 2)
    Loop
    Return 0
End Function

Private Function PreprocessorPolicyExpressionSite(ByRef Fact As SemanticExpressionFact, ByRef Site As FormalSpanFinding, _
    SourceBytes() As String, VerifiedFiles() As LongInt, ByVal FileCount As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As SemanticExpressionOrigin Origin
    If SemanticExpressionGetOrigin(Fact, Origin, WorkLeft) = 0 Then FailureText = "preprocessor expression origin is unavailable": Return 0
    Dim As String AnchorText
    Return UnusedRoundingLocation(Origin.LocationRow, Site, AnchorText, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText)
End Function

Sub RunSemanticPreprocessorPolicyChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SemanticPreprocessorPolicyRulesEnabled() = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If ExpressionReceiptCapability(ModuleOrdinal, "macro-expression-token-inputs") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "preprocessor-identifier-inputs") = 0 Then
            RecordAnalysisFailure "fb-linter: preprocessor token inputs are unavailable for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = FormalSpanWorkBudget(), ByteCount
    Dim As String FailureText, SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As PrivateUseFinding Pending()
    Dim As LongInt PendingCount
    Dim As Long SeenCapacity = PREPROCESSOR_POLICY_SEEN_INITIAL_CAPACITY, SeenCount, SeenSlots()
    ReDim Pending(0 To 31)
    ReDim SeenSlots(0 To SeenCapacity - 1)
    Dim As UByte Unevaluated()
    Dim As LongInt MaxExpressionId, OriginHeads(), NextOrigins()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    Dim As UByte TargetInputs(), KnownInputs(), FeatureInputs(), ConfigurationInputs(), EndianHelpers()
    Dim As LongInt StatementBranches()
    ReDim TargetInputs(0 To Schema27RowCount), KnownInputs(0 To Schema27RowCount), FeatureInputs(0 To Schema27RowCount)
    ReDim ConfigurationInputs(0 To Schema27RowCount), StatementBranches(0 To Schema27RowCount)
    ReDim EndianHelpers(0 To Schema27RowCount)
    Dim As LongInt ActiveBranch, RowIndex
    For RowIndex = 1 To Schema27RowCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        Select Case Schema27Value(RowIndex, 0)
        Case "PPB": ActiveBranch = Schema27Number(RowIndex, 1)
        Case "PPE": ActiveBranch = Schema27Number(Schema27Find("PPB", Schema27Value(RowIndex, 1)), 2)
        Case "ST": StatementBranches(RowIndex) = ActiveBranch
        Case "PPT"
            Dim As LongInt BranchRow = Schema27Find("PPB", Schema27Value(RowIndex, 2))
            FeatureInputs(BranchRow) = 1
        Case "K"
            If Schema27Value(RowIndex, 1) <> "expression" OrElse Schema27Value(RowIndex, 3) <> "pp-identifier-name" Then Continue For
            Dim As String IdentityText = Schema27Value(RowIndex, 2)
            Dim As LongInt BranchRow = Schema27Find("PPB", Schema27Value(Schema27Find("K", "expression", IdentityText, "pp-identifier-branch"), 4))
            Dim As String NameText = Schema27Value(RowIndex, 4)
            ConfigurationInputs(BranchRow) = 1
            If PreprocessorPolicyKnownTarget(NameText) Then KnownInputs(BranchRow) = 1
            If PreprocessorPolicyTargetName(NameText) Then TargetInputs(BranchRow) = 1
        Case "MI"
            Dim As LongInt BranchRow = Schema27Find("PPB", Schema27Value(RowIndex, 6))
            If BranchRow = 0 Then Continue For
            Dim As LongInt DefinitionRow = Schema27Find("MD", Schema27Value(RowIndex, 3))
            Dim As String NameText = Schema27Value(DefinitionRow, 5)
            ConfigurationInputs(BranchRow) = 1
            If PreprocessorPolicyKnownTarget(NameText) Then KnownInputs(BranchRow) = 1
            If PreprocessorPolicyTargetName(NameText) Then TargetInputs(BranchRow) = 1
        Case "E"
            If Schema27Number(RowIndex, 8) <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then Continue For
            Dim As LongInt SymbolId = Schema27Number(RowIndex, 13)
            If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Continue For
            If ContractSymbols(SymbolId).ClassId <> 3 Then Continue For
            Dim As String NameText = UCase(ContractSymbols(SymbolId).NameText)
            If Schema20Choice(NameText, "|FBISHOSTBIGENDIAN|U16_FROM_LE|U16_FROM_BE|U32_FROM_LE|U32_FROM_BE|U16_SWAP|U32_SWAP|") Then
                Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "expression", Schema27Value(RowIndex, 1)), 3))
                If StatementRow Then EndianHelpers(StatementRow) = 1
            End If
        End Select
    Next RowIndex
    If RuleIsEnabled("FBL953", "preprocessor") Then
        RowIndex = Schema27First("PPB")
        Do While RowIndex > 0 AndAlso WorkLeft >= 0 AndAlso Len(FailureText) = 0
            Dim As LongInt DecisionRow = Schema27Find("PPD", Schema27Value(RowIndex, 1))
            If Schema27Value(RowIndex, 7) = "if" AndAlso Schema27Value(DecisionRow, 2) = "evaluated" AndAlso _
               TargetInputs(RowIndex) AndAlso KnownInputs(RowIndex) = 0 AndAlso FeatureInputs(RowIndex) = 0 Then
                Dim As FormalSpanFinding Site
                Dim As String AnchorText
                Dim As LongInt LocationRow = Schema27Find("LOC", "conditional", Schema27Value(RowIndex, 1), "directive")
                If UnusedRoundingLocation(LocationRow, Site, AnchorText, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                PreprocessorPolicyAppend Site, "FBL953", "This evaluated target-named configuration input uses neither a known platform binding nor an actual feature-defined probe.", Pending(), PendingCount, SeenSlots(), SeenCapacity, SeenCount, WorkLeft
            End If
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
    End If
    If RuleIsEnabled("FBL-PP-002", "preproc") Then
        RowIndex = Schema27First("K")
        Do While RowIndex > 0 AndAlso WorkLeft >= 0 AndAlso Len(FailureText) = 0
            WorkLeft -= 1
            Dim As String KeyText = Schema27Value(RowIndex, 3)
            If Schema27Value(RowIndex, 1) = "expression" AndAlso Left(KeyText, 17) = "macro-input-unit:" Then
                Dim As SemanticExpressionFact Fact
                If SemanticExpressionRead(Schema27Number(RowIndex, 2), Fact) = 0 Then FailureText = "macro call expression is unavailable": Exit Do
                If Fact.ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL AndAlso Unevaluated(Fact.Identity) = 0 Then
                    Dim As Integer HasEffects = -1
                    If Fact.SymbolId > 0 AndAlso Fact.SymbolId <= UBound(ContractSymbols) Then
                        If ContractSymbols(Fact.SymbolId).StatusFlags And &H80000 Then HasEffects = 0
                    End If
                    If HasEffects Then
                        Dim As String InvocationText = Mid(KeyText, 18)
                        Dim As LongInt UnitStart = Schema27Number(RowIndex, 4), SegmentRow = Schema27First("MS"), ParameterOrdinal = -1
                        Do While SegmentRow > 0
                            WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
                            If Schema27Value(SegmentRow, 1) = InvocationText AndAlso Schema27Value(SegmentRow, 5) = "parameter" AndAlso _
                               UnitStart >= Schema27Number(SegmentRow, 6) AndAlso UnitStart - Schema27Number(SegmentRow, 6) < Schema27Number(SegmentRow, 7) Then
                                ParameterOrdinal = Schema27Number(SegmentRow, 4): Exit Do
                            End If
                            SegmentRow = Schema27Rows(SegmentRow).NextTag
                        Loop
                        If ParameterOrdinal >= 0 Then
                            Dim As LongInt Uses
                            SegmentRow = Schema27First("MS")
                            Do While SegmentRow > 0
                                WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
                                If Schema27Value(SegmentRow, 1) = InvocationText AndAlso Schema27Value(SegmentRow, 5) = "parameter" AndAlso _
                                   Schema27Number(SegmentRow, 4) = ParameterOrdinal Then Uses += 1
                                SegmentRow = Schema27Rows(SegmentRow).NextTag
                            Loop
                            If Uses > 1 Then
                                Dim As FormalSpanFinding Site
                                If PreprocessorPolicyExpressionSite(Fact, Site, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                                PreprocessorPolicyAppend Site, "FBL-PP-002", "An actual macro argument supplies a selected call with possible side effects to a parameter substituted more than once.", Pending(), PendingCount, SeenSlots(), SeenCapacity, SeenCount, WorkLeft
                            End If
                        End If
                    End If
                End If
            End If
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
    End If
    If RuleIsEnabled("FBL-PP-003", "preproc") Then
        Dim As IfArmInput Arms()
        Dim As LongInt ArmCount
        If IndexIfArmInputs(Arms(), ArmCount, WorkLeft) = 0 Then FailureText = "macro IF arm membership is unavailable"
        For ArmSlot As LongInt = 1 To ArmCount
            WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
            With Arms(ArmSlot)
                If .FirstStatementRow = 0 OrElse FblintTsvField(Schema27Value(.ModeRow, 4), 1) <> "inline" Then Continue For
                Dim As LongInt OriginRow = Schema27Find("MR", "statement", Schema27Value(.FirstStatementRow, 1), "start")
                Dim As LongInt InvocationId = Schema27Number(OriginRow, 3)
                If InvocationId = 0 Then Continue For
                RowIndex = Schema27First("MR")
                Do While RowIndex > 0
                    WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
                    If Schema27Value(RowIndex, 1) = "statement" AndAlso Schema27Value(RowIndex, 4) = "start" AndAlso _
                       Schema27Value(RowIndex, 2) <> Schema27Value(.FirstStatementRow, 1) AndAlso _
                       PreprocessorPolicySameExpansion(Schema27Number(RowIndex, 3), InvocationId, WorkLeft) Then
                        Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(RowIndex, 2))
                        If StatementRow > .FirstStatementRow AndAlso Schema27Value(StatementRow, 4) = Schema27Value(.FirstStatementRow, 4) AndAlso _
                           PreprocessorPolicyInArm(StatementRow, Schema27Number(.ConstructRow, 1), .Ordinal, WorkLeft) = 0 Then
                            Dim As LongInt LocationRow
                            Dim As String MacroName, AnchorText
                            If DeniedApiMacroSite(InvocationId, LocationRow, MacroName, WorkLeft, FailureText) = 0 Then Exit Do
                            Dim As FormalSpanFinding Site
                            If UnusedRoundingLocation(LocationRow, Site, AnchorText, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                            PreprocessorPolicyAppend Site, "FBL-PP-003", "Later statements from this actual macro expansion lie outside the single-line IF arm containing its first statement.", Pending(), PendingCount, SeenSlots(), SeenCapacity, SeenCount, WorkLeft
                            Exit Do
                        End If
                    End If
                    RowIndex = Schema27Rows(RowIndex).NextTag
                Loop
            End With
        Next ArmSlot
    End If
    If RuleIsEnabled("FBL751", "portability") Then
        RowIndex = Schema27First("E")
        Do While RowIndex > 0 AndAlso WorkLeft >= 0 AndAlso Len(FailureText) = 0
            WorkLeft -= 1
            Dim As SemanticExpressionFact Fact
            If SemanticExpressionRead(Schema27Number(RowIndex, 1), Fact) = 0 Then FailureText = "endian expression is unavailable": Exit Do
            Dim As Integer Review
            If Fact.ValueKind = "bytes" OrElse Fact.ValueKind = "wide-units" Then
                Dim As ULong Units()
                Dim As Integer Count, Known
                If SemanticStringConstantUnits(Fact, 0, Units(), Count, Known, WorkLeft, FailureText) = 0 Then Exit Do
                Dim As String Text
                For Position As Integer = 0 To Count - 1
                    WorkLeft -= 1: If WorkLeft < 0 Then Exit For
                    If Units(Position) <= 127 Then Text += Chr(Units(Position)) Else Text += Chr(0)
                Next Position
                Text = UCase(Text)
                Review = InStr(Text, "BIG ENDIAN") > 0 OrElse InStr(Text, "LITTLE ENDIAN") > 0
            End If
            If Fact.StatementRow > 0 Then
                Dim As LongInt ConditionRow = Schema27Find("K", "symbol", Schema27Value(Fact.StatementRow, 4), "if-condition-expression:" + Schema27Value(Fact.StatementRow, 1))
                If ConditionRow AndAlso EndianHelpers(Fact.StatementRow) = 0 Then
                    Dim As LongInt SymbolId = Fact.SymbolId
                    Dim As String IdentityText = LTrim(Str(Fact.Identity))
                    If SymbolId = 0 Then SymbolId = Schema27Number(Schema27Find("K", "expression", IdentityText, "constant-symbol"), 4)
                    If SymbolId = 0 Then SymbolId = Schema27Number(Schema27Find("K", "expression", IdentityText, "bound-value-symbol"), 4)
                    If SymbolId > 0 AndAlso SymbolId <= UBound(ContractSymbols) Then
                        Dim As String NameText = UCase(ContractSymbols(SymbolId).NameText)
                        If NameText = "BIGENDIAN" OrElse NameText = "LITTLEENDIAN" Then Review = -1
                    End If
                End If
            End If
            If Review Then
                Dim As FormalSpanFinding Site
                If PreprocessorPolicyExpressionSite(Fact, Site, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                PreprocessorPolicyAppend Site, "FBL751", "This compiler-valued endian description or bound endian predicate should be isolated behind explicit conversion helpers.", Pending(), PendingCount, SeenSlots(), SeenCapacity, SeenCount, WorkLeft
            End If
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
        RowIndex = Schema27First("K")
        Do While RowIndex > 0 AndAlso WorkLeft >= 0 AndAlso Len(FailureText) = 0
            WorkLeft -= 1
            If Schema27Value(RowIndex, 3) = "pp-identifier-name" Then
                Dim As String NameText = UCase(Schema27Value(RowIndex, 4))
                If NameText = "BIGENDIAN" OrElse NameText = "LITTLEENDIAN" Then
                    Dim As LongInt BranchRow = Schema27Find("PPB", Schema27Value(Schema27Find("K", "expression", Schema27Value(RowIndex, 2), "pp-identifier-branch"), 4))
                    Dim As FormalSpanFinding Site
                    Dim As String AnchorText
                    Dim As LongInt LocationRow = Schema27Find("LOC", "conditional", Schema27Value(BranchRow, 1), "directive")
                    If UnusedRoundingLocation(LocationRow, Site, AnchorText, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                    PreprocessorPolicyAppend Site, "FBL751", "This evaluated endian-named configuration input should use an explicit target predicate or conversion helper.", Pending(), PendingCount, SeenSlots(), SeenCapacity, SeenCount, WorkLeft
                End If
            End If
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
    End If
    If RuleIsEnabled("FBL972", "generated-c") Then
        RowIndex = Schema27First("BLK")
        Do While RowIndex > 0 AndAlso WorkLeft >= 0 AndAlso Len(FailureText) = 0
            WorkLeft -= 1
            If Schema27Value(RowIndex, 5) = "assembly" Then
                Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(RowIndex, 3))
                Dim As LongInt BranchRow = Schema27Find("PPB", LTrim(Str(StatementBranches(StatementRow))))
                Dim As Integer Gated
                Do While BranchRow > 0
                    WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
                    If KnownInputs(BranchRow) OrElse FeatureInputs(BranchRow) OrElse ConfigurationInputs(BranchRow) Then Gated = -1: Exit Do
                    BranchRow = Schema27Find("PPB", Schema27Value(BranchRow, 2))
                Loop
                If Gated = 0 Then
                    Dim As FormalSpanFinding AssemblySites(0 To 0)
                    If AssemblerPolicySite(RowIndex, 0, AssemblySites(), SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                    PreprocessorPolicyAppend AssemblySites(0), "FBL972", "This compiler-confirmed inline assembly has no surrounding configuration or feature condition; isolate the target extension.", Pending(), PendingCount, SeenSlots(), SeenCapacity, SeenCount, WorkLeft
                End If
            End If
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
    End If
    If WorkLeft < 0 Then FailureText = "preprocessor policy traversal budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: preprocessor policy publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            Dim As String CategoryText = "preproc"
            If .RuleId = "FBL751" Then CategoryText = "portability"
            If .RuleId = "FBL953" Then CategoryText = "preprocessor"
            If .RuleId = "FBL972" Then CategoryText = "generated-c"
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText, CategoryText
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_preprocessor_policy_rules.bi
