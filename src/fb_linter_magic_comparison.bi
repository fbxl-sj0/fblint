' Project: fb-linter magic value comparison policy
' File: fb_linter_magic_comparison.bi
' Purpose: Review unnamed literal values in source expressions and comparisons.
' Responsibilities: Native token identity, exact values and configured exemptions.
' This file intentionally does NOT parse BASIC, infer bindings or rewrite code.
#Ifndef FB_LINTER_MAGIC_COMPARISON_BI
#Define FB_LINTER_MAGIC_COMPARISON_BI
#Include Once "fb_linter_literal_adjacency_inputs.bi"

Type MagicComparisonLiteral
    KindText As String
    Value As SemanticExpressionFact
    Token As SemanticExpressionFact
    LocationRow As LongInt
End Type

' Staging limits cover the additional source-expression scan before publication.
Const MAGIC_LITERAL_FINDING_LIMIT As LongInt = 100000
Const MAGIC_LITERAL_PENDING_MEMORY_LIMIT As LongInt = 64 * 1024 * 1024

#Include Once "fb_linter_magic_literal_origins.bi"

Private Function MagicNumberClosure(ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt ModuleCount = Schema27Count("M"), Closed(), Observed()
    Dim As UByte Seen()
    ReDim Closed(0 To ModuleCount), Observed(0 To ModuleCount), Seen(0 To Schema27RowCount)
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        Closed(ModuleOrdinal) = -1
        If ExpressionReceiptCapability(ModuleOrdinal, "numeric-literal-closure") = 0 Then
            FailureText = "numeric-literal-closure is unavailable": Return 0
        End If
    Next ModuleOrdinal
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "magic literal closure budget exceeded": Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
        If Left(KeyText, Len("number-literal-count:")) = "number-literal-count:" Then
            Dim As LongInt ModuleRow = Schema27Find("M", Mid(KeyText, Len("number-literal-count:") + 1))
            Dim As LongInt SymbolRow = Schema27Find("S", Schema27Value(RowIndex, 2))
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse Schema27Number(SymbolRow, 3) <> 8 OrElse _
               ModuleRow = 0 OrElse Schema27Rows(ModuleRow).ModuleOrdinal <> ModuleOrdinal OrElse Closed(ModuleOrdinal) <> -1 OrElse _
               FblintParseSemanticInteger(Schema27Value(RowIndex, 4), Closed(ModuleOrdinal)) = 0 Then
                FailureText = "magic numeric literal count is invalid": Return 0
            End If
        ElseIf Left(KeyText, Len("numeric-literal-")) = "numeric-literal-" Then
            Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 2))
            If Schema27Value(RowIndex, 1) <> "expression" OrElse ExpressionRow = 0 OrElse _
               Schema27Rows(ExpressionRow).ModuleOrdinal <> ModuleOrdinal Then
                FailureText = "magic number receipt has no expression": Return 0
            End If
            If KeyText = "numeric-literal-kind" Then
                If Seen(ExpressionRow) Then FailureText = "magic number receipt is duplicated": Return 0
                Seen(ExpressionRow) = 1: Observed(ModuleOrdinal) += 1
                Dim As String IdentityText = Schema27Value(ExpressionRow, 1), KindText = Schema27Value(RowIndex, 4)
                If (KindText <> "integer" AndAlso KindText <> "float") OrElse _
                   Schema27Find("K", "expression", IdentityText, "numeric-literal-base") = 0 OrElse _
                   Schema27Find("K", "expression", IdentityText, "numeric-literal-text") = 0 OrElse _
                   Schema27Find("K", "expression", IdentityText, "numeric-literal-text-complete") = 0 OrElse _
                   Schema27Find("C", "expression", IdentityText) = 0 Then
                    FailureText = "magic number receipt is incomplete": Return 0
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        If Closed(ModuleOrdinal) <> Observed(ModuleOrdinal) Then FailureText = "magic numeric literal count disagrees": Return 0
    Next ModuleOrdinal
    Return -1
End Function

