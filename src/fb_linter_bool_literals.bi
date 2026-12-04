' Project: fb-linter Boolean literal policy
' File: fb_linter_bool_literals.bi
' Purpose: Review integer literals used in compiler-selected Boolean contexts.
' Responsibilities: Original operands, selected types, macro policy and atomic sites.
' This file intentionally does NOT infer types from text or rewrite expressions.
#Ifndef FB_LINTER_BOOL_LITERALS_BI
#Define FB_LINTER_BOOL_LITERALS_BI

Const BOOL_LITERAL_WORK_LIMIT As LongInt = 64000000
Const BOOL_LITERAL_SCRATCH_LIMIT As LongInt = 128 * 1024 * 1024

Function ConfigureBoolLiteralMacros(ByRef ValueText As String) As Integer
    Select Case LCase(Trim(ValueText))
    Case "true": Options.BoolLiteralsIgnoreMacros = -1: Return -1
    Case "false": Options.BoolLiteralsIgnoreMacros = 0: Return -1
    End Select
    Return 0
End Function

' CONST alone is insufficient: named constants and folded arithmetic also
' have that class. The lexer receipt identifies an actual integer token.
' Only parentheses and parser snapshots may be crossed. In particular, an
' explicit numeric cast or unary minus is not an integer literal in LLVM's
' matcher and must not become one merely because FBC folds its value.
Private Function BoolLiteralInput(ByVal ExpressionRow As LongInt, OriginHeads() As LongInt, _
    NextOrigins() As LongInt, ByRef WorkLeft As LongInt) As LongInt
    For Depth As Integer = 0 To 128
        WorkLeft -= 1: If WorkLeft < 0 OrElse ExpressionRow = 0 Then Return 0
        Dim As String IdentityText = Schema27Value(ExpressionRow, 1)
        If Schema27Find("K", "expression", IdentityText, "numeric-literal-kind") OrElse _
           Schema27Find("K", "expression", IdentityText, "original-iif-inputs") Then Return ExpressionRow
        Dim As LongInt OperandRow = Schema27Find("EX", IdentityText)
        If OperandRow > 0 Then
            If Schema27Value(OperandRow, 2) <> "group" Then Return ExpressionRow
            ExpressionRow = Schema27Find("E", Schema27Value(OperandRow, 4))
        Else
            Dim As LongInt Identity = Schema27Number(ExpressionRow, 1), PreviousId
            If Identity < 1 OrElse Identity > UBound(OriginHeads) Then WorkLeft = -1: Return 0
            Dim As LongInt OriginRow = OriginHeads(Identity)
            Do While OriginRow > 0
                WorkLeft -= 1: If WorkLeft < 0 Then Return 0
                If Schema27Number(OriginRow, 4) > PreviousId Then PreviousId = Schema27Number(OriginRow, 4)
                OriginRow = NextOrigins(OriginRow)
            Loop
            If PreviousId = 0 Then Return ExpressionRow
            ExpressionRow = Schema27Find("E", LTrim(Str(PreviousId)))
        End If
    Next Depth
    WorkLeft = -1: Return 0
End Function

Private Sub BoolLiteralMark(ByVal ExpressionRow As LongInt, ByVal ReportRow As LongInt, _
    Pending() As LongInt)
    Dim As String IdentityText = Schema27Value(ExpressionRow, 1)
    If Schema27Value(Schema27Find("K", "expression", IdentityText, "numeric-literal-kind"), 4) <> "integer" Then Exit Sub
    If ReportRow = 0 Then ReportRow = ExpressionRow
    Pending(Schema27Number(ReportRow, 1)) = ExpressionRow
End Sub

