' Project: fb-linter case-folded SELECT policy
' File: fb_linter_case_fold_select.bi
' Purpose: Find equality CASE values excluded by a native case-folded selector.
' Responsibilities: Accepted SELECT inputs, resolved calls, string units and sites.
' This file intentionally does NOT parse expressions, guess locale or rewrite arms.
'
' SELECT evaluates the folding call once. Only a fold producing the complete
' selector establishes an output restriction; a call somewhere in a larger
' expression does not. Ranges and non-equality relations are different policies.
' All state is root-local and synchronous. Missing facts or an exhausted budget
' discard the staged findings before any diagnostic is published.
#Ifndef FB_LINTER_CASE_FOLD_SELECT_BI
#Define FB_LINTER_CASE_FOLD_SELECT_BI
#Include Once "fb_linter_case_fold_forbidden.bi"

Const CASE_FOLD_SELECT_WORK_LIMIT As LongInt = 32000000

' -------------------------------------------------------------------------
' Original selected runtime applications
' -------------------------------------------------------------------------

Private Function CaseFoldSelectCalls(ByRef Calls As SemanticCallIndex, Slots() As Long, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim Slots(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "case-fold SELECT call budget exceeded", FailureText) = 0 Then Return 0
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt NodeRow = Schema27Find("N", Schema27Value(RowIndex, 2))
            Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 4))
            Dim As Integer SameType = (Schema27Value(NodeRow, 8) = Schema27Value(ExpressionRow, 12))
            If SameType = 0 AndAlso Schema27Number(ExpressionRow, 12) = 7 AndAlso Schema27Number(NodeRow, 8) = 39 Then
                Dim As String ProcedureText = Schema27Value(NodeRow, 9)
                Dim As LongInt TypeRow = Schema27Find("T", ProcedureText)
                Dim As String AliasText = Schema27Value(TypeRow, 15)
                ' WString dereferences the actual runtime's wchar pointer result.
                SameType = (Schema27Value(TypeRow, 18) = "runtime" AndAlso _
                    (AliasText = "fb_WstrUcase2" OrElse AliasText = "fb_WstrLcase2") AndAlso _
                    Schema27Number(Schema27Find("F", ProcedureText), 7) = 39)
            End If
            If Schema27Number(NodeRow, 4) = 9 AndAlso Schema27Number(ExpressionRow, 8) = 9 AndAlso _
               Schema27Value(NodeRow, 9) = Schema27Value(ExpressionRow, 13) AndAlso SameType Then
                Dim As LongInt Slot = Calls.RowToNode(NodeRow)
                If Slots(ExpressionRow) <> 0 AndAlso Slots(ExpressionRow) <> Slot Then
                    FailureText = "case-fold SELECT original call is ambiguous": Return 0
                End If
                Slots(ExpressionRow) = CLng(Slot)
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Private Function CaseFoldSelectDirection(ByRef InputFact As SemanticExpressionFact, _
    ByRef Calls As SemanticCallIndex, Slots() As Long, ByRef Direction As Integer, _
    ByRef UnicodeMode As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    UnicodeMode = 0
    ' The existing reader proves the runtime declaration, ABI, actual argument
    ' and exact mode=1 value; spelling a function LCase is never enough.
    If AsciiComparisonFold(InputFact, Calls, Slots(), Direction, WorkLeft, FailureText) = 0 Then Return 0
    If Direction <> 0 Then Return -1
    Dim As SemanticExpressionFact Fact
    If SemanticExpressionUngroup(InputFact, Fact, WorkLeft) = 0 Then FailureText = "case-fold SELECT grouping is unavailable": Return 0
    If Fact.ClassId <> 9 OrElse Fact.Primitive <> "ustring" OrElse Fact.PointerDepth <> 0 OrElse _
       Fact.OperatorRow > 0 OrElse Fact.SymbolId < 1 Then Return -1
    Dim As String ProcedureText = LTrim(Str(Fact.SymbolId))
    Dim As LongInt TypeRow = Schema27Find("T", ProcedureText)
    If Schema27Value(TypeRow, 18) <> "runtime" Then Return -1
    Select Case Schema27Value(TypeRow, 15)
    Case "fb_UStrUcase": Direction = 3
    Case "fb_UStrLcase": Direction = -3
    Case Else: Return -1
    End Select
    Dim As LongInt Slot = Slots(Fact.RowIndex)
    If Slot = 0 Then Direction = 0: Return -1
    Dim As LongInt CallRow = Calls.Nodes(Slot).RowIndex
    If Schema27Property(Schema27Value(CallRow, 1), "call-kind") <> "runtime" OrElse _
       Schema27Number(CallRow, 9) <> Fact.SymbolId Then Direction = 0: Return -1
    If Calls.Nodes(Slot).SourceAmbiguous Then FailureText = "case-fold SELECT UString call origin is ambiguous": Return 0
    Dim As LongInt ProcedureRow = Schema27Find("F", ProcedureText)
    Dim As LongInt FormalRow = Schema27Find("G", ProcedureText, "0")
    Dim As LongInt FormalType = Schema27Find("NT", "symbol", Schema27Value(FormalRow, 2), "value")
    If Schema27Number(ProcedureRow, 4) <> 2 OrElse Schema27Number(ProcedureRow, 6) <> 0 OrElse _
       Schema27Value(FormalRow, 4) <> "byref" OrElse Schema27Value(FormalType, 4) <> "string" OrElse _
       Schema27Number(FormalType, 5) <> 0 OrElse Schema27Number(FormalType, 6) <> 0 OrElse _
       SemanticCallFormal(Fact.SymbolId, 1, "int") = 0 Then
        FailureText = "case-fold SELECT UString signature is inconsistent": Return 0
    End If
    Dim As LongInt ModeSlot
    If SemanticCallSelectedArgument(Calls, Slot, 1, ModeSlot, WorkLeft, FailureText) = 0 Then Return 0
    Dim As SemanticKnownBits Bits
    If SemanticNativeKnownBits(Calls, Calls.Nodes(ModeSlot).LeftSlot, Bits, WorkLeft, FailureText) = 0 Then Return 0
    ' Any mode other than 1 selects Unicode. Unknown UString modes still
    ' exclude opposite-case ASCII, common to both actual runtime branches.
    UnicodeMode = ((Bits.OneBits And (Not 1ull)) <> 0 OrElse (Bits.ZeroBits And 1ull) <> 0)
    Return -1
End Function

' -------------------------------------------------------------------------
' Runtime output exclusions, not a second case-conversion implementation
' -------------------------------------------------------------------------

Private Function CaseFoldSelectForbidden(ByVal Scalar As ULong, ByVal Direction As Integer, _
    ByVal UnicodeMode As Integer) As Integer
    If UnicodeMode = 0 Then
        If Direction < 0 Then Return (Scalar >= 65 AndAlso Scalar <= 90)
        Return (Scalar >= 97 AndAlso Scalar <= 122)
    End If
    Dim As Integer First = 0, Last, Middle
    If Direction < 0 Then
        Last = UBound(CaseFoldLowerForbidden, 1)
        Do While First <= Last
            Middle = First + (Last - First) \ 2
            If Scalar < CaseFoldLowerForbidden(Middle, 0) Then
                Last = Middle - 1
            ElseIf Scalar > CaseFoldLowerForbidden(Middle, 1) Then
                First = Middle + 1
            Else
                Return -1
            End If
        Loop
    Else
        Last = UBound(CaseFoldUpperForbidden, 1)
        Do While First <= Last
            Middle = First + (Last - First) \ 2
            If Scalar < CaseFoldUpperForbidden(Middle, 0) Then
                Last = Middle - 1
            ElseIf Scalar > CaseFoldUpperForbidden(Middle, 1) Then
                First = Middle + 1
            Else
                Return -1
            End If
        Loop
    End If
    Return 0
End Function

Private Function CaseFoldSelectMismatch(ByRef Fact As SemanticExpressionFact, ByVal Direction As Integer, _
    ByVal UnicodeMode As Integer, ByRef Mismatch As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Mismatch = 0
    Dim As Integer Family = Abs(Direction), WideBytes
    If Family = 2 Then
        WideBytes = CInt(Schema27Number(Schema27Find("Y", LTrim(Str(Fact.ModuleOrdinal)), "7"), 4))
    ElseIf Family = 3 AndAlso Fact.ValueKind = "wide-units" Then
        ' Unicode construction from a wide literal is zero terminated. Use
        ' scalar units, not the host linter's platform-dependent wchar width.
        WideBytes = 4
    End If
    Dim As ULong Units()
    Dim As Integer UnitCount, Known
    If SemanticStringConstantUnits(Fact, WideBytes, Units(), UnitCount, Known, WorkLeft, FailureText) = 0 Then Return 0
    If Known = 0 Then Return -1
    If Family = 3 AndAlso WideBytes = 0 Then
        Dim As String Utf8Text = Space(UnitCount)
        For Slot As Integer = 0 To UnitCount - 1
            Utf8Text[Slot] = CUByte(Units(Slot))
        Next Slot
        Dim As Integer Position = 1, ByteLength
        Dim As UInteger Scalar
        Do While Position <= Len(Utf8Text)
            If SemanticValueSpendWork(WorkLeft, "case-fold SELECT Unicode budget exceeded", FailureText) = 0 Then Return 0
            ' An invalid UTF-8 byte is runtime-replaced. Stay quiet rather than
            ' guessing that normalization, even if another unit looked wrong.
            If SourceLengthReadScalar(Utf8Text, Position, -1, Scalar, ByteLength) = 0 Then Mismatch = 0: Return -1
            If CaseFoldSelectForbidden(Scalar, Direction, UnicodeMode) Then Mismatch = -1
            Position += ByteLength
        Loop
    Else
        For Slot As Integer = 0 To UnitCount - 1
            If SemanticValueSpendWork(WorkLeft, "case-fold SELECT unit budget exceeded", FailureText) = 0 Then Return 0
            If CaseFoldSelectForbidden(Units(Slot), Direction, UnicodeMode) Then Mismatch = -1
        Next Slot
    End If
    Return -1
End Function

' -------------------------------------------------------------------------
' Complete root transaction and normal suppression-aware publication
' -------------------------------------------------------------------------

Sub RunCaseFoldSelectChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled("FBL-STR-026", "string") = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 Then RecordAnalysisFailure "fb-linter: case-fold SELECT ownership is unavailable for " + RootPath: Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String Required(0 To 5) = {"parsed-expression-origins", "parsed-macro-expressions", "selected-call-argument-inputs", _
            "procedure-linkage", "select-case-inputs", "select-case-lowering-inputs"}
        For Slot As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Slot)) = 0 Then
                RecordAnalysisFailure "fb-linter: case-fold SELECT requires " + Required(Slot) + " for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = CASE_FOLD_SELECT_WORK_LIMIT, GroupCount = 0, ClauseCount = 0, AlternativeCount = 0
    Dim As SelectInputGroup Groups()
    Dim As SelectInputClause Clauses()
    Dim As SelectInputAlternative Alternatives()
    If IndexSelectInputs(Groups(), GroupCount, Clauses(), ClauseCount, Alternatives(), AlternativeCount, WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: case-fold SELECT input index is unavailable for " + RootPath: Exit Sub
    End If
    Dim As String FailureText
    Dim As SemanticCallIndex Calls
    If SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As Long CallSlots()
    If CaseFoldSelectCalls(Calls, CallSlots(), WorkLeft, FailureText) = 0 Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As Integer Directions(), UnicodeModes()
    ReDim Directions(0 To GroupCount): ReDim UnicodeModes(0 To GroupCount)
    For Slot As LongInt = 1 To GroupCount
        If Groups(Slot).IsConstant Then Continue For
        Dim As SemanticExpressionFact Selector
        If SemanticExpressionRead(Schema27Number(Groups(Slot).SelectorRow, 1), Selector) = 0 Then FailureText = "case-fold SELECT selector is unavailable": Exit For
        If CaseFoldSelectDirection(Selector, Calls, CallSlots(), Directions(Slot), UnicodeModes(Slot), WorkLeft, FailureText) = 0 Then Exit For
    Next Slot
    Dim As String Bytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount, PendingCount
    Dim As OperatorSpacingFinding Pending()
    ReDim Pending(0 To 31)
    If Len(FailureText) = 0 AndAlso DeniedVerifySources(Bytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    For Slot As LongInt = 1 To AlternativeCount
        If Len(FailureText) > 0 Then Exit For
        If SemanticValueSpendWork(WorkLeft, "case-fold SELECT alternative budget exceeded", FailureText) = 0 Then Exit For
        With Alternatives(Slot)
            If .Kind = 1 OrElse .Operation <> 45 Then Continue For
            Dim As LongInt GroupSlot = Clauses(.ClauseSlot).GroupSlot
            Dim As Integer Direction = Directions(GroupSlot)
            If Direction = 0 Then Continue For
            Dim As String Fields(0 To 7)
            If SelectInputFields(.FirstComparisonRow, Fields(), 8) = 0 Then FailureText = "case-fold SELECT comparison is unavailable": Exit For
            ' Native byte/wide -> UString conversion only decodes units and
            ' replaces invalid sequences. It cannot invent an ASCII letter,
            ' so the proved mode=1 output restriction survives this route.
            ' Locale-based narrow/wide conversion does not get this exemption.
            If Abs(Direction) <> 3 AndAlso Fields(3) = "unicode" Then
                Direction = IIf(Direction < 0, -3, 3)
            End If
            If (Abs(Direction) = 1 AndAlso Fields(3) <> "narrow") OrElse _
               (Abs(Direction) = 2 AndAlso Fields(3) <> "wide") OrElse _
               (Abs(Direction) = 3 AndAlso Fields(3) <> "unicode") Then Continue For
            Dim As SemanticExpressionFact PatternFact
            If SemanticExpressionRead(Schema27Number(.FirstRow, 1), PatternFact) = 0 Then FailureText = "case-fold SELECT pattern is unavailable": Exit For
            Dim As Integer Mismatch
            If CaseFoldSelectMismatch(PatternFact, Direction, UnicodeModes(GroupSlot), Mismatch, WorkLeft, FailureText) = 0 Then Exit For
            If Mismatch = 0 Then Continue For
            Dim As SemanticExpressionOrigin Origin
            If SemanticExpressionGetOrigin(PatternFact, Origin, WorkLeft) = 0 Then FailureText = "case-fold SELECT pattern origin is unavailable": Exit For
            Dim As FormalSpanFinding Site
            Dim As String AnchorText
            If UnusedRoundingLocation(Origin.LocationRow, Site, AnchorText, Bytes(), Files(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
            If OperatorSpacingStage(Origin, "FBL-STR-026", Pending(), PendingCount, FailureText) = 0 Then Exit For
        End With
    Next Slot
    If Len(FailureText) > 0 Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String MessageText = "CASE equality contains a character the selected native LCase/UCase call cannot produce. Review this unreachable alternative and its intended case; no automatic rewrite."
    BeginFindingPublicationPlan WorkLeft
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: case-fold SELECT publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, MessageText, "string", SEVERITY_WARNING
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_case_fold_select.bi
