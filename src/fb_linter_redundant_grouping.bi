' Project: fb-linter original expression policies
' File: fb_linter_redundant_grouping.bi
' Purpose: Review redundant compiler-owned expression grouping.
' Responsibilities: Closed group inputs, native context and physical report sites.
' This file intentionally does NOT balance source punctuation or rewrite code.
#Ifndef FB_LINTER_REDUNDANT_GROUPING_BI
#Define FB_LINTER_REDUNDANT_GROUPING_BI

Const REDUNDANT_GROUPING_WORK_LIMIT As LongInt = 64000000
Const REDUNDANT_GROUPING_SITE_LIMIT As Integer = 250000

' -------------------------------------------------------------------------
' Original syntax and complete grouping inputs
' -------------------------------------------------------------------------

' Folding can leave the same CONST, VAR or CALL class as an atomic expression.
' Cross only transparent parser snapshots and stop at every original operation.
' Grouping remains a node here, so a nested pair cannot disappear in this walk.
Private Function RedundantGroupingOriginal(ByVal ExpressionRow As LongInt, _
    OriginHeads() As LongInt, NextOrigins() As LongInt, ByRef WorkLeft As LongInt) As LongInt
    Do While ExpressionRow > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String IdentityText = Schema27Value(ExpressionRow, 1)
        If Schema27Find("EX", IdentityText) OrElse _
           Schema27Find("K", "expression", IdentityText, "numeric-literal-kind") OrElse _
           Schema27Find("K", "expression", IdentityText, "constant-atom-kind") OrElse _
           Schema27Find("K", "expression", IdentityText, "original-iif-inputs") OrElse _
           Schema27Find("K", "expression", IdentityText, "size-query-kind") Then Return ExpressionRow
        Dim As LongInt Identity = Schema27Number(ExpressionRow, 1), PreviousId
        If Identity < 1 OrElse Identity > UBound(OriginHeads) Then WorkLeft = -1: Return 0
        Dim As LongInt OriginRow = OriginHeads(Identity)
        Do While OriginRow > 0
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            Dim As LongInt CandidateId = Schema27Number(OriginRow, 4)
            If CandidateId > PreviousId Then PreviousId = CandidateId
            OriginRow = NextOrigins(OriginRow)
        Loop
        If PreviousId = 0 Then Return ExpressionRow
        If PreviousId >= Identity Then WorkLeft = -1: Return 0
        Dim As LongInt PreviousRow = Schema27Find("E", LTrim(Str(PreviousId)))
        If PreviousRow = 0 Then WorkLeft = -1: Return 0
        ' A postfix call can retain its callee as a source contribution.
        ' That contribution is not a transparent snapshot of the call result.
        If Schema27Value(PreviousRow, 8) <> Schema27Value(ExpressionRow, 8) OrElse _
           Schema27Value(PreviousRow, 12) <> Schema27Value(ExpressionRow, 12) OrElse _
           Schema27Value(PreviousRow, 14) <> Schema27Value(ExpressionRow, 14) OrElse _
           Schema27Rows(PreviousRow).ModuleOrdinal <> Schema27Rows(ExpressionRow).ModuleOrdinal Then Return ExpressionRow
        ExpressionRow = PreviousRow
    Loop
    Return 0
End Function