Private Function MagicReadLiteral(ByRef InputFact As SemanticExpressionFact, ByRef Adjacency As LiteralAdjacencyIndex, _
    ByRef Literal As MagicComparisonLiteral, ByRef WorkLeft As LongInt, ByRef FailureText As String, _
    ByVal AllowUnaryNot As Integer) As Integer
    Dim As SemanticExpressionFact Current = InputFact
    Literal.Value = InputFact: Literal.KindText = ""
    For Depth As Integer = 0 To 127
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "magic literal provenance budget exceeded": Return 0
        If Current.OperatorRow > 0 Then
            Dim As String FamilyText = Schema27Value(Current.OperatorRow, 2)
            If FamilyText = "group" OrElse (FamilyText = "unary" AndAlso _
               (Schema27Value(Current.OperatorRow, 3) = "negate" OrElse Schema27Value(Current.OperatorRow, 3) = "unary-plus" OrElse _
                (AllowUnaryNot AndAlso Schema27Value(Current.OperatorRow, 3) = "not"))) Then
                Dim As SemanticExpressionFact Child
                If SemanticExpressionRead(Schema27Number(Current.OperatorRow, 4), Child) = 0 OrElse Child.Identity >= Current.Identity Then
                    FailureText = "magic literal grouping is invalid": Return 0
                End If
                Current = Child: Continue For
            End If
            Return 0
        End If
        Dim As String IdentityText = LTrim(Str(Current.Identity))
        Dim As String NumberKind = Schema27Value(Schema27Find("K", "expression", IdentityText, "numeric-literal-kind"), 4)
        If Len(NumberKind) Then
            Literal.Token = Current
            Literal.KindText = IIf(Literal.Value.ValueKind = "float64-bits", "float", "int")
            If (Literal.KindText = "int" AndAlso Literal.Value.ValueKind <> "signed" AndAlso Literal.Value.ValueKind <> "unsigned") OrElse _
               (Literal.KindText = "float" AndAlso Literal.Value.ValueKind <> "float64-bits") Then
                FailureText = "magic literal value is unavailable": Return 0
            End If
            Return -1
        End If
        If Adjacency.LiteralSlots(Current.RowIndex) > 0 OrElse Adjacency.LeftRows(Current.RowIndex) > 0 Then
            Literal.Token = Current
            Select Case Literal.Value.ValueKind
            Case "bytes": Literal.KindText = "bytes"
            Case "wide-units": Literal.KindText = "wstring"
            Case Else: FailureText = "magic string literal value is unavailable": Return 0
            End Select
            Return -1
        End If
        ' Native named atoms and intrinsic results remain distinct from direct
        ' literals even when constant folding produces the same C value.
        If Schema27Find("K", "expression", IdentityText, "constant-atom-kind") > 0 OrElse _
           Schema27Find("K", "expression", IdentityText, "bound-value-symbol") > 0 OrElse _
           Schema27Find("K", "expression", IdentityText, "string-intrinsic-kind") > 0 Then Return 0
        Dim As SemanticExpressionFact Previous
        If SemanticExpressionPredecessor(Current, Previous) = 0 Then Return 0
        If Previous.Identity >= Current.Identity OrElse Previous.StatementRow <> Current.StatementRow Then
            FailureText = "magic literal source association is invalid": Return 0
        End If
        Current = Previous
    Next Depth
    FailureText = "magic literal source depth exceeded": Return 0
End Function

Private Function MagicHexUnit(ByRef Text As String, ByVal StartPosition As Integer, ByVal UnitWidth As Integer, ByRef UnitValue As UInteger) As Integer
    UnitValue = 0
    If StartPosition < 1 OrElse StartPosition + UnitWidth - 1 > Len(Text) Then Return 0
    For Slot As Integer = 0 To UnitWidth - 1
        Dim As Integer Digit = InStr("0123456789abcdef", LCase(Mid(Text, StartPosition + Slot, 1))) - 1
        If Digit < 0 Then Return 0
        UnitValue = (UnitValue Shl 4) Or CUInt(Digit)
    Next Slot
    Return -1
End Function

Private Function MagicStringBytes(ByRef Fact As SemanticExpressionFact, ByRef ValueText As String) As Integer
    ValueText = ""
    Dim As Integer UnitWidth = IIf(Fact.ValueKind = "wide-units", 8, 2)
    If Len(Fact.ValueText) Mod UnitWidth <> 0 Then Return 0
    Dim As Integer Position = 1
    Do While Position <= Len(Fact.ValueText)
        Dim As UInteger UnitValue
        If MagicHexUnit(Fact.ValueText, Position, UnitWidth, UnitValue) = 0 Then Return 0
        Position += UnitWidth
        If UnitWidth = 2 Then
            ValueText += Chr(UnitValue)
        Else
            If UnitValue >= &HD800 AndAlso UnitValue <= &HDBFF Then
                Dim As UInteger LowUnit
                If MagicHexUnit(Fact.ValueText, Position, UnitWidth, LowUnit) = 0 OrElse LowUnit < &HDC00 OrElse LowUnit > &HDFFF Then Return 0
                Position += UnitWidth
                UnitValue = &H10000 + (UnitValue - &HD800) * 1024 + LowUnit - &HDC00
            ElseIf UnitValue >= &HDC00 AndAlso UnitValue <= &HDFFF Then
                Return 0
            End If
            If UnitValue > &H10FFFF Then Return 0
            ValueText += MagicUtf8(UnitValue)
        End If
    Loop
    Return -1
End Function