' Boolean assignments retain the original value before normalization. A
' selected Boolean formal supplies the same context for ByVal and ByRef
' temporary arguments. Conditional arms are independent matches, exactly
' as in the upstream check; the condition itself has its own truth context.
Private Sub BoolLiteralContext(ByVal ExpressionRow As LongInt, OriginHeads() As LongInt, _
    NextOrigins() As LongInt, Pending() As LongInt, ByRef WorkLeft As LongInt)
    ExpressionRow = BoolLiteralInput(ExpressionRow, OriginHeads(), NextOrigins(), WorkLeft)
    If ExpressionRow = 0 Then Exit Sub
    Dim As LongInt ReportRow
    Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
    If Schema27Value(OperandRow, 2) = "cast" AndAlso (Schema27Number(ExpressionRow, 12) And &H1FF) = 1 Then
        ReportRow = ExpressionRow
        ExpressionRow = BoolLiteralInput(Schema27Find("E", Schema27Value(OperandRow, 4)), OriginHeads(), NextOrigins(), WorkLeft)
        If ExpressionRow = 0 Then Exit Sub
    End If
    Dim As LongInt IifRow = Schema27Find("K", "expression", Schema27Value(ExpressionRow, 1), "original-iif-inputs")
    If IifRow > 0 Then
        Dim As String Payload = Schema27Value(IifRow, 4)
        For Arm As Integer = 1 To 2
            Dim As LongInt ArmRow = BoolLiteralInput(Schema27Find("E", FblintTsvField(Payload, Arm)), OriginHeads(), NextOrigins(), WorkLeft)
            BoolLiteralMark ArmRow, 0, Pending()
        Next Arm
    Else
        BoolLiteralMark ExpressionRow, ReportRow, Pending()
    End If
End Sub