Private Function RedundantGroupingInputs(Contexts() As LongInt, WholeValues() As UByte, _
    CallTargets() As UByte, ByRef UnknownTargets As Integer, OriginHeads() As LongInt, _
    NextOrigins() As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As LongInt ModuleCount = Schema27Count("M"), Closed(), Observed(), ArgumentClosed(), ArgumentsSeen()
    Dim As LongInt TargetClosed(), TargetsSeen()
    Dim As UByte Seen()
    ReDim Closed(0 To ModuleCount), Observed(0 To ModuleCount)
    ReDim ArgumentClosed(0 To ModuleCount), ArgumentsSeen(0 To ModuleCount)
    ReDim TargetClosed(0 To ModuleCount), TargetsSeen(0 To ModuleCount)
    ReDim Seen(0 To Schema27RowCount)
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        Closed(ModuleOrdinal) = -1: ArgumentClosed(ModuleOrdinal) = -1: TargetClosed(ModuleOrdinal) = -1
        If ExpressionReceiptCapability(ModuleOrdinal, "parsed-group-inputs") = 0 Then
            FailureText = "original grouping input closure is unavailable": Return 0
        End If
    Next ModuleOrdinal
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "grouping input closure budget exceeded": Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
        Dim As Integer IsGroupCount = (Left(KeyText, Len("parsed-group-count:")) = "parsed-group-count:")
        Dim As Integer IsArgumentCount = (Left(KeyText, Len("parsed-call-argument-count:")) = "parsed-call-argument-count:")
        Dim As Integer IsTargetCount = (Left(KeyText, Len("parsed-call-target-count:")) = "parsed-call-target-count:")
        If IsGroupCount OrElse IsArgumentCount OrElse IsTargetCount Then
            Dim As Integer PrefixLength = Len("parsed-call-target-count:")
            If IsGroupCount Then PrefixLength = Len("parsed-group-count:")
            If IsArgumentCount Then PrefixLength = Len("parsed-call-argument-count:")
            Dim As LongInt ModuleRow = Schema27Find("M", Mid(KeyText, PrefixLength + 1)), CountValue
            Dim As LongInt SymbolRow = Schema27Find("S", Schema27Value(RowIndex, 2))
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse Schema27Number(SymbolRow, 3) <> 8 OrElse _
               ModuleRow = 0 OrElse Schema27Rows(ModuleRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               FblintParseSemanticInteger(Schema27Value(RowIndex, 4), CountValue) = 0 Then
                FailureText = "grouping input count is invalid": Return 0
            End If
            If IsGroupCount Then
                If Closed(ModuleOrdinal) <> -1 Then FailureText = "grouping count is duplicated": Return 0
                Closed(ModuleOrdinal) = CountValue
            ElseIf IsArgumentCount Then
                If ArgumentClosed(ModuleOrdinal) <> -1 Then FailureText = "grouping argument count is duplicated": Return 0
                ArgumentClosed(ModuleOrdinal) = CountValue
            Else
                If TargetClosed(ModuleOrdinal) <> -1 Then FailureText = "grouping call target count is duplicated": Return 0
                TargetClosed(ModuleOrdinal) = CountValue
            End If
        ElseIf KeyText = "group-parse-context" Then
            Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 2)), ContextValue
            Dim As LongInt OperationRow = Schema27Find("EX", Schema27Value(RowIndex, 2))
            If Schema27Value(RowIndex, 1) <> "expression" OrElse ExpressionRow = 0 OrElse _
               Schema27Rows(ExpressionRow).ModuleOrdinal <> ModuleOrdinal OrElse Seen(ExpressionRow) OrElse _
               Schema27Value(OperationRow, 2) <> "group" OrElse _
               FblintParseSemanticInteger(Schema27Value(RowIndex, 4), ContextValue) = 0 OrElse ContextValue > 15 Then
                FailureText = "original grouping parser context is invalid": Return 0
            End If
            Seen(ExpressionRow) = 1: Contexts(ExpressionRow) = ContextValue
        ElseIf KeyText = "call-pointer-expression" Then
            Dim As LongInt NodeRow = Schema27Find("N", Schema27Value(RowIndex, 2)), InputId
            If Schema27Value(RowIndex, 1) <> "node" OrElse Schema27Number(NodeRow, 4) <> 9 OrElse _
               Schema27Rows(NodeRow).ModuleOrdinal <> ModuleOrdinal OrElse Seen(NodeRow) OrElse _
               Schema27Value(Schema27Find("K", "node", Schema27Value(RowIndex, 2), "call-kind"), 4) <> "indirect" OrElse _
               FblintParseSemanticInteger(Schema27Value(RowIndex, 4), InputId) = 0 Then
                FailureText = "grouping indirect call target is invalid": Return 0
            End If
            Seen(NodeRow) = 1: TargetsSeen(ModuleOrdinal) += 1
            If InputId = 0 Then
                UnknownTargets = -1
            Else
                Dim As LongInt InputRow = Schema27Find("E", LTrim(Str(InputId)))
                If InputRow = 0 OrElse Schema27Rows(InputRow).ModuleOrdinal <> ModuleOrdinal Then
                    FailureText = "grouping indirect call target has no expression": Return 0
                End If
                InputRow = RedundantGroupingOriginal(InputRow, OriginHeads(), NextOrigins(), WorkLeft)
                If InputRow = 0 Then FailureText = "grouping indirect call syntax is unavailable": Return 0
                CallTargets(InputRow) = 1
            End If
        ElseIf KeyText = "call-argument-expression" Then
            Dim As LongInt NodeRow = Schema27Find("N", Schema27Value(RowIndex, 2))
            Dim As LongInt InputRow = Schema27Find("E", Schema27Value(RowIndex, 4))
            If Schema27Value(RowIndex, 1) <> "node" OrElse Schema27Number(NodeRow, 4) <> 22 OrElse _
               InputRow = 0 OrElse Schema27Rows(InputRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Rows(NodeRow).ModuleOrdinal <> ModuleOrdinal Then
                FailureText = "grouping source argument has no typed owner": Return 0
            End If
            ArgumentsSeen(ModuleOrdinal) += 1
            InputRow = RedundantGroupingOriginal(InputRow, OriginHeads(), NextOrigins(), WorkLeft)
            If InputRow = 0 Then FailureText = "grouping argument syntax is unavailable": Return 0
            WholeValues(InputRow) = 1
        ElseIf KeyText = "source-assignment-kind" AndAlso Schema27Value(RowIndex, 1) = "expression" Then
            Dim As LongInt InputRow = RedundantGroupingOriginal(Schema27Find("E", Schema27Value(RowIndex, 2)), _
                OriginHeads(), NextOrigins(), WorkLeft)
            If InputRow = 0 Then FailureText = "grouping assignment syntax is unavailable": Return 0
            WholeValues(InputRow) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("EX")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "grouping operation closure budget exceeded": Return 0
        If Schema27Value(RowIndex, 2) = "group" Then
            Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 1))
            If ExpressionRow = 0 OrElse Seen(ExpressionRow) = 0 OrElse _
               Schema27Value(RowIndex, 3) <> "parentheses" OrElse Schema27Value(RowIndex, 5) <> "0" OrElse _
               Schema27Find("E", Schema27Value(RowIndex, 4)) = 0 Then
                FailureText = "original grouping receipt is incomplete": Return 0
            End If
            Observed(Schema27Rows(ExpressionRow).ModuleOrdinal) += 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        If Closed(ModuleOrdinal) <> Observed(ModuleOrdinal) OrElse _
           ArgumentClosed(ModuleOrdinal) <> ArgumentsSeen(ModuleOrdinal) OrElse _
           TargetClosed(ModuleOrdinal) <> TargetsSeen(ModuleOrdinal) Then
            FailureText = "original grouping, argument or call target input count disagrees": Return 0
        End If
    Next ModuleOrdinal
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "grouping condition ownership budget exceeded": Return 0
        Dim As String RoleText = Schema27Value(RowIndex, 5)
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Schema27Value(RowIndex, 3) = "expression" AndAlso _
           (RoleText = "if-condition" OrElse RoleText = "loop-condition") Then
            Dim As LongInt InputRow = RedundantGroupingOriginal(Schema27Find("E", Schema27Value(RowIndex, 4)), _
                OriginHeads(), NextOrigins(), WorkLeft)
            If InputRow = 0 Then FailureText = "grouping condition syntax is unavailable": Return 0
            WholeValues(InputRow) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