Private Function MagicValueAllowed(ByRef Literal As MagicComparisonLiteral, ByVal TypeMask As UByte, _
    Values() As MagicAllowedValue, ByVal Count As Integer, ByRef FailureText As String) As Integer
    Dim As UByte TypeBit
    Select Case Literal.KindText
    Case "int": TypeBit = 1
    Case "float": TypeBit = 2
    Case "bytes": TypeBit = 4
    Case "wstring": TypeBit = 8
    End Select
    If (TypeMask And TypeBit) Then Return -1
    Dim As String Canonical
    Dim As ConversionFloat64 FloatingValue
    If Literal.KindText = "int" Then
        If MagicIntegerText(Literal.Value.ValueText, Canonical) = 0 Then FailureText = "magic integer value is invalid": Return 0
    ElseIf Literal.KindText = "float" Then
        If ConversionFloatBits(Literal.Value.ValueText, FloatingValue.Bits) = 0 Then FailureText = "magic floating value is invalid": Return 0
    Else
        ' Invalid Unicode units cannot equal a configured JSON Unicode string.
        ' They still remain literal values subject to this policy.
        If MagicStringBytes(Literal.Value, Canonical) = 0 Then Return 0
    End If
    For Slot As Integer = 0 To Count - 1
        If Values(Slot).KindText = "int" AndAlso Literal.KindText = "int" Then
            If Values(Slot).ValueText = Canonical Then Return -1
        ElseIf Values(Slot).KindText = "float" AndAlso Literal.KindText = "float" Then
            Dim As Double ExpectedValue = Values(Slot).FloatValue
            If Schema27PrimitiveName(Literal.Value.Dtype, Literal.Value.ModuleOrdinal) = "single" Then
                ' Largest finite IEEE binary32 value. An out-of-range Double
                ' setting cannot name a finite Single; avoid narrowing it.
                If Abs(ExpectedValue) > 3.4028234663852886e38 Then Continue For
                ExpectedValue = CSng(ExpectedValue)
            End If
            If FloatingValue.Value = ExpectedValue Then Return -1
        ElseIf Values(Slot).KindText = "str" AndAlso (TypeBit And 12) Then
            If Values(Slot).ValueText = Canonical Then Return -1
        End If
    Next Slot
    Return 0
End Function

' -------------------------------------------------------------------------
' Source-expression literal review
' -------------------------------------------------------------------------

Private Sub MagicPendingAppend(Pending() As PrivateUseFinding, ByRef PendingCount As LongInt, _
    PendingBucketHeads() As Long, PendingNext() As Long, ByRef Site As FormalSpanFinding, _
    ByRef MessageText As String, ByRef PendingTextBytes As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String)
    If Len(FailureText) Then Exit Sub
    If PendingCount >= MAGIC_LITERAL_FINDING_LIMIT Then
        FailureText = "magic literal finding limit exceeded": Exit Sub
    End If
    Dim As String RuleId = "FBL-NUM-009", PathKey = ComparablePath(Site.Path)
    Dim As Integer Bucket = FblintFindingHashBucket(PathKey, Site.LineNumber, Site.ColumnNumber, RuleId, MessageText)
    Dim As Long LinkSlot = PendingBucketHeads(Bucket), Visits
    Do While LinkSlot > 0
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "magic literal deduplication budget exceeded": Exit Sub
        Visits += 1
        If LinkSlot > PendingCount OrElse Visits > PendingCount Then FailureText = "magic literal finding chain is invalid": Exit Sub
        With Pending(LinkSlot - 1)
            If .RuleId = RuleId AndAlso .Site.LineNumber = Site.LineNumber AndAlso _
               .Site.ColumnNumber = Site.ColumnNumber AndAlso .MessageText = MessageText AndAlso _
               ComparablePath(.Site.Path) = PathKey Then Exit Sub
        End With
        LinkSlot = PendingNext(LinkSlot - 1)
    Loop
    If LinkSlot < 0 Then FailureText = "magic literal finding chain is negative": Exit Sub
    Dim As LongInt Capacity = UBound(Pending) + 1
    If PendingCount >= Capacity Then
        If Capacity > MAGIC_LITERAL_FINDING_LIMIT Then
            FailureText = "magic literal capacity limit exceeded": Exit Sub
        End If
        Capacity *= 2
    End If
    Dim As LongInt ArrayBytes = Capacity * SizeOf(PrivateUseFinding)
    ' Keep one terminal byte in the scratch estimate for each stored string.
    Dim As LongInt TextBytes = Len(Site.Path) + Len("FBL-NUM-009") + Len(MessageText) + 3
    If ArrayBytes > MAGIC_LITERAL_PENDING_MEMORY_LIMIT OrElse _
       PendingTextBytes > MAGIC_LITERAL_PENDING_MEMORY_LIMIT - ArrayBytes OrElse _
       TextBytes > MAGIC_LITERAL_PENDING_MEMORY_LIMIT - ArrayBytes - PendingTextBytes Then
        FailureText = "magic literal pending memory limit exceeded": Exit Sub
    End If
    Dim As LongInt PreviousCount = PendingCount
    PrivateUseAppend Pending(), PendingCount, Site, RuleId, MessageText, WorkLeft
    If PendingCount <> PreviousCount + 1 Then
        FailureText = "magic literal finding budget exceeded": Exit Sub
    End If
    PendingNext(PendingCount - 1) = PendingBucketHeads(Bucket)
    PendingBucketHeads(Bucket) = CLng(PendingCount)
    PendingTextBytes += TextBytes