Sub RunBoolLiteralChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-BOOL-041", FailureText
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled(RuleId, "type-safety") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse CompilerConstructMetricsAvailable() = 0 Then
        FailureText = "Boolean literals require complete compiler facts"
    End If
    Dim As String Capabilities(0 To 10) = {"typed-source-expressions", "parsed-expression-origins", _
        "parsed-numeric-literals", "numeric-assignment-targets", "selected-call-argument-inputs", _
        "explicit-cast-inputs", "original-iif-inputs", "if-condition-inputs", "loop-condition-inputs", _
        "macro-reference-origins", "constant-initializer-targets"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Slot As Integer = 0 To UBound(Capabilities)
            If ExpressionReceiptCapability(ModuleOrdinal, Capabilities(Slot)) = 0 Then _
                FailureText = "Boolean literal capability is unavailable: " + Capabilities(Slot)
        Next Slot
    Next ModuleOrdinal
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    ' Identity indexes are root-owned. Bound scratch before allocating arrays;
    ' published diagnostics remain buffered until all sources are verified.
    If (CLngInt(Schema27RowCount) + 1) * 64 > BOOL_LITERAL_SCRATCH_LIMIT Then
        RecordAnalysisFailure "fb-linter: Boolean literal scratch limit exceeded for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = BOOL_LITERAL_WORK_LIMIT, MaxExpressionId, OriginHeads(), NextOrigins(), Pending()
    Dim As UByte Unevaluated()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    If (MaxExpressionId + 1) * (SizeOf(FormalSpanFinding) + 32) + _
       (CLngInt(Schema27RowCount) + 1) * 64 > BOOL_LITERAL_SCRATCH_LIMIT Then
        RecordAnalysisFailure "fb-linter: Boolean literal identity scratch limit exceeded for " + RootPath: Exit Sub
    End If
    ReDim Pending(0 To MaxExpressionId)
    Dim As IfConditionInput Conditions()
    Dim As IifExpressionInput Iifs()
    Dim As LongInt ConditionCount, IifCount
    If IndexIfConditionInputs(Conditions(), ConditionCount) = 0 OrElse IndexIifExpressionInputs(Iifs(), IifCount) = 0 Then
        RecordAnalysisFailure "fb-linter: Boolean literal conditional inputs are incomplete for " + RootPath: Exit Sub
    End If
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "expression" AndAlso Schema27Value(RowIndex, 3) = "assignment-target-dtype" AndAlso _
           (Schema27Number(RowIndex, 4) And &H1FF) = 1 Then
            BoolLiteralContext Schema27Find("E", Schema27Value(RowIndex, 2)), OriginHeads(), NextOrigins(), Pending(), WorkLeft
        ElseIf Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(Schema27Value(RowIndex, 3), 26) = "loop-condition-expression:" AndAlso _
               Schema27Value(RowIndex, 4) <> "0" Then
            BoolLiteralContext Schema27Find("E", Schema27Value(RowIndex, 4)), OriginHeads(), NextOrigins(), Pending(), WorkLeft
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As LongInt = 1 To ConditionCount
        BoolLiteralContext Conditions(Slot).ExpressionRow, OriginHeads(), NextOrigins(), Pending(), WorkLeft
    Next Slot
    For Slot As LongInt = 1 To IifCount
        BoolLiteralContext Iifs(Slot).ConditionRow, OriginHeads(), NextOrigins(), Pending(), WorkLeft
    Next Slot
    RowIndex = Schema27First("EX")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 1))
        If Schema27Value(RowIndex, 2) = "cast" AndAlso (Schema27Number(ExpressionRow, 12) And &H1FF) = 1 Then _
            BoolLiteralContext ExpressionRow, OriginHeads(), NextOrigins(), Pending(), WorkLeft
        ' AndAlso/OrElse normalize the truth of each operand. Ordinary And/Or
        ' are bitwise numeric operations and do not supply this context.
        If Schema27Value(RowIndex, 2) = "binary" AndAlso _
           Schema20Choice(Schema27Value(RowIndex, 3), "|logical-and|logical-or|") Then
            For Side As Integer = 4 To 5
                BoolLiteralContext Schema27Find("E", Schema27Value(RowIndex, Side)), OriginHeads(), NextOrigins(), Pending(), WorkLeft
            Next Side
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("N")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Number(RowIndex, 4) = 22 Then
            Dim As LongInt FormalRow = Schema27Find("T", Schema27Value(RowIndex, 9))
            If Schema27Value(FormalRow, 3) = "parameter" AndAlso (Schema27Number(FormalRow, 6) And &H1FF) = 1 Then
                Dim As LongInt InputProperty = Schema27Find("K", "node", Schema27Value(RowIndex, 1), "call-argument-expression")
                ' Omitted default arguments have no written call-site input.
                If InputProperty > 0 Then BoolLiteralContext Schema27Find("E", Schema27Value(InputProperty, 4)), _
                    OriginHeads(), NextOrigins(), Pending(), WorkLeft
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' DeniedVerifySources fills caller-owned file slots; it does not resize them.
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT), MessageText = "Converting integer literal to Boolean; use a Boolean literal. " + _
        "Keep the selected Boolean context and overload. No automatic rewrite (FreeBASIC True is -1)."
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If WorkLeft < 0 Then FailureText = "Boolean literal provenance budget exceeded"
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    Dim As FormalSpanFinding Sites()
    ReDim Sites(0 To MaxExpressionId)
    For Identity As LongInt = 1 To MaxExpressionId
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "Boolean literal publication budget exceeded": Exit For
        If Len(FailureText) Then Exit For
        If Pending(Identity) = 0 Then Continue For
        Dim As String IdentityText = LTrim(Str(Identity)), SourceText, MacroName
        ' A written cast can contain a generated literal. Its operator origin
        ' is the cast's beginning; the completed E range may inherit the input's
        ' macro origin. LLVM's IgnoreMacros decision belongs to the chosen
        ' diagnostic expression, so consult the cast anchor in that case.
        Dim As Integer IsCast = (Schema27Value(Schema27Find("EX", IdentityText), 2) = "cast")
        Dim As String OriginRole = IIf(IsCast, "operator", "start"), LocationRole = IIf(IsCast, "operator", "range")
        Dim As LongInt ExpansionId = Schema27Number(Schema27Find("MR", "expression", IdentityText, OriginRole), 3)
        If ExpansionId > 0 AndAlso Options.BoolLiteralsIgnoreMacros Then Pending(Identity) = 0: Continue For
        Dim As LongInt LocationRow = Schema27Find("LOC", "expression", IdentityText, LocationRole)
        If ExpansionId > 0 Then
            If DeniedApiMacroSite(ExpansionId, LocationRow, MacroName, WorkLeft, FailureText) = 0 Then Exit For
        End If
        If UnusedRoundingLocation(LocationRow, Sites(Identity), SourceText, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
    Next Identity
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Identity As LongInt = 1 To MaxExpressionId
        If Pending(Identity) = 0 Then Continue For
        With Sites(Identity)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, MessageText) = 0 Then Exit For
        End With
    Next Identity
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: Boolean literal finding budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Identity As LongInt = 1 To MaxExpressionId
        If Pending(Identity) = 0 Then Continue For
        With Sites(Identity)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, MessageText, "type-safety"
        End With
    Next Identity
End Sub

#EndIf
' end of fb_linter_bool_literals.bi