' -------------------------------------------------------------------------
' Safe grammar contexts and atomic operands
' -------------------------------------------------------------------------

Private Function RedundantGroupingAtomic(ByVal ExpressionRow As LongInt) As Integer
    Dim As String IdentityText = Schema27Value(ExpressionRow, 1)
    If Schema27Find("EX", IdentityText) OrElse Schema27Value(ExpressionRow, 11) = "overloaded" OrElse _
       Schema27Find("K", "expression", IdentityText, "original-iif-inputs") OrElse _
       Schema27Find("K", "expression", IdentityText, "size-query-kind") Then Return 0
    ' AST classes CONST, VAR, IDX, FIELD and CALL are atomic only after the
    ' original-operation walk. A dereference of a BYREF binding is also a
    ' source identifier; an unbound written *ptr does not get that exemption.
    Select Case Schema27Number(ExpressionRow, 8)
    Case 9, 16, 17, 18, 19: Return -1
    Case 20
        Return (Schema27Find("K", "expression", IdentityText, "bound-value-symbol") <> 0)
    End Select
    Return 0
End Function

Sub RunRedundantGroupingChecks(ByRef RootPath As String)
    If (Options.Profile <> "style" AndAlso SelectedRuleCount = 0) OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    If RuleIsEnabled("FBL-STYLE-001", "style") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: redundant grouping requires complete compiler ownership for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = REDUNDANT_GROUPING_WORK_LIMIT, MaxExpressionId
    Dim As LongInt OriginHeads(), NextOrigins(), Contexts(), GroupParents()
    Dim As UByte Unevaluated(), WholeValues(), CallTargets()
    Dim As Integer UnknownTargets
    Dim As String FailureText
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: grouping provenance budget exceeded for " + RootPath: Exit Sub
    ReDim Contexts(0 To Schema27RowCount), GroupParents(0 To Schema27RowCount), WholeValues(0 To Schema27RowCount)
    ReDim CallTargets(0 To Schema27RowCount)
    If RedundantGroupingInputs(Contexts(), WholeValues(), CallTargets(), UnknownTargets, _
        OriginHeads(), NextOrigins(), WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As LongInt RowIndex = Schema27First("EX")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "grouping parent index budget exceeded": Exit Do
        If Schema27Value(RowIndex, 2) = "group" Then
            Dim As LongInt InputRow = RedundantGroupingOriginal(Schema27Find("E", Schema27Value(RowIndex, 4)), _
                OriginHeads(), NextOrigins(), WorkLeft)
            If InputRow = 0 Then FailureText = "grouping original operand is unavailable": Exit Do
            GroupParents(InputRow) += 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If Len(FailureText) = 0 Then
        If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 AndAlso _
           Len(FailureText) = 0 Then FailureText = "grouping source revisions are unavailable"
    End If
    Dim As FormalSpanFinding Pending()
    Dim As Integer PendingCount
    ReDim Pending(0 To 31)
    RowIndex = Schema27First("EX")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "grouping review budget exceeded": Exit Do
        If Schema27Value(RowIndex, 2) = "group" Then
            Dim As String IdentityText = Schema27Value(RowIndex, 1)
            Dim As LongInt ExpressionRow = Schema27Find("E", IdentityText)
            Dim As LongInt InputRow = RedundantGroupingOriginal(Schema27Find("E", Schema27Value(RowIndex, 4)), _
                OriginHeads(), NextOrigins(), WorkLeft)
            If InputRow = 0 Then FailureText = "grouping original operand is unavailable": Exit Do
            Dim As LongInt InputOperation = Schema27Find("EX", Schema27Value(InputRow, 1))
            Dim As Integer NestedPair = (Schema27Value(InputOperation, 2) = "group"), Eligible
            ' A remaining inner pair retains grammar restrictions and protects
            ' callable names. For a single pair, respect all saved parser
            ' restrictions except optional SUB-call parentheses (bit 8).
            ' cParentExpression returns the operand itself, including BYREF
            ' storage identity. This is different from Visual Basic copying.
            If NestedPair Then
                Eligible = -1
            ElseIf (Contexts(ExpressionRow) And 7) = 0 Then
                ' A native callee identity protects required call binding.
                ' If an indirect target has no source identity, retain
                ' procedure-pointer pairs. The primitive table owns its type
                ' number, which differs between compiler revisions.
                Dim As String InputPrimitive = Schema27PrimitiveName(Schema27Number(InputRow, 12), Schema27Rows(InputRow).ModuleOrdinal)
                If CallTargets(ExpressionRow) = 0 AndAlso _
                   (UnknownTargets = 0 OrElse (Len(InputPrimitive) > 0 AndAlso InputPrimitive <> "function")) Then
                    Eligible = (WholeValues(ExpressionRow) OrElse RedundantGroupingAtomic(InputRow))
                End If
            End If
            If Eligible AndAlso GroupParents(ExpressionRow) = 0 AndAlso _
               Unevaluated(Schema27Number(ExpressionRow, 1)) = 0 AndAlso _
               Schema27Find("MR", "expression", IdentityText, "operator") = 0 Then
                If NumericSpellingAssembly(ExpressionRow, WorkLeft, FailureText) = 0 AndAlso Len(FailureText) = 0 Then
                    If PendingCount >= REDUNDANT_GROUPING_SITE_LIMIT Then FailureText = "grouping site limit exceeded": Exit Do
                    If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2)
                    Dim As String WrittenText
                    Dim As LongInt LocationRow = Schema27Find("LOC", "expression", IdentityText, "operator")
                    If UnusedRoundingLocation(LocationRow, Pending(PendingCount), WrittenText, SourceBytes(), _
                        VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                    If WrittenText <> "(" Then FailureText = "grouping operator disagrees with its physical token": Exit Do
                    PendingCount += 1
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount > 0 AndAlso PendingCount > WorkLeft \ (CLngInt(FindingCount) + PendingCount) Then
        RecordAnalysisFailure "fb-linter: grouping publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Slot As Integer = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            "FBL-STYLE-001", "Compiler-owned grouping is redundant around an atomic operand, nested pair or complete value. " + _
            "Review the extra parentheses; required call syntax and evaluation order must be preserved.", "style"
    Next Slot
End Sub

#EndIf
' end of fb_linter_redundant_grouping.bi