End Sub

Private Function MagicDefinitionStatementLocation(ByRef Literal As MagicComparisonLiteral, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    WorkLeft -= 5
    If WorkLeft < 0 Then FailureText = "magic macro statement-origin budget exceeded": Return 0
    Dim As String LiteralId = LTrim(Str(Literal.Token.Identity))
    Dim As LongInt TokenOriginRow = Schema27Find("MR", "expression", LiteralId, "start")
    If TokenOriginRow < 1 Then FailureText = "magic macro literal origin is missing": Return 0
    If Schema27Rows(TokenOriginRow).ModuleOrdinal <> Literal.Value.ModuleOrdinal Then
        FailureText = "magic macro literal module ownership is invalid": Return 0
    End If
    Dim As LongInt TokenMacro = Schema27Find("MI", Schema27Value(TokenOriginRow, 3))
    If TokenMacro < 1 Then FailureText = "magic macro literal supplier is missing": Return 0
    Dim As String StatementId = LTrim(Str(Schema27Number(Literal.Value.StatementRow, 1)))
    Dim As LongInt StatementOrigin = Schema27Find("MR", "statement", StatementId, "start")
    If StatementOrigin < 1 Then Return 0
    If Schema27Rows(StatementOrigin).ModuleOrdinal <> Literal.Value.ModuleOrdinal Then
        FailureText = "magic macro statement module ownership is invalid": Return 0
    End If
    Dim As LongInt StatementMacro = Schema27Find("MI", Schema27Value(StatementOrigin, 3))
    ' A macro-body statement shares the supplier with its written literal. A
    ' scalar macro passed to a caller statement has a different statement start.
    If StatementMacro < 1 OrElse Schema27Value(StatementMacro, 3) <> Schema27Value(TokenMacro, 3) Then Return 0
    Literal.LocationRow = Schema27Find("LOC", "expression", LiteralId, "literal-token-source")
    If Literal.LocationRow < 1 OrElse Schema27Rows(Literal.LocationRow).ModuleOrdinal <> Literal.Value.ModuleOrdinal Then _
        FailureText = "magic macro literal coordinates are missing or belong to another module": Return 0
    Return -1
End Function

Private Sub MagicConsiderNumber(ByRef Literal As MagicComparisonLiteral, _
    ByRef LocationContext As SemanticExpressionFact, ByVal AllowOperatorMacro As Integer, _
    ByRef PolicyIndex As SemanticExpressionPolicyIndex, ByVal TypeMask As UByte, _
    Values() As MagicAllowedValue, ByVal ValueCount As Integer, Unevaluated() As UByte, _
    ByRef Adjacency As LiteralAdjacencyIndex, SourceBytes() As String, VerifiedFiles() As LongInt, _
    ByRef FileCount As Integer, Pending() As PrivateUseFinding, ByRef PendingCount As LongInt, _
    PendingBucketHeads() As Long, PendingNext() As Long, _
    ByRef PendingTextBytes As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String)
    If Literal.KindText <> "int" AndAlso Literal.KindText <> "float" Then Exit Sub
    If SemanticExpressionLive(Literal.Value) = 0 OrElse SemanticExpressionLive(Literal.Token) = 0 OrElse _
       SemanticExpressionLive(LocationContext) = 0 OrElse _
       Literal.Value.ModuleOrdinal <> Literal.Token.ModuleOrdinal Then
        FailureText = "magic literal expression ownership is incomplete": Exit Sub
    End If
    If Literal.Value.StatementRow < 1 OrElse LocationContext.StatementRow < 1 Then Exit Sub
    If LocationContext.StatementRow <> Literal.Value.StatementRow Then
        FailureText = "magic literal expression statement ownership disagrees": Exit Sub
    End If
    If Literal.Value.Identity > UBound(Unevaluated) OrElse Literal.Token.Identity > UBound(Unevaluated) OrElse _
       LocationContext.Identity > UBound(Unevaluated) Then
        FailureText = "magic literal expression exceeds provenance bounds": Exit Sub
    End If
    If Unevaluated(Literal.Value.Identity) OrElse Unevaluated(Literal.Token.Identity) OrElse _
       Unevaluated(LocationContext.Identity) Then Exit Sub

    Dim As String LiteralId = LTrim(Str(Literal.Token.Identity))
    Dim As LongInt SourceKindRow = Schema27Find("K", "expression", LiteralId, "literal-token-source-kind")
    If SourceKindRow = 0 Then FailureText = "magic literal token source is unavailable": Exit Sub
    Dim As Integer DefinitionToken = (Schema27Value(SourceKindRow, 4) = "definition")

    Dim As Integer ConstantDeclaration, HasUse
    If SemanticExpressionPolicyContext(PolicyIndex, Literal.Value, ConstantDeclaration, HasUse, _
        WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then FailureText = "magic literal statement context is unavailable"
        Exit Sub
    End If
    If ConstantDeclaration Then Exit Sub
    Dim As LongInt EndingRow = Schema27Find("STE", Schema27Value(Literal.Value.StatementRow, 1))
    If EndingRow < 1 OrElse Schema27Value(EndingRow, 3) <> "parsed" Then
        FailureText = "magic literal statement completion is unavailable": Exit Sub
    End If
    If Schema27Value(EndingRow, 2) = "enumerator" Then Exit Sub
    If MagicValueAllowed(Literal, TypeMask, Values(), ValueCount, FailureText) Then Exit Sub
    If Len(FailureText) Then Exit Sub

    Dim As Integer HasLocation
    If DefinitionToken Then
        If AllowOperatorMacro Then _
            HasLocation = MagicLiteralLocation(Literal, LocationContext, Adjacency, WorkLeft, FailureText)
        If HasLocation = 0 AndAlso Len(FailureText) = 0 Then _
            HasLocation = MagicDefinitionStatementLocation(Literal, WorkLeft, FailureText)
    Else
        HasLocation = MagicLiteralLocation(Literal, LocationContext, Adjacency, WorkLeft, FailureText)
    End If
    If HasLocation = 0 Then Exit Sub
    Dim As FormalSpanFinding Site
    Dim As String AnchorText
    If UnusedRoundingLocation(Literal.LocationRow, Site, AnchorText, SourceBytes(), _
        VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit Sub
    If CompilerPolicySdkSource(Site.Path) Then Exit Sub
    Dim As String MessageText = "Unnamed " + Literal.KindText + _
        " literal is used in a source expression; consider a named constant."
    MagicPendingAppend Pending(), PendingCount, PendingBucketHeads(), PendingNext(), _
        Site, MessageText, PendingTextBytes, WorkLeft, FailureText
End Sub

Sub RunMagicComparisonChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse RuleIsEnabled("FBL-NUM-009", "num") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse Schema27FactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: magic comparison policy requires complete compiler facts for " + RootPath: Exit Sub
    End If
    Dim As String FailureText
    Dim As MagicAllowedValue Values(0 To MAGIC_VALUE_LIST_LIMIT - 1)
    Dim As Integer ValueCount
    Dim As UByte TypeMask
    If MagicParseTypes(Options.MagicAllowedTypes, TypeMask, FailureText) = 0 OrElse _
       MagicParseValues(Options.MagicAllowedValues, Values(), ValueCount, FailureText) = 0 OrElse _
       MagicParseValues(Options.MagicExtendedValues, Values(), ValueCount, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText: Exit Sub
    End If
    Dim As LongInt WorkLeft = FormalSpanWorkBudget()
    If MagicNumberClosure(WorkLeft, FailureText) = 0 Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As LongInt MaxExpressionId, OriginHeads(), NextOrigins()
    Dim As UByte Unevaluated()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: magic expression provenance budget exceeded for " + RootPath: Exit Sub
    Dim As SemanticExpressionPolicyIndex PolicyIndex
    If SemanticExpressionPolicyBuild(PolicyIndex, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + IIf(Len(FailureText), FailureText, "magic expression contexts are incomplete") + _
            " for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If ExpressionReceiptCapability(ModuleOrdinal, "string-literal-inputs") = 0 Then
            RecordAnalysisFailure "fb-linter: original string literals are unavailable for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As ParsedLiteralInput Inputs()
    Dim As LongInt InputCount
    If IndexParsedLiteralInputs(Inputs(), InputCount) = 0 Then RecordAnalysisFailure "fb-linter: original literal identities are incomplete for " + RootPath: Exit Sub
    Dim As LiteralAdjacencyIndex Adjacency
    If LiteralAdjacencyBuild(Adjacency, Inputs(), InputCount, WorkLeft, FailureText) = 0 Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If MagicOriginClosure(Adjacency, WorkLeft, FailureText) = 0 Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    If Schema27RowCount < 1 OrElse Schema27RowCount > SCHEMA27_ROW_LIMIT OrElse _
       MaxExpressionId < 0 OrElse MaxExpressionId > FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES Then
        RecordAnalysisFailure "fb-linter: magic literal scratch bounds are invalid for " + RootPath: Exit Sub
    End If
    Dim As LongInt RowSlots = Schema27RowCount + 1, ExpressionSlots = MaxExpressionId + 1
    If RowSlots > MAGIC_LITERAL_PENDING_MEMORY_LIMIT \ (2 * SizeOf(UByte)) Then
        RecordAnalysisFailure "fb-linter: magic literal scratch memory limit exceeded for " + RootPath: Exit Sub
    End If
    Dim As LongInt ScratchBytes = RowSlots * (2 * SizeOf(UByte))
    If ExpressionSlots > (MAGIC_LITERAL_PENDING_MEMORY_LIMIT - ScratchBytes) \ SizeOf(UByte) Then
        RecordAnalysisFailure "fb-linter: magic literal scratch memory limit exceeded for " + RootPath: Exit Sub
    End If
    Dim As LongInt HashSlots = FINDING_HASH_SIZE, PendingLinkSlots = MAGIC_LITERAL_FINDING_LIMIT + 1
    If HashSlots > (MAGIC_LITERAL_PENDING_MEMORY_LIMIT - ScratchBytes) / SizeOf(Long) Then
        RecordAnalysisFailure "fb-linter: magic literal deduplication memory limit exceeded for " + RootPath: Exit Sub
    End If
    ScratchBytes += HashSlots * SizeOf(Long)
    If PendingLinkSlots > (MAGIC_LITERAL_PENDING_MEMORY_LIMIT - ScratchBytes) / SizeOf(Long) Then
        RecordAnalysisFailure "fb-linter: magic literal deduplication memory limit exceeded for " + RootPath: Exit Sub
    End If
    Dim As UByte ComparedNumericTokens(), HandledNumericTokens(), WrapperChildExpressions()
    Dim As Long PendingBucketHeads(), PendingNext()
    ReDim ComparedNumericTokens(0 To Schema27RowCount)
    ReDim HandledNumericTokens(0 To Schema27RowCount)
    ReDim WrapperChildExpressions(0 To MaxExpressionId)
    ReDim PendingBucketHeads(0 To FINDING_HASH_SIZE - 1)
    ReDim PendingNext(0 To MAGIC_LITERAL_FINDING_LIMIT)
    For Bucket As Long = 0 To FINDING_HASH_SIZE - 1
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        PendingBucketHeads(Bucket) = 0
    Next Bucket
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: magic literal hash initialization budget exceeded for " + RootPath: Exit Sub

    ' Record the wrapper ancestry before choosing one expression value for a
    ' written literal. Parent expression IDs follow their parsed children.
    Dim As LongInt WrapperRow = Schema27First("EX")
    Do While WrapperRow > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "magic wrapper index budget exceeded": Exit Do
        Dim As String FamilyText = Schema27Value(WrapperRow, 2), OperatorText = Schema27Value(WrapperRow, 3)
        If FamilyText = "group" OrElse (FamilyText = "unary" AndAlso _
           (OperatorText = "negate" OrElse OperatorText = "unary-plus")) Then
            Dim As LongInt ResultId = Schema27Number(WrapperRow, 1), ChildId = Schema27Number(WrapperRow, 4)
            If ResultId < 1 OrElse ResultId > MaxExpressionId OrElse ChildId < 1 OrElse ChildId > MaxExpressionId Then
                FailureText = "magic wrapper identity is invalid": Exit Do
            End If
            WrapperChildExpressions(ChildId) = 1
        End If
        WrapperRow = Schema27Rows(WrapperRow).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As PrivateUseFinding Pending()
    Dim As LongInt PendingCount, PendingTextBytes, RowIndex = Schema27First("EX")
    ReDim Pending(0 To 31)
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 2) = "binary" AndAlso NumericComparisonOperator(Schema27Value(RowIndex, 3)) Then
            If Unevaluated(Schema27Number(RowIndex, 1)) Then RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
            Dim As SemanticExpressionFact Fact
            If SemanticExpressionRead(Schema27Number(RowIndex, 1), Fact) = 0 Then FailureText = "magic comparison identity is invalid": Exit Do
            Dim As Integer BuiltinResult = (Schema27Value(Fact.RowIndex, 11) = "builtin")
            ' Folding removes the selected BOP node, but the original EX and
            ' its actual constant comparison result still survive. User-defined
            ' operator calls do not acquire a compiler-constant result this way.
            If Fact.ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONST AndAlso _
               (Fact.ValueKind = "signed" OrElse Fact.ValueKind = "unsigned") Then BuiltinResult = -1
            If Fact.StatementRow = 0 OrElse BuiltinResult = 0 Then
                RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
            End If
            Dim As Integer ConstantDeclaration, HasUse
            If SemanticExpressionPolicyContext(PolicyIndex, Fact, ConstantDeclaration, HasUse, _
                WorkLeft, FailureText) = 0 Then
                If Len(FailureText) = 0 Then FailureText = "magic comparison statement context is unavailable"
                Exit Do
            End If
            If ConstantDeclaration Then RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
            Dim As LongInt StatementEnd = Schema27Find("STE", Schema27Value(Fact.StatementRow, 1))
            If StatementEnd < 1 OrElse Schema27Value(StatementEnd, 3) <> "parsed" Then
                FailureText = "magic comparison statement completion is unavailable": Exit Do
            End If
            If Schema27Value(StatementEnd, 2) = "enumerator" Then RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
            Dim As SemanticExpressionOperation Operation
            If SemanticExpressionGetOperation(Fact, Operation) = 0 Then FailureText = "magic comparison operands are unavailable": Exit Do
            If Operation.OriginalLeft.PointerDepth > 0 OrElse Operation.OriginalRight.PointerDepth > 0 Then
                RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
            End If
            Dim As MagicComparisonLiteral LeftLiteral, RightLiteral
            Dim As Integer HasLeft = MagicReadLiteral(Operation.OriginalLeft, Adjacency, LeftLiteral, WorkLeft, FailureText, -1)
            Dim As Integer HasRight = MagicReadLiteral(Operation.OriginalRight, Adjacency, RightLiteral, WorkLeft, FailureText, -1)
            If HasLeft AndAlso (LeftLiteral.KindText = "int" OrElse LeftLiteral.KindText = "float") Then
                If LeftLiteral.Token.RowIndex < 1 OrElse LeftLiteral.Token.RowIndex > Schema27RowCount Then
                    FailureText = "magic comparison left literal identity is invalid": Exit Do
                End If
                ComparedNumericTokens(LeftLiteral.Token.RowIndex) = 1
            End If
            If HasRight AndAlso (RightLiteral.KindText = "int" OrElse RightLiteral.KindText = "float") Then
                If RightLiteral.Token.RowIndex < 1 OrElse RightLiteral.Token.RowIndex > Schema27RowCount Then
                    FailureText = "magic comparison right literal identity is invalid": Exit Do
                End If
                ComparedNumericTokens(RightLiteral.Token.RowIndex) = 1
            End If
            If HasLeft Then HasLeft = MagicLiteralLocation(LeftLiteral, Fact, Adjacency, WorkLeft, FailureText)
            If HasRight Then HasRight = MagicLiteralLocation(RightLiteral, Fact, Adjacency, WorkLeft, FailureText)
            If Len(FailureText) Then Exit Do
            ' Comparing two directly written literals is constant comparison
            ' policy, rather than advice to name one arbitrary side.
            If HasLeft AndAlso HasRight Then RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
            For Operand As Integer = 0 To 1
                Dim As MagicComparisonLiteral Candidate
                If Operand = 0 Then
                    If HasLeft = 0 Then Continue For
                    Candidate = LeftLiteral
                Else
                    If HasRight = 0 Then Continue For
                    Candidate = RightLiteral
                End If
                If MagicValueAllowed(Candidate, TypeMask, Values(), ValueCount, FailureText) Then Continue For
                If Len(FailureText) Then Exit For
                Dim As FormalSpanFinding Site
                Dim As String AnchorText
                If UnusedRoundingLocation(Candidate.LocationRow, Site, AnchorText, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
                If CompilerPolicySdkSource(Site.Path) = 0 Then
                    Dim As String MessageText = "Unnamed " + Candidate.KindText + _
                        " literal is used in a built-in comparison; consider a named constant."
                    MagicPendingAppend Pending(), PendingCount, PendingBucketHeads(), PendingNext(), _
                        Site, MessageText, PendingTextBytes, WorkLeft, FailureText
                End If
            Next Operand
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    ' Review direct numeric literal operands in built-in and overloaded
    ' arithmetic expressions. Comparisons already handled above retain their
    ' two-literal exemption and their current diagnostics.
    RowIndex = Schema27First("EX")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 2) = "binary" Then
            Dim As LongInt ExpressionId = Schema27Number(RowIndex, 1)
            Dim As SemanticExpressionFact Fact
            If SemanticExpressionRead(ExpressionId, Fact) = 0 Then
                FailureText = "magic expression identity is invalid": Exit Do
            End If
            If Fact.StatementRow > 0 AndAlso Unevaluated(ExpressionId) = 0 Then
                Dim As SemanticExpressionOperation Operation
                If SemanticExpressionGetOperation(Fact, Operation) = 0 Then
                    FailureText = "magic expression operands are unavailable": Exit Do
                End If
                For Operand As Integer = 0 To 1
                    Dim As MagicComparisonLiteral Candidate
                    Dim As SemanticExpressionFact OperandFact
                    If Operand = 0 Then
                        OperandFact = Operation.OriginalLeft
                    Else
                        OperandFact = Operation.OriginalRight
                    End If
                    If MagicReadLiteral(OperandFact, Adjacency, Candidate, WorkLeft, FailureText, 0) Then
                        If Candidate.KindText = "int" OrElse Candidate.KindText = "float" Then
                            If Candidate.Token.RowIndex < 1 OrElse Candidate.Token.RowIndex > Schema27RowCount Then
                                FailureText = "magic expression literal identity is invalid": Exit For
                            End If
                            HandledNumericTokens(Candidate.Token.RowIndex) = 1
                            If ComparedNumericTokens(Candidate.Token.RowIndex) = 0 Then _
                                MagicConsiderNumber Candidate, Operation.Result, -1, PolicyIndex, TypeMask, _
                                    Values(), ValueCount, Unevaluated(), Adjacency, SourceBytes(), _
                                    VerifiedFiles(), FileCount, Pending(), PendingCount, PendingBucketHeads(), _
                                    PendingNext(), PendingTextBytes, _
                                    WorkLeft, FailureText
                        End If
                    End If
                    If Len(FailureText) Then Exit For
                Next Operand
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    ' A bare literal in an assignment, return, call argument or declaration
    ' has no binary parent. Keep the outer group/sign value and ignore its
    ' child literal so -1 and 1 retain distinct configured values.
    RowIndex = Schema27First("EX")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As String FamilyText = Schema27Value(RowIndex, 2), OperatorText = Schema27Value(RowIndex, 3)
        If FamilyText = "group" OrElse (FamilyText = "unary" AndAlso _
           (OperatorText = "negate" OrElse OperatorText = "unary-plus")) Then
            Dim As LongInt ExpressionId = Schema27Number(RowIndex, 1)
            Dim As SemanticExpressionFact Fact
            If ExpressionId < 1 OrElse ExpressionId > MaxExpressionId OrElse _
               SemanticExpressionRead(ExpressionId, Fact) = 0 Then
                FailureText = "magic wrapper result is unavailable": Exit Do
            End If
            If WrapperChildExpressions(ExpressionId) = 0 AndAlso Unevaluated(ExpressionId) = 0 Then
                Dim As MagicComparisonLiteral Candidate
                If MagicReadLiteral(Fact, Adjacency, Candidate, WorkLeft, FailureText, 0) Then
                    If Candidate.KindText = "int" OrElse Candidate.KindText = "float" Then
                        If Candidate.Token.RowIndex < 1 OrElse Candidate.Token.RowIndex > Schema27RowCount Then
                            FailureText = "magic wrapper literal identity is invalid": Exit Do
                        End If
                        HandledNumericTokens(Candidate.Token.RowIndex) = 1
                        If ComparedNumericTokens(Candidate.Token.RowIndex) = 0 Then _
                            MagicConsiderNumber Candidate, Fact, 0, PolicyIndex, TypeMask, Values(), _
                                ValueCount, Unevaluated(), Adjacency, SourceBytes(), VerifiedFiles(), _
                                FileCount, Pending(), PendingCount, PendingBucketHeads(), PendingNext(), _
                                PendingTextBytes, WorkLeft, FailureText
                    End If
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    ' The counted parser literal closure also contains direct expression roots
    ' such as numeric initializers and function arguments with no EX parent.
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "expression" AndAlso _
           Schema27Value(RowIndex, 3) = "numeric-literal-kind" Then
            Dim As LongInt ExpressionId = Schema27Number(RowIndex, 2), ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 2))
            If ExpressionId < 1 OrElse ExpressionRow < 1 OrElse _
               Schema27Rows(ExpressionRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then
                FailureText = "magic literal expression closure is invalid": Exit Do
            End If
            If ComparedNumericTokens(ExpressionRow) = 0 AndAlso HandledNumericTokens(ExpressionRow) = 0 Then
                Dim As SemanticExpressionFact Fact
                If SemanticExpressionRead(ExpressionId, Fact) = 0 Then
                    FailureText = "magic literal expression is unavailable": Exit Do
                End If
                Dim As MagicComparisonLiteral Candidate
                If MagicReadLiteral(Fact, Adjacency, Candidate, WorkLeft, FailureText, 0) Then
                    If Candidate.KindText = "int" OrElse Candidate.KindText = "float" Then
                        HandledNumericTokens(Candidate.Token.RowIndex) = 1
                        MagicConsiderNumber Candidate, Fact, 0, PolicyIndex, TypeMask, Values(), _
                            ValueCount, Unevaluated(), Adjacency, SourceBytes(), VerifiedFiles(), _
                            FileCount, Pending(), PendingCount, PendingBucketHeads(), PendingNext(), _
                            PendingTextBytes, WorkLeft, FailureText
                    End If
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    If WorkLeft < 0 Then FailureText = "magic comparison traversal budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: magic comparison publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText, "num"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_magic_comparison.bi
