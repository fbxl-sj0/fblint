' Project: fb-linter ASCII comparison policy
' File: fb_linter_ascii_comparison.bi
' Purpose: Review manual ASCII case-folding used only for equality comparisons.
' Responsibilities: Runtime identity, actual mode, canonical values and safe advice.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: RunAsciiComparisonChecks(ByRef RootPath As String).
' This file intentionally does NOT contain:
' - evaluation rewrites, snapshot creation, Err handling or locale conversion.
#Ifndef FB_LINTER_ASCII_COMPARISON_BI
#Define FB_LINTER_ASCII_COMPARISON_BI
#Include Once "fb_linter_semantic_string_values.bi"

Const ASCII_COMPARISON_WORK_LIMIT As LongInt = 32000000

' -------------------------------------------------------------------------
' Original calls and the runtime's explicit ASCII mode
' -------------------------------------------------------------------------

Private Function AsciiComparisonFold(ByRef InputFact As SemanticExpressionFact, _
    ByRef Calls As SemanticCallIndex, CallSlots() As Long, ByRef Direction As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Direction = 0
    Dim As SemanticExpressionFact Fact
    If SemanticExpressionUngroup(InputFact, Fact, WorkLeft) = 0 Then
        FailureText = "ASCII comparison grouping is unavailable": Return 0
    End If
    If Fact.ClassId <> 9 OrElse Schema20Choice(Fact.Primitive, "|string|wstring|ustring|") = 0 OrElse Fact.PointerDepth <> 0 OrElse _
       Fact.OperatorRow > 0 OrElse Fact.SymbolId < 1 Then Return -1
    Dim As String ProcedureText = LTrim(Str(Fact.SymbolId))
    Dim As LongInt TypeRow = Schema27Find("T", ProcedureText)
    If Schema27Value(TypeRow, 18) <> "runtime" Then Return -1
    Dim As String AliasText = Schema27Value(TypeRow, 15)
    Dim As String PrimitiveText
    Dim As Integer Family, FoldDirection
    Select Case AliasText
    Case "fb_StrUcase2": PrimitiveText = "string": Family = 1: FoldDirection = 1
    Case "fb_StrLcase2": PrimitiveText = "string": Family = 1: FoldDirection = -1
    Case "fb_WstrUcase2": PrimitiveText = "wstring": Family = 2: FoldDirection = 1
    Case "fb_WstrLcase2": PrimitiveText = "wstring": Family = 2: FoldDirection = -1
    Case "fb_UStrUcase": PrimitiveText = "ustring": Family = 3: FoldDirection = 1
    Case "fb_UStrLcase": PrimitiveText = "ustring": Family = 3: FoldDirection = -1
    Case Else: Return -1
    End Select
    If Fact.Primitive <> PrimitiveText Then Return -1
    Dim As LongInt Slot = CallSlots(Fact.RowIndex)
    ' Unevaluated/erased expressions have no surviving application. Their
    ' syntax alone does not establish any temporary allocation at runtime.
    If Slot = 0 Then Return -1
    Dim As LongInt CallRow = Calls.Nodes(Slot).RowIndex
    If Schema27Property(Schema27Value(CallRow, 1), "call-kind") <> "runtime" OrElse _
       Schema27Number(CallRow, 9) <> Fact.SymbolId Then Return -1
    If Calls.Nodes(Slot).SourceAmbiguous Then FailureText = "ASCII comparison call origin is ambiguous": Return 0
    Dim As LongInt ProcedureRow = Schema27Find("F", ProcedureText)
    Dim As LongInt FormalRow = Schema27Find("G", ProcedureText, "0")
    Dim As LongInt FormalType = Schema27Find("NT", "symbol", Schema27Value(FormalRow, 2), "value")
    ' UString is a distinct source type, but its UTF-8 runtime entry point
    ' consumes the same FBSTRING descriptor as String. Do not invent a
    ' UString formal that the compiler's actual ABI does not declare.
    Dim As String FormalPrimitive = IIf(Family = 3, "string", PrimitiveText)
    If Schema27Number(ProcedureRow, 4) <> 2 OrElse Schema27Number(ProcedureRow, 6) <> 0 OrElse _
       Schema27Value(FormalRow, 4) <> "byref" OrElse Schema27Value(FormalType, 4) <> FormalPrimitive OrElse _
       Schema27Number(FormalType, 5) <> 0 OrElse Schema27Number(FormalType, 6) <> 0 OrElse _
       SemanticCallFormal(Fact.SymbolId, 1, "int") = 0 Then
        FailureText = "ASCII comparison runtime signature is inconsistent": Return 0
    End If
    Dim As LongInt ModeSlot
    If SemanticCallSelectedArgument(Calls, Slot, 1, ModeSlot, WorkLeft, FailureText) = 0 Then Return 0
    Dim As SemanticKnownBits Bits
    If SemanticNativeKnownBits(Calls, Calls.Nodes(ModeSlot).LeftSlot, Bits, WorkLeft, FailureText) = 0 Then Return 0
    If Bits.OneBits <> 1 OrElse Bits.ZeroBits <> (SemanticKnownBitsMask(Bits.Bits) Xor 1ull) Then Return -1
    ' Encode direction and string domain together. Two folded operands must
    ' agree on both; a byte/wide/Unicode conversion is not a case-fold proof.
    Direction = Family * FoldDirection
    Return -1
End Function

Private Function AsciiComparisonCanonical(ByRef InputFact As SemanticExpressionFact, ByVal Direction As Integer, _
    ByRef Canonical As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Canonical = 0
    Dim As SemanticExpressionFact Fact
    If SemanticExpressionUngroup(InputFact, Fact, WorkLeft) = 0 Then
        FailureText = "ASCII comparison constant grouping is unavailable": Return 0
    End If
    If Fact.PointerDepth <> 0 OrElse Fact.SubtypeId <> 0 Then Return -1
    Dim As Integer WideBytes
    If Abs(Direction) = 2 Then
        If Fact.Primitive <> "wstring" Then Return -1
        WideBytes = CInt(Schema27Number(Schema27Find("Y", LTrim(Str(Fact.ModuleOrdinal)), "7"), 4))
        If WideBytes <> 1 AndAlso WideBytes <> 2 AndAlso WideBytes <> 4 Then
            FailureText = "ASCII comparison wchar width is unavailable": Return 0
        End If
    Else
        If Schema20Choice(Fact.Primitive, "|string|zstring|fixed-string|ustring|") = 0 Then Return -1
        If Abs(Direction) = 1 AndAlso Fact.Primitive = "ustring" Then Return -1
    End If
    Dim As ULong Units()
    Dim As Integer UnitCount, Known
    If SemanticStringConstantUnits(Fact, WideBytes, Units(), UnitCount, Known, WorkLeft, FailureText) = 0 Then Return 0
    If Known = 0 Then Return -1
    For Slot As Integer = 0 To UnitCount - 1
        If SemanticValueSpendWork(WorkLeft, "ASCII comparison constant budget exceeded", FailureText) = 0 Then Return 0
        ' Do not reproduce the reference's arbitrary-literal shortcut:
        ' UCase(s, 1) = "lower" is NOT an ASCII-insensitive equality.
        ' Embedded NUL remains data in a length-delimited byte string.
        If Direction > 0 AndAlso Units(Slot) >= 97 AndAlso Units(Slot) <= 122 Then Return -1
        If Direction < 0 AndAlso Units(Slot) >= 65 AndAlso Units(Slot) <= 90 Then Return -1
    Next Slot
    Canonical = -1
    Return -1
End Function

' -------------------------------------------------------------------------
' Root-local provenance and atomic advisory publication
' -------------------------------------------------------------------------

Sub RunAsciiComparisonChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled("FBL-STR-024", "string") = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: ASCII comparison requires complete native ownership for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String Required(0 To 3) = {"parsed-expression-origins", "parsed-macro-expressions", _
            "selected-call-argument-inputs", "procedure-linkage"}
        For Slot As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Slot)) = 0 Then
                RecordAnalysisFailure "fb-linter: ASCII comparison requires " + Required(Slot) + " for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = ASCII_COMPARISON_WORK_LIMIT, ByteCount
    Dim As String FailureText
    Dim As SemanticCallIndex Calls
    If SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As Long CallSlots()
    ReDim CallSlots(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "ASCII comparison call index budget exceeded", FailureText) = 0 Then Exit Do
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt NodeRow = Schema27Find("N", Schema27Value(RowIndex, 2))
            Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 4))
            Dim As Integer SameType = (Schema27Value(NodeRow, 8) = Schema27Value(ExpressionRow, 12))
            If SameType = 0 AndAlso Schema27Number(ExpressionRow, 12) = 7 AndAlso Schema27Number(NodeRow, 8) = 39 Then
                Dim As String ProcedureText = Schema27Value(NodeRow, 9)
                Dim As LongInt TypeRow = Schema27Find("T", ProcedureText)
                Dim As String AliasText = Schema27Value(TypeRow, 15)
                ' A WString expression dereferences the runtime's wchar pointer
                ' result. The compiler's source-expression edge preserves that
                ' exact application, but E's value type is not N's C ABI type.
                ' Admit only this declared runtime bridge, not arbitrary casts.
                SameType = (Schema27Value(TypeRow, 18) = "runtime" AndAlso _
                    (AliasText = "fb_WstrUcase2" OrElse AliasText = "fb_WstrLcase2") AndAlso _
                    Schema27Number(Schema27Find("F", ProcedureText), 7) = 39)
            End If
            If Schema27Number(NodeRow, 4) = 9 AndAlso Schema27Number(ExpressionRow, 8) = 9 AndAlso _
               Schema27Value(NodeRow, 9) = Schema27Value(ExpressionRow, 13) AndAlso _
               SameType AndAlso CallSlots(ExpressionRow) = 0 Then
                CallSlots(ExpressionRow) = CLng(Calls.RowToNode(NodeRow))
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As String Bytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount, PendingCount
    Dim As OperatorSpacingFinding Pending()
    ReDim Pending(0 To 31)
    If Len(FailureText) = 0 AndAlso DeniedVerifySources(Bytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    RowIndex = Schema27First("EX")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        If SemanticValueSpendWork(WorkLeft, "ASCII comparison expression budget exceeded", FailureText) = 0 Then Exit Do
        Dim As String Code = Schema27Value(RowIndex, 3)
        If Schema27Value(RowIndex, 2) = "binary" AndAlso (Code = "equal" OrElse Code = "not-equal") Then
            Dim As SemanticExpressionFact Fact
            Dim As SemanticExpressionOperation Operation
            If SemanticExpressionRead(Schema27Number(RowIndex, 1), Fact) = 0 OrElse _
               SemanticExpressionGetOperation(Fact, Operation) = 0 Then
                FailureText = "ASCII comparison original operands are unavailable": Exit Do
            End If
            If Fact.ClassId = 3 AndAlso Schema27Value(Fact.RowIndex, 11) = "builtin" Then
                Dim As Integer LeftFold, RightFold, MatchValue
                If AsciiComparisonFold(Operation.OriginalLeft, Calls, CallSlots(), LeftFold, WorkLeft, FailureText) = 0 OrElse _
                   AsciiComparisonFold(Operation.OriginalRight, Calls, CallSlots(), RightFold, WorkLeft, FailureText) = 0 Then Exit Do
                If LeftFold <> 0 AndAlso RightFold = LeftFold Then
                    MatchValue = -1
                ElseIf LeftFold <> 0 AndAlso RightFold = 0 Then
                    If AsciiComparisonCanonical(Operation.OriginalRight, LeftFold, MatchValue, WorkLeft, FailureText) = 0 Then Exit Do
                ElseIf RightFold <> 0 AndAlso LeftFold = 0 Then
                    If AsciiComparisonCanonical(Operation.OriginalLeft, RightFold, MatchValue, WorkLeft, FailureText) = 0 Then Exit Do
                End If
                If MatchValue Then
                    Dim As SemanticExpressionOrigin Origin
                    If SemanticExpressionGetOrigin(Fact, Origin, WorkLeft, -1) = 0 Then
                        FailureText = "ASCII comparison operator origin is unavailable": Exit Do
                    End If
                    If Origin.Generated = 0 Then
                        Dim As String Expected = IIf(Code = "equal", "=", "<>")
                        If OperatorSpacingToken(Origin, Expected, Bytes(), Files(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                    Else
                        Dim As FormalSpanFinding Site
                        Dim As String AnchorText
                        If UnusedRoundingLocation(Origin.LocationRow, Site, AnchorText, Bytes(), Files(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                    End If
                    If OperatorSpacingStage(Origin, "FBL-STR-024", Pending(), PendingCount, FailureText) = 0 Then Exit Do
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String MessageText = "Manual ASCII case folding for equality can allocate temporary strings. Review an allocation-free ASCII comparison in the original String/WString/UString domain. For narrow String, string.bi's StrComp with fbTextCompare is an option where available. Preserve termination rules, operand snapshots, evaluation order and Err behavior; no automatic rewrite."
    BeginFindingPublicationPlan WorkLeft
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: ASCII comparison publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, MessageText, "string", SEVERITY_INFO
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_ascii_comparison.bi
