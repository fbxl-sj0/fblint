' Project: fb-linter random initialization policies
' File: fb_linter_constant_seeds.bi
' Purpose: Review actual constant or time-derived native seeding arguments.
' Responsibilities: Selected values, generator behavior, C ABI and physical sites.
' This file intentionally does NOT infer entropy, seed flow or project intent.
#Ifndef FB_LINTER_CONSTANT_SEEDS_BI
#Define FB_LINTER_CONSTANT_SEEDS_BI
#Include Once "fb_linter_semantic_native_calls.bi"

Const CONSTANT_SEED_FINDING_LIMIT As LongInt = 4096

Private Function ConstantSeedCProcedure(ByRef Calls As SemanticCallIndex, ByVal Slot As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As String AliasText = SemanticCallExternalAlias(Calls, Slot, WorkLeft, FailureText, -1)
    If AliasText <> "srand" AndAlso AliasText <> "time" Then Return 0
    Dim As LongInt CallRow = Calls.Nodes(Slot).RowIndex, ProcedureId = Schema27Number(CallRow, 9)
    If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(ProcedureId)
        If .ExplicitCount <> 1 Then Return 0
        If AliasText = "srand" AndAlso .ProcedureKind <> "sub" Then Return 0
        If AliasText = "time" AndAlso .ProcedureKind <> "function" Then Return 0
    End With
    Dim As LongInt Parameter = ContractParameterAt(ProcedureId, 0)
    If Parameter < 0 Then Return 0
    Dim As LongInt FormalId = ContractParameters(Parameter).SymbolId
    Dim As LongInt ModuleOrdinal = Schema27Rows(CallRow).ModuleOrdinal
    Dim As ConversionNumericType ValueType
    If AliasText = "srand" Then
        If ContractParameters(Parameter).ModeText <> "byval" OrElse ContractSymbols(FormalId).SubTypeId <> 0 OrElse _
           NumericSemanticType(ContractSymbols(FormalId).DataTypeId, 0, ValueType, ModuleOrdinal) = 0 Then Return 0
        Return IIf(ValueType.IsFloating = 0 AndAlso ValueType.IsBoolean = 0 AndAlso _
            ValueType.IsSigned = 0 AndAlso ValueType.BitWidth = 32, 1, 0)
    End If
    If SemanticCallFormal(ProcedureId, 0, "ptr") = 0 OrElse ContractSymbols(ProcedureId).SubTypeId <> 0 OrElse _
       NumericSemanticType(ContractSymbols(ProcedureId).DataTypeId, 0, ValueType, ModuleOrdinal) = 0 Then Return 0
    Return IIf(ValueType.IsFloating = 0 AndAlso ValueType.IsBoolean = 0 AndAlso ValueType.IsSigned AndAlso _
        (ValueType.BitWidth = 32 OrElse ValueType.BitWidth = 64), 2, 0)
End Function

Private Function ConstantSeedTime(ByVal NodeId As LongInt, ByRef Calls As SemanticCallIndex, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String, ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > NUMERIC_SEMANTIC_DEPTH_LIMIT Then FailureText = "seed source walk exceeds work budget": Return 0
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    If NumericRandomCall(NodeId) = 3 Then Return -1
    With ContractNodes(NodeId)
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL Then
            Dim As LongInt Slot = Calls.RowToNode(Schema27Find("N", LTrim(Str(NodeId))))
            If Slot > 0 Then Return (ConstantSeedCProcedure(Calls, Slot, WorkLeft, FailureText) = 2)
            Return 0
        End If
        Select Case .ClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_CONV
            Return ConstantSeedTime(.LeftId, Calls, WorkLeft, FailureText, Depth + 1)
        Case FBLINT_SEMANTIC_NODE_CLASS_BOP, FBLINT_SEMANTIC_NODE_CLASS_UOP
            If Schema27Value(Schema27Find("N", LTrim(Str(NodeId))), 7) <> "builtin" Then Return 0
            If ConstantSeedTime(.LeftId, Calls, WorkLeft, FailureText, Depth + 1) Then Return -1
            Return ConstantSeedTime(.RightId, Calls, WorkLeft, FailureText, Depth + 1)
        End Select
    End With
    ' An opaque call taking Timer is not proof that its result depends on
    ' Timer. Storage loads, aliases, IIf links and unknown operators stay quiet.
    Return 0
End Function

Private Function ConstantSeedValue(ByVal NodeId As LongInt) As Integer
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    If ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CONST Then Return 0
    Dim As String ValueKey = ContractNodes(NodeId).ConstantKey
    If Left(ValueKey, 7) = "signed:" OrElse Left(ValueKey, 9) = "unsigned:" Then Return -1
    If Left(ValueKey, 15) <> "float64-bits:0x" Then Return 0
    ' The selected runtime argument is binary64. Do not call NaN/infinity a
    ' proved predictable value merely because its bit pattern is a constant.
    Dim As String LeadingBits = UCase(Mid(ValueKey, 16, 3))
    Return (LeadingBits <> "7FF" AndAlso LeadingBits <> "FFF" AndAlso Len(ValueKey) = 31)
End Function

Sub RunConstantSeedChecks(ByRef RootPath As String)
    Dim As String Required(0 To 4) = {"lowered-ast", "selected-call-argument-inputs", "procedure-linkage", _
        "formal-passing-modes", "statement-opening-tokens"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Index As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Index)) = 0 Then
                RecordAnalysisFailure "fb-linter: random seed policy needs " + Required(Index) + " for " + RootPath: Exit Sub
            End If
        Next Index
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = NUMERIC_SEMANTIC_WORK_LIMIT
    Dim As String FailureText
    Dim As SemanticCallIndex Calls
    If SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As LongInt Locations(0 To CONSTANT_SEED_FINDING_LIMIT - 1), SiteCount
    Dim As UByte Kinds(0 To CONSTANT_SEED_FINDING_LIMIT - 1), Seen(0 To Schema27RowCount)
    For Slot As LongInt = 1 To Calls.NodeCount
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "seed policy work budget exceeded": Exit For
        Dim As LongInt NodeRow = Calls.Nodes(Slot).RowIndex, NodeId = Schema27Number(NodeRow, 1)
        If Schema27Number(NodeRow, 4) <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then Continue For
        Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
        If PhaseRow = 0 OrElse Schema27Number(PhaseRow, 4) <> 1 Then Continue For
        Dim As Integer RuntimeSeed = (NumericRandomCall(NodeId) = 2)
        If RuntimeSeed = 0 AndAlso ConstantSeedCProcedure(Calls, Slot, WorkLeft, FailureText) <> 1 Then Continue For
        Dim As LongInt SeedId = MemorySizeArgument(NodeId, 0, WorkLeft), AlgorithmId
        If SeedId = 0 Then FailureText = "selected random seed argument is unavailable": Exit For
        SeedId = MemorySemanticUnwrap(SeedId, WorkLeft)
        Dim As UByte Kind
        If RuntimeSeed Then
            AlgorithmId = MemorySemanticUnwrap(MemorySizeArgument(NodeId, 1, WorkLeft), WorkLeft)
            Dim As ULongInt Algorithm
            Dim As Integer NegativeAlgorithm
            If MemorySizeInteger(AlgorithmId, Algorithm, NegativeAlgorithm) = 0 Then Continue For
            Dim As LongInt TargetRow = Schema27Find("Q", LTrim(Str(Schema27Rows(NodeRow).ModuleOrdinal)))
            Dim As String Target = Schema27Value(TargetRow, 2)
            ' Q exports canonical targets such as linux-x86_64. The suffix
            ' selects the architecture; HOST_LINUX follows its OS component.
            Dim As Integer TargetSeparator = InStr(Target, "-")
            If TargetSeparator > 0 Then Target = Left(Target, TargetSeparator - 1)
            ' The current runtime refills the REAL buffer before its first
            ' sample. Seed contents are not exposed as system entropy. On
            ' other platforms that switch case is absent and MTWIST is used.
            If NegativeAlgorithm = 0 AndAlso Algorithm = 5 AndAlso _
               Schema20Choice(Target, "|win32|win64|wince|linux|android|") Then Continue For
            Dim As String SeedKey = ContractNodes(SeedId).ConstantKey
            If SeedKey = "float64-bits:0xBFF0000000000000" Then
                Kind = 2 ' The runtime replaces -1.0 with a Timer-derived seed.
            ElseIf ConstantSeedValue(SeedId) Then
                Kind = 1
            ElseIf ConstantSeedTime(SeedId, Calls, WorkLeft, FailureText) Then
                Kind = 2
            End If
            If NegativeAlgorithm = 0 AndAlso Algorithm = 4 Then Kind Or= 8
            If NegativeAlgorithm = 0 AndAlso Algorithm = 0 AndAlso Schema27Value(TargetRow, 4) = "qb" Then Kind Or= 8
        Else
            If ConstantSeedValue(SeedId) Then
                Kind = 1
            ElseIf ConstantSeedTime(SeedId, Calls, WorkLeft, FailureText) Then
                Kind = 2
            End If
            If Kind Then Kind Or= 4
        End If
        If Len(FailureText) Then Exit For
        If (Kind And 3) = 0 Then Continue For
        Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", LTrim(Str(NodeId))), 3))
        If StatementRow < 1 Then FailureText = "random seed statement owner is unavailable": Exit For
        If Seen(StatementRow) Then Continue For
        If SiteCount >= CONSTANT_SEED_FINDING_LIMIT Then FailureText = "random seed finding limit exceeded": Exit For
        Locations(SiteCount) = ForBoundLocation(StatementRow, WorkLeft)
        If Locations(SiteCount) = 0 Then FailureText = "random seed physical report site is unavailable": Exit For
        Kinds(SiteCount) = Kind: SiteCount += 1: Seen(StatementRow) = 1
    Next Slot
    If WorkLeft < 0 Then FailureText = "random seed policy work budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To SiteCount - 1
        Dim As LongInt LocationRow = Locations(Slot)
        Dim As String SitePath = Schema27Value(Schema27Find("FILE", Schema27Value(Schema27Find("SRC", Schema27Value(LocationRow, 4)), 3)), 2)
        Dim As String Generator = IIf(Kinds(Slot) And 4, "ABI-verified C srand", "compiler-selected Randomize")
        Dim As String SeedKind = IIf((Kinds(Slot) And 3) = 1, "a constant", "a time-derived")
        Dim As String MessageText = Generator + " uses " + SeedKind + " seed argument; review predictable initialization if unpredictable output is required. Deterministic tests may be intentional."
        If Kinds(Slot) And 8 Then MessageText += " QB mode also retains part of its previous state."
        ConstantReportAt SitePath, CInt(Schema27Number(LocationRow, 5)), CInt(Schema27Number(LocationRow, 6) + 1), _
            "FBL-NUM-034", MessageText, "num"
    Next Slot
End Sub

#EndIf
' end of fb_linter_constant_seeds.bi
