' Project: fb-linter extension comparison policy
' File: fb_linter_extension_case.bi
' Purpose: Review case-sensitive native suffix tests against extension-like literals.
' Responsibilities: Exact Right applications, literal values and Unicode case properties.
' This file intentionally does NOT infer paths, inspect filesystems or rewrite comparisons.
#Ifndef FB_LINTER_EXTENSION_CASE_BI
#Define FB_LINTER_EXTENSION_CASE_BI
#Include Once "fb_linter_unicode_case_properties.bi"
#Include Once "fb_linter_semantic_string_values.bi"

Const EXTENSION_CASE_WORK_LIMIT As LongInt = 32000000

Private Function ExtensionCaseCallSlots(ByRef Calls As SemanticCallIndex, Slots() As Long, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim Slots(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "extension call indexing budget exceeded", FailureText) = 0 Then Return 0
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt NodeRow = Schema27Find("N", Schema27Value(RowIndex, 2))
            Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 4))
            Dim As LongInt TypeRow = Schema27Find("T", Schema27Value(NodeRow, 9))
            Dim As Integer SameType = (Schema27Value(NodeRow, 8) = Schema27Value(ExpressionRow, 12))
            If Schema27Value(TypeRow, 18) = "runtime" AndAlso _
               Schema27Number(NodeRow, 8) = (Schema27Number(ExpressionRow, 12) Or 32) Then SameType = -1
            If Schema27Number(NodeRow, 4) = 9 AndAlso Schema27Number(ExpressionRow, 8) = 9 AndAlso _
               Schema27Value(NodeRow, 9) = Schema27Value(ExpressionRow, 13) AndAlso SameType Then
                Dim As LongInt Slot = Calls.RowToNode(NodeRow)
                If Slots(ExpressionRow) <> 0 AndAlso Slots(ExpressionRow) <> Slot Then
                    FailureText = "extension source application is ambiguous": Return 0
                End If
                Slots(ExpressionRow) = CLng(Slot)
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Private Function ExtensionCaseLiteral(ByRef InputFact As SemanticExpressionFact, Literals() As UByte, _
    ByRef Result As SemanticExpressionFact, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As SemanticExpressionFact Current
    If SemanticExpressionUngroup(InputFact, Current, WorkLeft) = 0 Then FailureText = "extension literal grouping is unavailable": Return 0
    Dim As SemanticExpressionFact NoFact
    Result = NoFact
    For Depth As Integer = 0 To 127
        If SemanticValueSpendWork(WorkLeft, "extension literal provenance budget exceeded", FailureText) = 0 Then Return 0
        If Current.OperatorRow > 0 OrElse Current.ClassId <> 17 Then Return -1
        If Literals(Current.RowIndex) Then Result = Current: Return -1
        If Schema27Find("K", "expression", LTrim(Str(Current.Identity)), "string-intrinsic-kind") > 0 Then Return -1
        Dim As SemanticExpressionFact Previous
        If SemanticExpressionPredecessor(Current, Previous) = 0 Then Return -1
        If Previous.Identity >= Current.Identity OrElse Previous.StatementRow <> Current.StatementRow OrElse _
           Previous.ClassId <> Current.ClassId OrElse Previous.SymbolId <> Current.SymbolId OrElse _
           SemanticExpressionSameType(Previous, Current) = 0 Then Return -1
        Current = Previous
    Next Depth
    FailureText = "extension literal provenance depth exceeded": Return 0
End Function

' Return native suffix length units, not UTF-8 bytes for every domain. The
' upstream size restriction is separately measured as2..6 UTF-8 bytes after
' decoding Unicode scalars. String is byte-counted, WString uses target wchar
' units and UString uses Unicode scalars. Unknown locale conversion stays quiet.
Private Function ExtensionCasePattern(ByRef LiteralFact As SemanticExpressionFact, ByVal Family As Integer, _
    ByRef NativeCount As LongInt, ByRef Eligible As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Eligible = 0: NativeCount = 0
    Dim As ULong Units()
    Dim As Integer UnitCount, Known, WideBytes
    If Family = 2 Then WideBytes = CInt(Schema27Number(Schema27Find("Y", LTrim(Str(LiteralFact.ModuleOrdinal)), "7"), 4))
    If LiteralFact.ValueKind = "wide-units" AndAlso Family <> 1 Then
        Dim As String SymbolText = LTrim(Str(LiteralFact.SymbolId))
        Dim As LongInt PrefixRow = Schema27Find("K", "symbol", SymbolText, "literal-target-wide-prefix")
        Dim As LongInt WidthRow = Schema27Find("K", "symbol", SymbolText, "literal-target-wide-unit-bytes")
        If PrefixRow = 0 OrElse WidthRow = 0 Then FailureText = "extension wide literal target value is unavailable": Return 0
        WideBytes = CInt(Schema27Number(WidthRow, 4))
        Dim As String PrefixText = Schema27Value(PrefixRow, 4)
        ' A NUL is not an extension character. Inspect the original complete
        ' payload too, so a terminated target prefix cannot hide its suffix.
        For Position As Integer = 1 To Len(LiteralFact.ValueText) Step 8
            If ValULng("&H" + Mid(LiteralFact.ValueText, Position, 8)) = 0 Then Return -1
        Next Position
        UnitCount = Len(PrefixText) \ 8
        If UnitCount < 2 OrElse UnitCount > 6 Then Return -1
        ReDim Units(0 To UnitCount - 1)
        For Position As Integer = 0 To UnitCount - 1
            Units(Position) = CULng(ValULng("&H" + Mid(PrefixText, Position * 8 + 1, 8)))
        Next Position
        Known = -1
    Else
        If SemanticStringConstantUnits(LiteralFact, WideBytes, Units(), UnitCount, Known, WorkLeft, FailureText) = 0 Then Return 0
    End If
    If Known = 0 OrElse UnitCount < 2 OrElse UnitCount > 6 Then Return -1
    NativeCount = UnitCount
    Dim As ULong Scalars(0 To 5)
    Dim As Integer ScalarCount
    If WideBytes = 0 Then
        Dim As String Utf8Text = Space(UnitCount)
        For Slot As Integer = 0 To UnitCount - 1
            Utf8Text[Slot] = CUByte(Units(Slot))
        Next Slot
        Dim As Integer Position = 1, ByteLength
        Dim As UInteger Scalar
        Do While Position <= Len(Utf8Text)
            If SourceLengthReadScalar(Utf8Text, Position, -1, Scalar, ByteLength) = 0 Then Return -1
            Scalars(ScalarCount) = Scalar: ScalarCount += 1: Position += ByteLength
        Loop
    Else
        Dim As Integer Slot
        Do While Slot < UnitCount
            Dim As ULong Scalar = Units(Slot)
            If WideBytes = 2 AndAlso Scalar >= &HD800UL AndAlso Scalar <= &HDBFFUL Then
                If Slot + 1 >= UnitCount OrElse Units(Slot + 1) < &HDC00UL OrElse Units(Slot + 1) > &HDFFFUL Then Return -1
                Scalar = &H10000UL + ((Scalar - &HD800UL) Shl 10) + (Units(Slot + 1) - &HDC00UL): Slot += 1
            ElseIf Scalar >= &HD800UL AndAlso Scalar <= &HDFFFUL Then
                Return -1
            End If
            If Scalar > &H10FFFFUL Then Return -1
            Scalars(ScalarCount) = Scalar: ScalarCount += 1: Slot += 1
        Loop
    End If
    If ScalarCount < 2 OrElse Scalars(0) <> Asc(".") Then Return -1
    If Family = 3 Then NativeCount = ScalarCount
    Dim As Integer Utf8Bytes = 1, AllUpper = -1, AllLower = -1, HasCase
    For Slot As Integer = 1 To ScalarCount - 1
        Dim As ULong Scalar = Scalars(Slot)
        If Scalar <= &H7FUL Then
            Utf8Bytes += 1
        ElseIf Scalar <= &H7FFUL Then
            Utf8Bytes += 2
        ElseIf Scalar <= &HFFFFUL Then
            Utf8Bytes += 3
        Else
            Utf8Bytes += 4
        End If
        If Scalar >= Asc("0") AndAlso Scalar <= Asc("9") Then Continue For
        Dim As Integer CaseKind = UnicodeCaseProperty(Scalar)
        If CaseKind <> 1 Then AllUpper = 0
        If CaseKind <> 2 Then AllLower = 0
        If CaseKind <> 0 Then HasCase = -1
    Next Slot
    Eligible = (Utf8Bytes >= 2 AndAlso Utf8Bytes <= 6 AndAlso HasCase AndAlso (AllUpper OrElse AllLower))
    Return -1
End Function

Private Function ExtensionCaseRight(ByRef InputFact As SemanticExpressionFact, ByRef Calls As SemanticCallIndex, _
    Slots() As Long, ByRef Family As Integer, ByRef CallSlot As LongInt, ByRef Receiver As SemanticExpressionFact, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Family = 0: CallSlot = 0
    Dim As SemanticExpressionFact Fact
    If SemanticExpressionUngroup(InputFact, Fact, WorkLeft) = 0 Then FailureText = "extension Right grouping is unavailable": Return 0
    If Fact.ClassId <> 9 OrElse Fact.OperatorRow > 0 OrElse Fact.PointerDepth <> 0 Then Return -1
    Dim As String ProcedureText = LTrim(Str(Fact.SymbolId))
    Dim As LongInt TypeRow = Schema27Find("T", ProcedureText)
    If Schema27Value(TypeRow, 18) <> "runtime" Then Return -1
    Dim As String PrimitiveText
    Select Case Schema27Value(TypeRow, 15)
    Case "fb_RIGHT": Family = 1: PrimitiveText = "string"
    Case "fb_WstrRight": Family = 2: PrimitiveText = "wstring"
    Case "fb_UStrRight": Family = 3: PrimitiveText = "ustring"
    Case Else: Return -1
    End Select
    If Fact.Primitive <> PrimitiveText Then Family = 0: Return -1
    CallSlot = Slots(Fact.RowIndex)
    If CallSlot = 0 Then Family = 0: Return -1
    If Calls.Nodes(CallSlot).SourceAmbiguous Then FailureText = "extension Right source is ambiguous": Return 0
    Dim As LongInt CallRow = Calls.Nodes(CallSlot).RowIndex
    Dim As LongInt ProcedureRow = Schema27Find("F", ProcedureText)
    Dim As LongInt FormalRow = Schema27Find("G", ProcedureText, "0"), CountRow = Schema27Find("G", ProcedureText, "1")
    Dim As LongInt FormalType = Schema27Find("NT", "symbol", Schema27Value(FormalRow, 2), "value")
    Dim As LongInt CountType = Schema27Find("NT", "symbol", Schema27Value(CountRow, 2), "value")
    If Schema27Property(Schema27Value(CallRow, 1), "call-kind") <> "runtime" OrElse _
       Schema27Number(ProcedureRow, 4) <> 2 OrElse Schema27Number(ProcedureRow, 6) <> 0 OrElse _
       Schema27Number(ProcedureRow, 7) <> (Fact.Dtype Or 32) OrElse _
       Schema27Value(FormalRow, 4) <> "byref" OrElse Schema27Value(FormalType, 4) <> PrimitiveText OrElse _
       Schema27Number(FormalType, 5) <> 0 OrElse Schema27Number(FormalType, 6) <> 0 OrElse _
       Schema27Value(CountRow, 4) <> "byval" OrElse Schema27Value(CountType, 4) <> "integer" OrElse _
       Schema27Number(CountType, 5) <> 0 OrElse Schema27Number(CountType, 6) <> 0 Then
        FailureText = "extension Right runtime signature is inconsistent": Return 0
    End If
    Dim As LongInt ArgumentSlot
    If SemanticCallArgument(Calls, CallSlot, 0, ArgumentSlot, Receiver, WorkLeft, FailureText) = 0 Then Return 0
    Return -1
End Function

Private Function ExtensionCaseNormalized(ByRef InputFact As SemanticExpressionFact, ByRef Normalized As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Normalized = 0
    Dim As SemanticExpressionFact Fact
    If SemanticExpressionUngroup(InputFact, Fact, WorkLeft) = 0 Then FailureText = "extension normalization grouping is unavailable": Return 0
    If Fact.ClassId <> 9 OrElse Fact.OperatorRow > 0 Then Return -1
    Dim As LongInt TypeRow = Schema27Find("T", LTrim(Str(Fact.SymbolId)))
    If Schema27Value(TypeRow, 18) <> "runtime" Then Return -1
    Select Case Schema27Value(TypeRow, 15)
    Case "fb_StrLcase2", "fb_StrUcase2", "fb_WstrLcase2", "fb_WstrUcase2", "fb_UStrLcase", "fb_UStrUcase"
        Normalized = -1
    End Select
    Return -1
End Function

Sub RunExtensionCaseChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-STR-031"
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled(RuleId, "string") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: extension comparison needs complete native ownership for " + RootPath: Exit Sub
    End If
    Dim As String Required(0 To 5) = {"parsed-expression-origins", "parsed-macro-expressions", _
        "selected-call-argument-inputs", "procedure-linkage", "string-literal-inputs", "parsed-string-format-inputs"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Slot As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Slot)) = 0 Then
                RecordAnalysisFailure "fb-linter: extension comparison needs " + Required(Slot) + " for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = EXTENSION_CASE_WORK_LIMIT, ByteCount
    Dim As String FailureText, Bytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If DeniedVerifySources(Bytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As SemanticCallIndex Calls
    Dim As Long Slots()
    If SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 OrElse ExtensionCaseCallSlots(Calls, Slots(), WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As ParsedLiteralInput LiteralInputs()
    Dim As LongInt LiteralCount
    If IndexParsedLiteralInputs(LiteralInputs(), LiteralCount) = 0 Then
        RecordAnalysisFailure "fb-linter: extension literal input closure is incomplete for " + RootPath: Exit Sub
    End If
    Dim As UByte Literals()
    ReDim Literals(0 To Schema27RowCount)
    For Slot As LongInt = 1 To LiteralCount
        If LiteralInputs(Slot).KindText = "string-literal" Then Literals(Schema27Find("E", LTrim(Str(LiteralInputs(Slot).ExpressionId)))) = 1
    Next Slot
    Dim As OperatorSpacingFinding Pending()
    Dim As Integer PendingCount
    ReDim Pending(0 To 31)
    Dim As LongInt RowIndex = Schema27First("EX")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        If SemanticValueSpendWork(WorkLeft, "extension comparison budget exceeded", FailureText) = 0 Then Exit Do
        Dim As String Code = Schema27Value(RowIndex, 3)
        If Schema27Value(RowIndex, 2) = "binary" AndAlso (Code = "equal" OrElse Code = "not-equal") Then
            Dim As SemanticExpressionFact Fact
            Dim As SemanticExpressionOperation Operation
            If SemanticExpressionRead(Schema27Number(RowIndex, 1), Fact) = 0 OrElse SemanticExpressionGetOperation(Fact, Operation) = 0 Then
                FailureText = "extension original comparison operands are unavailable": Exit Do
            End If
            If Fact.ClassId = 3 AndAlso Schema27Value(Fact.RowIndex, 11) = "builtin" Then
                For Side As Integer = 0 To 1
                    Dim As SemanticExpressionFact Suffix = Operation.OriginalLeft, Pattern = Operation.OriginalRight
                    If Side = 1 Then Suffix = Operation.OriginalRight: Pattern = Operation.OriginalLeft
                    Dim As Integer Family, Normalized, Eligible
                    Dim As LongInt CallSlot, NativeCount, CountSlot
                    Dim As SemanticExpressionFact Receiver, LiteralFact
                    If ExtensionCaseRight(Suffix, Calls, Slots(), Family, CallSlot, Receiver, WorkLeft, FailureText) = 0 Then Exit For
                    If Family = 0 Then Continue For
                    If ExtensionCaseNormalized(Receiver, Normalized, WorkLeft, FailureText) = 0 Then Exit For
                    If Normalized Then Continue For
                    If ExtensionCaseLiteral(Pattern, Literals(), LiteralFact, WorkLeft, FailureText) = 0 Then Exit For
                    If LiteralFact.Identity = 0 Then Continue For
                    If ExtensionCasePattern(LiteralFact, Family, NativeCount, Eligible, WorkLeft, FailureText) = 0 Then Exit For
                    If Eligible = 0 Then Continue For
                    If SemanticCallSelectedArgument(Calls, CallSlot, 1, CountSlot, WorkLeft, FailureText) = 0 Then Exit For
                    Dim As SemanticKnownBits CountBits
                    If SemanticNativeKnownBits(Calls, Calls.Nodes(CountSlot).LeftSlot, CountBits, WorkLeft, FailureText) = 0 Then Exit For
                    If CountBits.OneBits <> CULngInt(NativeCount) OrElse _
                       CountBits.ZeroBits <> (SemanticKnownBitsMask(CountBits.Bits) Xor CULngInt(NativeCount)) Then Continue For
                    Dim As SemanticExpressionOrigin Origin
                    If SemanticExpressionGetOrigin(Fact, Origin, WorkLeft, -1) = 0 Then FailureText = "extension comparison site is unavailable": Exit For
                    If Origin.Generated = 0 Then
                        Dim As String Expected = IIf(Code = "equal", "=", "<>")
                        If OperatorSpacingToken(Origin, Expected, Bytes(), Files(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
                    Else
                        Dim As FormalSpanFinding Site
                        Dim As String AnchorText
                        If UnusedRoundingLocation(Origin.LocationRow, Site, AnchorText, Bytes(), Files(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
                    End If
                    If OperatorSpacingStage(Origin, RuleId, Pending(), PendingCount, FailureText) = 0 Then Exit For
                    Exit For
                Next Side
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String MessageText = "Case-sensitive suffix comparison against an extension-like literal. Review whether matching should ignore case in the original string domain. This opt-in policy does not establish that the value is a filesystem path; preserve length units, conversion, evaluation and Err behavior. No automatic rewrite."
    BeginFindingPublicationPlan WorkLeft
    For Slot As Integer = 0 To PendingCount - 1
        If PlanFindingPublication(Pending(Slot).Site.Path, Pending(Slot).Site.LineNumber, Pending(Slot).Site.ColumnNumber, RuleId, MessageText) = 0 Then Exit For
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: extension publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot).Site
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, MessageText, "string", SEVERITY_WARNING
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_extension_case.bi
