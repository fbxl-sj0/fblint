' Project: fb-linter numeric intrinsic checks
' File: fb_linter_unused_rounding.bi
' Purpose: Review rounding of direct whole floating-point literals.
' Responsibilities: Native operation identity, exact value/type and parsed literals.
' This file intentionally does NOT parse macro replacement text or rewrite expressions.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_UNUSED_ROUNDING_BI
#Define FB_LINTER_UNUSED_ROUNDING_BI

' Local scratch belongs to the synchronous root pass. Findings are published
' only after every source revision and candidate site has been checked.
Const UNUSED_ROUNDING_WORK_LIMIT As LongInt = 268435456
Const UNUSED_ROUNDING_SITE_LIMIT As Integer = 250000
' A numeric token can occupy four bytes per character in a wide source file.
Const UNUSED_ROUNDING_TOKEN_BYTE_LIMIT As LongInt = 4096
' The current numeric lexer keeps at most 63 canonical characters plus its
' terminator. Macro re-lexing can call a clipped 63-character prefix complete.
' Without verified source/transported payload provenance, this remains an
' uncertainty boundary, not a predicate that reports a warning.
Const UNUSED_ROUNDING_GENERATED_CANONICAL_LIMIT As Integer = 63

' -------------------------------------------------------------------------
' Finite whole values and original literal spelling
' -------------------------------------------------------------------------

Function UnusedRoundingWholeBits(ByVal Bits As ULongInt) As Integer
    Dim As Integer ExponentBits = CInt((Bits Shr 52) And 2047ull)
    Dim As ULongInt FractionBits = Bits And &h000fffffffffffffull
    ' IEEE binary64 has a bias of 1023 and 52 stored fraction bits. Testing
    ' those bits avoids converting a large floating value into an integer.
    If ExponentBits = 0 Then Return (FractionBits = 0)
    If ExponentBits < 1023 OrElse ExponentBits = 2047 Then Return 0
    If ExponentBits >= 1075 Then Return -1
    Dim As Integer FractionPlaces = 1075 - ExponentBits
    Return ((FractionBits And ((1ull Shl FractionPlaces) - 1ull)) = 0)
End Function

Function UnusedRoundingWrittenWhole(ByRef SourceText As String) As Integer
    Dim As String TokenText = SourceText
    Dim As Integer AfterToken, SuffixPosition
    Dim As String Ch = Right(TokenText, 1)
    If Len(Ch) AndAlso InStr("!#", Ch) Then TokenText = Left(TokenText, Len(TokenText) - 1)
    If NumericSuffixToken(TokenText, 1, AfterToken, SuffixPosition) = 0 OrElse _
       AfterToken <> Len(TokenText) + 1 Then Return 0
    If SuffixPosition > 0 Then TokenText = Left(TokenText, SuffixPosition - 1)
    ' Radix literals have no fractional part. The native C record separately
    ' proves that the compiler selected a floating type and a finite value.
    If Left(TokenText, 1) = "&" Then Return -1
    TokenText = UCase(TokenText)
    For Position As Integer = 1 To Len(TokenText)
        If Mid(TokenText, Position, 1) = "D" Then Mid(TokenText, Position, 1) = "E"
    Next Position
    ' The native lexer accepts a missing exponent as zero. Normalize that
    ' accepted spelling for VAL, rather than interpreting a suffix as text.
    Ch = Right(TokenText, 1)
    If Ch = "E" OrElse Ch = "+" OrElse Ch = "-" Then TokenText += "0"
    Dim As ConversionFloat64 WrittenValue
    WrittenValue.Value = Val(TokenText)
    ' A Single token such as 1.00000001F narrows to 1.0. Reading the original
    ' decimal at Double precision keeps it from becoming a false positive.
    Return UnusedRoundingWholeBits(WrittenValue.Bits)
End Function

' The lexer can bound its canonical spelling while retaining a longer original
' float payload. Prefer that complete compiler receipt, including late digits
' and exponents, before using the older complete canonical-token contract.
Function UnusedRoundingLiteralText(ByRef Literal As SemanticNumericLiteral, ByRef Text As String, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Text = ""
    Dim As String IdentityText = LTrim(Str(Literal.Expression.Identity))
    Dim As LongInt OriginalComplete = Schema27Find("K", "expression", IdentityText, "original-float-text-complete")
    If OriginalComplete > 0 Then
        ' Honest incompleteness survives macro re-lexing, even when that short
        ' canonical prefix by itself has been advertised as a complete token.
        If Schema27Value(OriginalComplete, 4) <> "1" Then
            FailureText = "unused rounding complete original float spelling is unavailable": Return 0
        End If
        Text = ExpressionReceiptProperty(IdentityText, "original-float-text")
    ElseIf Literal.TextComplete Then
        Text = Literal.CanonicalText
    Else
        FailureText = "unused rounding complete float spelling is unavailable": Return 0
    End If
    If Len(Text) = 0 OrElse Len(Text) > UNUSED_ROUNDING_TOKEN_BYTE_LIMIT Then
        FailureText = "unused rounding float spelling exceeds its limit": Return 0
    End If
    Dim As Integer WrittenPayload
    If Literal.Radix = "decimal" AndAlso _
       ExpressionReceiptCapability(Literal.Expression.ModuleOrdinal, "macro-numeric-payloads") Then
        ' The accepted shared reader already checks the expansion identity,
        ' replacement-unit offset and module ownership of this compound fact.
        ' Only physical source or transported payloads discharge uncertainty;
        ' newly generated replacement text is not a captured written operand.
        Dim As String ProvenanceText = ExpressionReceiptProperty(IdentityText, "original-float-provenance")
        Dim As Integer FirstTab = InStr(ProvenanceText, Chr(9))
        If FirstTab < 2 Then FailureText = "unused rounding original float provenance is unavailable": Return 0
        Dim As String ProvenanceKind = Left(ProvenanceText, FirstTab - 1)
        WrittenPayload = (ProvenanceKind = "source" OrElse ProvenanceKind = "transported")
        If WrittenPayload = 0 AndAlso ProvenanceKind <> "generated" Then
            FailureText = "unused rounding original float provenance is unavailable": Return 0
        End If
    End If
    If WrittenPayload = 0 AndAlso _
       (Literal.TextComplete = 0 OrElse Len(Literal.CanonicalText) >= UNUSED_ROUNDING_GENERATED_CANONICAL_LIMIT) AndAlso _
       Len(Text) <= Len(Literal.CanonicalText) Then
        Dim As SemanticExpressionOrigin Origin
        If SemanticExpressionGetOrigin(Literal.Expression, Origin, WorkLeft) = 0 Then
            FailureText = "unused rounding original float origin is unavailable": Return 0
        End If
        ' Older producers and generated token pastes can still supply clipped
        ' text. Refuse atomically rather than reporting through a valid prefix.
        If Origin.Generated Then
            FailureText = "unused rounding generated float requires untruncated original payload": Return 0
        End If
    End If
    Return -1
End Function

' -------------------------------------------------------------------------
' Native literal ownership and type-preserving intrinsic sites
' -------------------------------------------------------------------------

Function UnusedRoundingLocation(ByVal LocationRow As LongInt, ByRef Site As FormalSpanFinding, _
    ByRef Text As String, SourceBytes() As String, VerifiedFiles() As LongInt, _
    ByVal FileCount As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
    If Schema27Value(LocationRow, 11) <> "mapped" OrElse FileRow = 0 OrElse _
       Schema27Number(LocationRow, 5) < 1 OrElse Schema27Number(LocationRow, 5) > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
       Schema27Number(LocationRow, 6) < 0 OrElse Schema27Number(LocationRow, 6) >= CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
       Schema27Number(LocationRow, 7) > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
       Schema27Number(LocationRow, 8) > CONSTRUCT_METRIC_POSITION_LIMIT Then
        FailureText = "unused rounding physical coordinates are unavailable": Return 0
    End If
    Dim As Integer Slot = 1
    Do While Slot <= FileCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "unused rounding source lookup budget exceeded": Return 0
        If VerifiedFiles(Slot) = FileRow Then Exit Do
        Slot += 1
    Loop
    If Slot > FileCount Then FailureText = "unused rounding source revision is unavailable": Return 0
    ' A shortened byte slice can still spell a valid number. Check its decoded
    ' end coordinate as well, instead of treating a valid prefix as the token.
    If LiteralSourceDecode(SourceBytes(Slot), FileRow, LocationRow, Text, WorkLeft, FailureText) = 0 Then Return 0
    Site.Path = Schema27Value(FileRow, 2)
    Site.LineNumber = CInt(Schema27Number(LocationRow, 5))
    Site.ColumnNumber = CInt(Schema27Number(LocationRow, 6)) + 1
    Return -1
End Function

Function UnusedRoundingStageNative(ByVal RowIndex As LongInt, ByRef Site As FormalSpanFinding, _
    ByRef Eligible As Integer, SourceBytes() As String, VerifiedFiles() As LongInt, _
    ByVal FileCount As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Eligible = 0
    Dim As SemanticExpressionFact ParentFact, ChildFact
    If SemanticExpressionRead(Schema27Number(RowIndex, 1), ParentFact) = 0 OrElse _
       SemanticExpressionRead(Schema27Number(RowIndex, 4), ChildFact) = 0 Then
        FailureText = "unused rounding typed expression facts are unavailable": Return 0
    End If
    Dim As SemanticNumericLiteral Literal
    If SemanticExpressionFindLiteral(ChildFact, Literal, WorkLeft) = 0 Then
        If WorkLeft < 0 Then FailureText = "unused rounding literal provenance budget exceeded": Return 0
        Return -1
    End If
    If Literal.Kind <> "float" OrElse _
       ChildFact.ValueKind <> "float64-bits" Then Return -1
    ' INT and FIX preserve the floating operand type. A contradictory result
    ' receipt is malformed evidence, not an ordinary negative rule match.
    If SemanticExpressionSameType(ParentFact, ChildFact) = 0 Then
        FailureText = "unused rounding result type does not preserve its operand": Return 0
    End If
    ' Native literal receipts supply meaning, but a supplied physical range
    ' must still agree with its decoded coordinates. Do not publish through a
    ' contradictory legacy range merely because the newer value receipt exists.
    Dim As LongInt ChildLocation = Schema27Find("LOC", "expression", LTrim(Str(ChildFact.Identity)), "range")
    If Schema27Value(ChildLocation, 11) = "mapped" Then
        Dim As FormalSpanFinding InputSite
        Dim As String InputText
        If UnusedRoundingLocation(ChildLocation, InputSite, InputText, SourceBytes(), VerifiedFiles(), _
            FileCount, WorkLeft, FailureText) = 0 Then Return 0
    End If
    Dim As ULongInt ChildBits, ParentBits
    If ConversionFloatBits(ChildFact.ValueText, ChildBits) = 0 Then
        FailureText = "unused rounding operand value is unavailable": Return 0
    End If
    If UnusedRoundingWholeBits(ChildBits) = 0 Then Return -1
    Dim As String WrittenText
    If UnusedRoundingLiteralText(Literal, WrittenText, WorkLeft, FailureText) = 0 Then Return 0
    WorkLeft -= Len(WrittenText)
    If WorkLeft < 0 Then FailureText = "unused rounding spelling budget exceeded": Return 0
    If UnusedRoundingWrittenWhole(WrittenText) = 0 Then Return -1
    If ParentFact.ValueKind <> "float64-bits" OrElse _
       ConversionFloatBits(ParentFact.ValueText, ParentBits) = 0 OrElse ParentBits <> ChildBits Then
        FailureText = "unused rounding result does not preserve its operand value": Return 0
    End If
    Dim As SemanticExpressionOrigin Origin
    If SemanticExpressionGetOrigin(ParentFact, Origin, WorkLeft, -1) = 0 Then
        FailureText = "unused rounding reporting origin is unavailable": Return 0
    End If
    If Schema27Number(Origin.LocationRow, 10) - Schema27Number(Origin.LocationRow, 9) > UNUSED_ROUNDING_TOKEN_BYTE_LIMIT Then
        FailureText = "unused rounding reporting token exceeds its limit": Return 0
    End If
    Dim As String AnchorText
    If UnusedRoundingLocation(Origin.LocationRow, Site, AnchorText, SourceBytes(), VerifiedFiles(), _
        FileCount, WorkLeft, FailureText) = 0 Then Return 0
    Dim As String ExpectedText = IIf(Schema27Value(RowIndex, 3) = "floor", "INT", "FIX")
    If Origin.Generated = 0 AndAlso UCase(AnchorText) <> ExpectedText Then
        FailureText = "unused rounding native operator does not match its physical token": Return 0
    End If
    ' Generated operations use the real caller's invocation-name anchor. The
    ' native literal receipt supplies meaning; AnchorText is never reparsed as
    ' replacement code and is never offered as an editable expression range.
    Site.NameText = IIf(ExpectedText = "INT", "Int", "Fix")
    Eligible = -1
    Return -1
End Function

Function UnusedRoundingStage(ByVal RowIndex As LongInt, ByRef Site As FormalSpanFinding, _
    ByRef Eligible As Integer, SourceBytes() As String, VerifiedFiles() As LongInt, _
    ByVal FileCount As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Eligible = 0
    Dim As String ParentId = Schema27Value(RowIndex, 1), ChildId = Schema27Value(RowIndex, 4)
    Dim As LongInt ParentRow = Schema27Find("E", ParentId), ChildRow = Schema27Find("E", ChildId)
    If ExpressionReceiptCapability(Schema27Rows(ParentRow).ModuleOrdinal, "parsed-numeric-literals") Then
        Return UnusedRoundingStageNative(RowIndex, Site, Eligible, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText)
    End If
    If ChildRow = 0 OrElse Schema27Find("EX", ChildId) > 0 OrElse _
       Schema27Number(ChildRow, 8) <> FBLINT_SEMANTIC_NODE_CLASS_CONST OrElse _
       Len(Schema27Value(ChildRow, 10)) > 0 Then Return -1
    Dim As LongInt ChildValue = Schema27Find("C", "expression", ChildId)
    If ChildValue = 0 Then
        FailureText = "unused rounding constant operand value is unavailable": Return 0
    End If
    If Schema27Value(ChildValue, 3) <> "float64-bits" Then Return -1
    Dim As ULongInt ChildBits
    Dim As String ChildValueText = Schema27Value(ChildValue, 4)
    If ConversionFloatBits(ChildValueText, ChildBits) = 0 Then
        FailureText = "unused rounding operand value is unavailable": Return 0
    End If
    If UnusedRoundingWholeBits(ChildBits) = 0 Then Return -1
    Dim As LongInt ChildLocation = Schema27Find("LOC", "expression", ChildId, "range")
    Dim As LongInt ParentLocation = Schema27Find("LOC", "expression", ParentId, "operator")
    ' Generated operands and operators need native literal ownership receipts.
    ' A macro's replacement text or final folded value does not supply them.
    If Schema27Find("MR", "expression", ParentId, "operator") > 0 OrElse _
       Schema27Find("MR", "expression", ChildId, "start") > 0 Then Return -1
    If Schema27Value(ChildLocation, 11) <> "mapped" OrElse _
       Schema27Value(ParentLocation, 11) <> "mapped" OrElse _
       Schema27Value(ChildLocation, 4) <> Schema27Value(RowIndex, 6) OrElse _
       Schema27Value(ParentLocation, 4) <> Schema27Value(RowIndex, 6) Then
        FailureText = "unused rounding physical origin is unavailable": Return 0
    End If
    If Schema27Number(ChildLocation, 10) - Schema27Number(ChildLocation, 9) > UNUSED_ROUNDING_TOKEN_BYTE_LIMIT OrElse _
       Schema27Number(ParentLocation, 10) - Schema27Number(ParentLocation, 9) > UNUSED_ROUNDING_TOKEN_BYTE_LIMIT Then
        FailureText = "unused rounding token range exceeds its limit": Return 0
    End If
    Dim As FormalSpanFinding OperandSite
    Dim As String OperandText, OperatorText
    If UnusedRoundingLocation(ChildLocation, OperandSite, OperandText, SourceBytes(), VerifiedFiles(), _
        FileCount, WorkLeft, FailureText) = 0 Then Return 0
    WorkLeft -= Len(OperandText)
    If WorkLeft < 0 Then FailureText = "unused rounding spelling budget exceeded": Return 0
    If UnusedRoundingWrittenWhole(OperandText) = 0 Then Return -1
    Dim As LongInt ChildType = Schema27Find("NT", "expression", ChildId, "value")
    Dim As LongInt ParentType = Schema27Find("NT", "expression", ParentId, "value")
    If ChildType = 0 OrElse ParentType = 0 Then
        FailureText = "unused rounding native type is unavailable": Return 0
    End If
    Dim As String PrimitiveText = Schema27Value(ChildType, 4)
    Dim As LongInt ExpectedBytes
    Select Case PrimitiveText
    Case "single": ExpectedBytes = 4
    Case "double": ExpectedBytes = 8
    Case Else: FailureText = "unused rounding floating operand type is invalid": Return 0
    End Select
    If Schema27Value(ParentType, 4) <> PrimitiveText OrElse _
       Schema27Number(ChildType, 9) <> ExpectedBytes OrElse Schema27Number(ParentType, 9) <> ExpectedBytes OrElse _
       Schema27Number(ChildRow, 12) <> Schema27Number(ParentRow, 12) OrElse _
       Schema27Number(ChildRow, 14) <> Schema27Number(ParentRow, 14) Then
        FailureText = "unused rounding result type does not preserve its operand": Return 0
    End If
    Dim As LongInt ParentValue = Schema27Find("C", "expression", ParentId)
    Dim As ULongInt ParentBits
    Dim As String ParentValueText = Schema27Value(ParentValue, 4)
    If Schema27Value(ParentValue, 3) <> "float64-bits" OrElse _
       ConversionFloatBits(ParentValueText, ParentBits) = 0 OrElse ParentBits <> ChildBits Then
        FailureText = "unused rounding result does not preserve its operand value": Return 0
    End If
    If UnusedRoundingLocation(ParentLocation, Site, OperatorText, SourceBytes(), VerifiedFiles(), _
        FileCount, WorkLeft, FailureText) = 0 Then Return 0
    Dim As String ExpectedText = IIf(Schema27Value(RowIndex, 3) = "floor", "INT", "FIX")
    If UCase(OperatorText) <> ExpectedText Then
        FailureText = "unused rounding native operator does not match its physical token": Return 0
    End If
    Site.NameText = IIf(ExpectedText = "INT", "Int", "Fix")
    Eligible = -1
    Return -1
End Function

' -------------------------------------------------------------------------
' Bounded verification and decoded suppression-aware publication
' -------------------------------------------------------------------------

#Include Once "fb_linter_unused_rounding_calls.bi"

Sub RunUnusedRoundingChecks(ByRef RootPath As String)
    If SemanticUnusedRoundingEnabled() = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ConstantExpressionFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: unused rounding requires complete compiler ownership for " + RootPath
        Exit Sub
    End If
    Dim As LongInt WorkLeft = UNUSED_ROUNDING_WORK_LIMIT, ByteCount, RowIndex
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT), FailureText
    Dim As Integer FileCount, PendingCount
    Dim As FormalSpanFinding Pending()
    ReDim Pending(0 To 31)
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    RowIndex = Schema27First("EX")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "unused rounding expression budget exceeded": Exit Do
        If Schema27Value(RowIndex, 2) = "intrinsic-unary" AndAlso _
           (Schema27Value(RowIndex, 3) = "floor" OrElse Schema27Value(RowIndex, 3) = "truncate") Then
            Dim As FormalSpanFinding Site
            Dim As Integer Eligible
            If UnusedRoundingStage(RowIndex, Site, Eligible, SourceBytes(), VerifiedFiles(), _
                FileCount, WorkLeft, FailureText) = 0 Then Exit Do
            If Eligible Then
                If PendingCount >= UNUSED_ROUNDING_SITE_LIMIT Then FailureText = "unused rounding site limit exceeded": Exit Do
                If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2)
                Pending(PendingCount) = Site: PendingCount += 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) = 0 Then
        UnusedRoundingStageCalls Pending(), PendingCount, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText
    End If
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount > 0 AndAlso PendingCount > WorkLeft \ (CLngInt(FindingCount) + PendingCount) Then
        RecordAnalysisFailure "fb-linter: unused rounding publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Slot As Integer = 0 To PendingCount - 1
        Dim As String ProviderText = IIf(Pending(Slot).NameText = "Int" OrElse Pending(Slot).NameText = "Fix", "Built-in ", "C library ")
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            "FBL-NUM-041", ProviderText + Pending(Slot).NameText + _
            " rounds a whole floating-point literal without changing its native value or type. " + _
            "Review the unnecessary rounding; no automatic rewrite is applied.", "num"
    Next Slot
End Sub

#EndIf
' end of fb_linter_unused_rounding.bi
