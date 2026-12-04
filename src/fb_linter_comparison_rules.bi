' Project: fb-linter comparison policies
' File: fb_linter_comparison_rules.bi
' Purpose: Apply independent conventions to compiler-owned comparison operands.
' Responsibilities: Boolean constants, constant placement and integer truth tests.
' This file intentionally does NOT parse source or perform automatic rewrites.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_COMPARISON_RULES_BI
#Define FB_LINTER_COMPARISON_RULES_BI
#Include Once "fb_linter_expression_provenance.bi"
Declare Function CollectCompilerDisabledAssertionComparisons(ByRef RootPath As String, _
    Findings() As CompilerBooleanFinding, ByRef FindingCount As LongInt, ByRef FailureText As String) As Integer

' EX preserves parser operand order even when the AST moves a constant right
' and reverses the operator. C and NT describe those original operand values.
' Testing names, source spellings or the final AST order would lose that fact.
' -------------------------------------------------------------------------
' Comparison evidence
' -------------------------------------------------------------------------

Function ComparisonExpressionIsInteger(ByVal RowIndex As LongInt) As Integer
    Dim As LongInt TypeRow = Schema27Find("NT", "expression", Schema27Value(RowIndex, 1), "value")
    If RowIndex = 0 OrElse TypeRow = 0 OrElse Schema27Number(TypeRow, 6) <> 0 Then Return 0
    Return Schema20Choice(Schema27Value(TypeRow, 4), _
        "|byte|ubyte|short|ushort|integer|uinteger|long|ulong|longint|ulongint|enum|")
End Function

Function ComparisonIntegerZero(ByVal RowIndex As LongInt) As Integer
    If ComparisonExpressionIsInteger(RowIndex) = 0 OrElse BooleanExpressionIsConstant(RowIndex) = 0 Then Return 0
    Dim As LongInt ValueRow = Schema27Find("C", "expression", Schema27Value(RowIndex, 1))
    Return (Schema20Choice(Schema27Value(ValueRow, 3), "|signed|unsigned|") <> 0 AndAlso _
        Schema27Value(ValueRow, 4) = "0")
End Function

Function ComparisonBooleanConstant(ByVal RowIndex As LongInt, ByRef TruthValue As Integer) As Integer
    Dim As LongInt TypeRow = Schema27Find("NT", "expression", Schema27Value(RowIndex, 1), "value")
    If RowIndex = 0 OrElse TypeRow = 0 OrElse Schema27Number(TypeRow, 6) <> 0 OrElse _
       Schema27Value(TypeRow, 4) <> "boolean" OrElse BooleanExpressionIsConstant(RowIndex) = 0 Then Return 0
    Dim As LongInt ValueRow = Schema27Find("C", "expression", Schema27Value(RowIndex, 1))
    If Schema27Value(ValueRow, 3) <> "signed" Then Return 0
    Select Case Schema27Value(ValueRow, 4)
    Case "0": TruthValue = 0
    Case "-1": TruthValue = -1
    Case Else: Return 0
    End Select
    Return -1
End Function

Function ComparisonConstantEvidenceComplete(ByVal RowIndex As LongInt) As Integer
    If Schema27Number(RowIndex, 8) <> FBLINT_SEMANTIC_NODE_CLASS_CONST Then Return -1
    Dim As LongInt TypeRow = Schema27Find("NT", "expression", Schema27Value(RowIndex, 1), "value")
    If ComparisonExpressionIsInteger(RowIndex) = 0 AndAlso Schema27Value(TypeRow, 4) <> "boolean" Then Return -1
    Return (Schema27Find("C", "expression", Schema27Value(RowIndex, 1)) > 0)
End Function

' -------------------------------------------------------------------------
' Comparison messages
' -------------------------------------------------------------------------

Function ComparisonIntegerTruthMessage(ByRef OperatorText As String) As String
    Dim As String OuterCast = "CInt("
    Dim As String TruthCast = "CBool"
    Dim As String NegationText
    ' A comparison returns Integer, not Boolean. Keeping only its -1/0 value
    ' can still select a different overload or reject arithmetic on Boolean.
    ' QB CInt returns Short, and its extended casts need the __ prefix. TYPEOF
    ' is unevaluated, so it can preserve the original comparison's exact type.
    If Schema27Value(Schema27First("Q"), 4) = "qb" Then
        OuterCast = "__Cast(__TypeOf(original comparison), "
        TruthCast = "__CBool"
    End If
    If OperatorText = "equal" Then NegationText = "Not "
    Return "integer comparison with zero; consider " + OuterCast + NegationText + TruthCast + _
        "(value)) to preserve the comparison's Integer type and -1/0 value."
End Function

Function ComparisonBooleanMessage(ByVal ExpressionRow As LongInt, ByVal ValueRow As LongInt, ByVal TruthValue As Integer, _
    ByRef OperatorText As String) As String
    Dim As String ValueText = "the normalized Boolean value"
    Dim As LongInt TypeRow = Schema27Find("NT", "expression", Schema27Value(ValueRow, 1), "value")
    Dim As LongInt ResultTypeRow = Schema27Find("NT", "expression", Schema27Value(ExpressionRow, 1), "value")
    ' Integral comparisons and short-circuit expressions can also be -1/0,
    ' but their Integer type is not interchangeable with Boolean in overloads.
    ' The complete comparison can retain Integer too, so consult its type.
    If Schema27Value(TypeRow, 4) <> Schema27Value(ResultTypeRow, 4) Then
        If Schema27Value(ResultTypeRow, 4) = "boolean" Then
            ValueText = "CBool(value)"
            If Schema27Value(Schema27First("Q"), 4) = "qb" Then ValueText = "__CBool(value)"
        Else
            ValueText = "CInt(value)"
            If Schema27Value(Schema27First("Q"), 4) = "qb" Then ValueText = "__Cast(__TypeOf(original comparison), value)"
        End If
    End If
    If (OperatorText = "equal" AndAlso TruthValue = 0) OrElse _
       (OperatorText = "not-equal" AndAlso TruthValue <> 0) Then ValueText = "Not " + ValueText
    Return "comparison with a compiler Boolean constant is redundant; use " + ValueText + " to retain the comparison result type."
End Function

' Folding must retain both the parser comparison and its exact result. A
' normalized Integer operand is also allowed, but ordinary numeric constants
' are not evidence of a Boolean domain. Check the result receipt before advice
' so damaged C records cannot manufacture a different constant replacement.
Function ComparisonFoldedBooleanMessage(ByVal ExpressionRow As LongInt, ByVal ValueRow As LongInt, _
    ByVal TruthValue As Integer, ByRef OperatorText As String, ByRef MessageText As String, _
    ByRef FailureText As String) As Integer
    Dim As LongInt ValueConstant = Schema27Find("C", "expression", Schema27Value(ValueRow, 1))
    Dim As LongInt ResultConstant = Schema27Find("C", "expression", Schema27Value(ExpressionRow, 1))
    If Schema27Value(ValueConstant, 3) <> "signed" OrElse _
       Schema20Choice(Schema27Value(ValueConstant, 4), "|0|-1|") = 0 Then
        FailureText = "folded Boolean operand value is incomplete": Return 0
    End If
    Dim As Integer ResultTruth = (Schema27Value(ValueConstant, 4) = "-1")
    If (OperatorText = "equal" AndAlso TruthValue = 0) OrElse _
       (OperatorText = "not-equal" AndAlso TruthValue <> 0) Then ResultTruth = Not ResultTruth
    Dim As String ExpectedValue = "0"
    Dim As String ReplacementText = "False"
    If ResultTruth Then ExpectedValue = "-1": ReplacementText = "True"
    If Schema27Value(ResultConstant, 3) <> "signed" OrElse _
       Schema27Value(ResultConstant, 4) <> ExpectedValue Then
        FailureText = "folded Boolean comparison result disagrees with its inputs": Return 0
    End If
    Dim As LongInt TypeRow = Schema27Find("NT", "expression", Schema27Value(ExpressionRow, 1), "value")
    Dim As Integer IsQB = (Schema27Value(Schema27First("Q"), 4) = "qb")
    If IsQB Then ReplacementText = "__" + ReplacementText
    If Schema27Value(TypeRow, 4) <> "boolean" Then
        If IsQB Then
            ReplacementText = "__Cast(__TypeOf(original comparison), " + ReplacementText + ")"
        Else
            ReplacementText = "CInt(" + ReplacementText + ")"
        End If
    End If
    MessageText = "comparison of compiler Boolean constants is redundant; use " + ReplacementText + _
        " to retain the comparison result type and value."
    Return -1
End Function

' Original parser inputs suffice when every native relation in a macro
' statement has an owned source-expression link to a complete EX.
' Comparison-free assertion diagnostic calls share their covered condition's
' macro identity. Their native tree must contain only the runtime call, four
' parameters, three compiler string literals and the constant line number.
' Fully folded relations keep their original comparison-storage receipts.
' Other statements without native relations or coverage keep replay.
' This is a bounded, synchronous query over the accepted model. It neither
' infers a missing operator from macro text nor relaxes AST replay equality.
' -------------------------------------------------------------------------
' Original operand order and replay
' -------------------------------------------------------------------------

Function ComparisonOriginalReplaySlots(Statements() As BooleanReplayStatement, _
    ByVal StatementCount As LongInt, ByRef FailureText As String) As Integer
    If Schema27CurrentProducerAvailable() = 0 Then Return -1
    Dim Covered() As UByte, BranchTargets() As UByte, TruthOwners() As UByte, RightNodes() As LongInt
    Dim NativeCount() As LongInt, FoldedCount() As LongInt, Missing() As UByte
    ReDim Covered(0 To Schema27RowCount)
    ReDim BranchTargets(0 To Schema27RowCount)
    ReDim TruthOwners(0 To Schema27RowCount)
    ReDim RightNodes(0 To Schema27RowCount)
    ReDim NativeCount(0 To StatementCount)
    ReDim FoldedCount(0 To StatementCount)
    ReDim Missing(0 To StatementCount)
    Dim DiagnosticCounts() As LongInt, DiagnosticBad() As UByte, AssertionIds() As String
    ReDim DiagnosticCounts(0 To StatementCount, 0 To 4)
    ReDim DiagnosticBad(0 To StatementCount)
    ReDim AssertionIds(0 To StatementCount)
    Dim As LongInt MaxExpressionId, WorkLeft = CLngInt(Schema27RowCount) * 128 + 1
    Dim Unevaluated() As UByte, OriginHeads() As LongInt, NextOrigins() As LongInt
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    Dim As LongInt RowIndex = Schema27First("H")
    Dim As LongInt NodeRow, ExpressionRow, OperandRow, OwnerRow, StatementRow, Slot, NodeOwner
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "symbol" AndAlso _
           Schema27Value(RowIndex, 5) = "branch-target" Then
            NodeRow = Schema27Find("N", Schema27Value(RowIndex, 2))
            Dim As LongInt TargetRow = Schema27Find("T", Schema27Value(RowIndex, 4))
            If NodeRow > 0 AndAlso Schema27Value(TargetRow, 3) = "label" Then BranchTargets(NodeRow) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            NodeRow = Schema27Find("N", Schema27Value(RowIndex, 2))
            ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 4))
            OwnerRow = Schema27Find("OWN", "expression", Schema27Value(ExpressionRow, 1))
            NodeOwner = Schema27Find("OWN", "node", Schema27Value(NodeRow, 1))
            If NodeRow > 0 AndAlso ExpressionRow > 0 AndAlso OwnerRow > 0 AndAlso NodeOwner > 0 AndAlso _
               Schema27Value(OwnerRow, 3) = Schema27Value(NodeOwner, 3) Then
                ExpressionRow = ExpressionParsedResult(ExpressionRow, OriginHeads(), NextOrigins(), WorkLeft)
                OperandRow = 0
                For Depth As Integer = 0 To 128
                    WorkLeft -= 1
                    If WorkLeft < 0 OrElse ExpressionRow = 0 Then Exit For
                    OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
                    If Schema27Value(OperandRow, 2) <> "group" Then Exit For
                    ExpressionRow = Schema27Find("E", Schema27Value(OperandRow, 4))
                Next Depth
                OwnerRow = Schema27Find("OWN", "expression", Schema27Value(ExpressionRow, 1))
                Dim As String ParsedOperator = Schema27Value(OperandRow, 3)
                Dim As String NativeOperator = Schema27Value(NodeRow, 6)
                ' Short-circuit values lower to an IIF with internal truth
                ' tests, not extra source comparisons. Its original logical
                ' storage or original IIF inputs identify that materializer.
                If Schema27Number(NodeRow, 4) = 26 AndAlso OwnerRow > 0 AndAlso _
                   Schema27Value(OwnerRow, 3) = Schema27Value(NodeOwner, 3) Then
                    If Schema27Value(OperandRow, 2) = "binary" AndAlso _
                       Schema20Choice(ParsedOperator, "|logical-and|logical-or|") AndAlso _
                       Schema27Find("K", "expression", Schema27Value(ExpressionRow, 1), "logical-storage") > 0 AndAlso _
                       Schema27Find("E", Schema27Value(OperandRow, 4)) > 0 AndAlso _
                       Schema27Find("E", Schema27Value(OperandRow, 5)) > 0 Then TruthOwners(NodeRow) = 1
                    Dim As LongInt IifRow = Schema27Find("K", "expression", Schema27Value(ExpressionRow, 1), "original-iif-inputs")
                    If IifRow > 0 Then
                        Dim As String InputsText = Schema27Value(IifRow, 4)
                        Dim As Integer CompleteInputs = (FblintTsvFieldCount(InputsText) = 3)
                        For InputIndex As Integer = 0 To 2
                            If Schema27Find("E", FblintTsvField(InputsText, InputIndex)) = 0 Then CompleteInputs = 0
                        Next InputIndex
                        If CompleteInputs Then TruthOwners(NodeRow) = 1
                    End If
                End If
                Dim As Integer MatchingOperator = (ParsedOperator = NativeOperator)
                If (ParsedOperator = "less-than" AndAlso NativeOperator = "greater-than") OrElse _
                   (ParsedOperator = "greater-than" AndAlso NativeOperator = "less-than") OrElse _
                   (ParsedOperator = "less-or-equal" AndAlso NativeOperator = "greater-or-equal") OrElse _
                   (ParsedOperator = "greater-or-equal" AndAlso NativeOperator = "less-or-equal") Then MatchingOperator = -1
                ' Conditional lowering can negate the relation to branch to
                ' the false arm. A compiler-owned label edge distinguishes
                ' that branch test from a comparison producing another value.
                If BranchTargets(NodeRow) Then
                    If (ParsedOperator = "equal" AndAlso NativeOperator = "not-equal") OrElse _
                       (ParsedOperator = "not-equal" AndAlso NativeOperator = "equal") Then MatchingOperator = -1
                    If Schema20Choice(ParsedOperator, "|less-than|greater-than|less-or-equal|greater-or-equal|") AndAlso _
                       Schema20Choice(NativeOperator, "|less-than|greater-than|less-or-equal|greater-or-equal|") Then _
                        MatchingOperator = -1
                End If
                If Schema27Value(OperandRow, 2) = "binary" AndAlso MatchingOperator <> 0 AndAlso _
                   OwnerRow > 0 AndAlso Schema27Value(OwnerRow, 3) = Schema27Value(NodeOwner, 3) AndAlso _
                   Schema20Choice(Schema27Value(OperandRow, 3), _
                       "|equal|not-equal|less-than|greater-than|less-or-equal|greater-or-equal|") <> 0 AndAlso _
                   Schema27Find("E", Schema27Value(OperandRow, 4)) > 0 AndAlso _
                   Schema27Find("E", Schema27Value(OperandRow, 5)) > 0 Then Covered(NodeRow) = 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("N")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 3) = "right" Then
            Dim As LongInt ParentRow = Schema27Find("N", Schema27Value(RowIndex, 2))
            If ParentRow > 0 Then RightNodes(ParentRow) = RowIndex
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("N")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As LongInt PhaseRow = Schema27Find("PH", Schema27Value(Schema27Find("NP", _
            Schema27Value(RowIndex, 1)), 2))
        If Schema27Value(PhaseRow, 3) = "pre-load" Then
            OwnerRow = Schema27Find("OWN", "node", Schema27Value(RowIndex, 1))
            StatementRow = Schema27Find("ST", Schema27Value(OwnerRow, 3))
            Slot = 0
            If StatementRow > 0 Then Slot = Schema27Rows(StatementRow).WorkOrdinal
            If Slot > 0 AndAlso Slot <= StatementCount Then
                If Schema27Value(RowIndex, 7) = "builtin" AndAlso _
                   Schema20Choice(Schema27Value(RowIndex, 6), _
                       "|equal|not-equal|less-than|greater-than|less-or-equal|greater-or-equal|") <> 0 Then
                    NativeCount(Slot) += 1
                    If Covered(RowIndex) = 0 AndAlso Schema27Number(RowIndex, 8) = 1 AndAlso _
                       Schema20Choice(Schema27Value(RowIndex, 6), "|equal|not-equal|") Then
                        Dim As LongInt RightRow = RightNodes(RowIndex)
                        Dim As LongInt ValueRow = Schema27Find("C", "node", Schema27Value(RightRow, 1))
                        If Schema27Number(RightRow, 4) = FBLINT_SEMANTIC_NODE_CLASS_CONST AndAlso _
                           Schema27Value(ValueRow, 3) = "signed" AndAlso Schema27Value(ValueRow, 4) = "0" Then
                            Dim As LongInt ParentRow = RowIndex
                            For Depth As Integer = 0 To 128
                                WorkLeft -= 1
                                If WorkLeft < 0 OrElse Schema27Value(ParentRow, 3) = "root" Then Exit For
                                ParentRow = Schema27Find("N", Schema27Value(ParentRow, 2))
                                If ParentRow = 0 Then Exit For
                                If Schema27Number(ParentRow, 4) = 26 Then
                                    ' Stop at the nearest IIF. An unrelated
                                    ' outer short-circuit must not hide an
                                    ' unaccounted comparison in a user arm.
                                    If TruthOwners(ParentRow) Then Covered(RowIndex) = 1
                                    Exit For
                                End If
                            Next Depth
                        End If
                    End If
                    If Covered(RowIndex) = 0 Then Missing(Slot) = 1
                End If
                Dim As LongInt TypeRow = Schema27Find("T", Schema27Value(RowIndex, 9))
                Select Case Schema27Number(RowIndex, 4)
                Case 9
                    DiagnosticCounts(Slot, 0) += 1
                    If Schema27Value(RowIndex, 3) <> "root" OrElse Schema27Value(TypeRow, 18) <> "runtime" OrElse _
                       Schema20Choice(Schema27Value(TypeRow, 15), _
                           "|fb_Assert|fb_AssertW|fb_AssertWarn|fb_AssertWarnW|") = 0 Then DiagnosticBad(Slot) = 1
                Case 22
                    DiagnosticCounts(Slot, 1) += 1
                    If Schema27Value(TypeRow, 3) <> "parameter" OrElse Schema27Value(TypeRow, 18) <> "compiler" Then _
                        DiagnosticBad(Slot) = 1
                Case 16
                    DiagnosticCounts(Slot, 2) += 1
                    If Schema27Find("C", "node", Schema27Value(RowIndex, 1)) = 0 Then DiagnosticBad(Slot) = 1
                Case 17, 23
                    Dim As Integer LiteralSlot = IIf(Schema27Number(RowIndex, 4) = 17, 3, 4)
                    DiagnosticCounts(Slot, LiteralSlot) += 1
                    ' Native symb.bi marks literal storage with &H400. A
                    ' compiler temporary alone does not prove string data.
                    If Schema27Value(TypeRow, 3) <> "variable" OrElse Schema27Value(TypeRow, 18) <> "compiler" OrElse _
                       (Schema27Number(TypeRow, 10) And &H400) = 0 Then DiagnosticBad(Slot) = 1
                Case Else
                    DiagnosticBad(Slot) = 1
                End Select
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' MR associates both generated statements with the actual assertion
    ' invocation. Reusing builtin identity avoids recognizing spelling or
    ' treating an unrelated user call named fb_Assert as compiler plumbing.
    RowIndex = Schema27First("MR")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "statement" Then
            StatementRow = Schema27Find("ST", Schema27Value(RowIndex, 2))
            Slot = 0
            If StatementRow > 0 Then Slot = Schema27Rows(StatementRow).WorkOrdinal
            Dim As String AssertionId = AssertionAncestor(Schema27Value(RowIndex, 3), WorkLeft)
            If Slot > 0 AndAlso Slot <= StatementCount AndAlso Len(AssertionId) > 0 Then
                If Len(AssertionIds(Slot)) > 0 AndAlso AssertionIds(Slot) <> AssertionId Then DiagnosticBad(Slot) = 1
                AssertionIds(Slot) = AssertionId
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("EX")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 2) = "binary" AndAlso Schema20Choice(Schema27Value(RowIndex, 3), _
            "|equal|not-equal|less-than|greater-than|less-or-equal|greater-or-equal|") Then
            OwnerRow = Schema27Find("OWN", "expression", Schema27Value(RowIndex, 1))
            StatementRow = Schema27Find("ST", Schema27Value(OwnerRow, 3))
            Slot = 0
            If StatementRow > 0 Then Slot = Schema27Rows(StatementRow).WorkOrdinal
            If Slot > 0 AndAlso Slot <= StatementCount Then
                DiagnosticBad(Slot) = 1
                ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 1))
                Dim As LongInt ExpressionId = Schema27Number(ExpressionRow, 1)
                If ExpressionId < 1 OrElse ExpressionId > MaxExpressionId Then
                    FailureText = "original folded comparison identity exceeds provenance index": Return 0
                End If
                If NativeCount(Slot) = 0 AndAlso Unevaluated(ExpressionId) = 0 Then
                    Dim As LongInt ConstantRow = Schema27Find("C", "expression", Schema27Value(RowIndex, 1))
                    If Schema27Number(ExpressionRow, 8) = FBLINT_SEMANTIC_NODE_CLASS_CONST AndAlso _
                       Schema27Value(ConstantRow, 3) = "signed" AndAlso _
                       (Schema27Value(ConstantRow, 4) = "0" OrElse Schema27Value(ConstantRow, 4) = "-1") AndAlso _
                       Schema27Find("E", Schema27Value(RowIndex, 4)) > 0 AndAlso _
                       Schema27Find("E", Schema27Value(RowIndex, 5)) > 0 AndAlso _
                       Schema27Find("K", "expression", Schema27Value(RowIndex, 1), "comparison-storage") > 0 Then
                        FoldedCount(Slot) += 1
                    Else
                        Missing(Slot) = 1
                    End If
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' A folded final E may no longer carry an AST opcode. Its independent
    ' original storage ticket still identifies a parser comparison, so losing
    ' EX must not silently turn the statement into a comparison-free one.
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "expression" AndAlso Schema27Value(RowIndex, 3) = "comparison-storage" Then
            OperandRow = Schema27Find("EX", Schema27Value(RowIndex, 2))
            If Schema27Value(OperandRow, 2) <> "binary" OrElse Schema20Choice(Schema27Value(OperandRow, 3), _
                "|equal|not-equal|less-than|greater-than|less-or-equal|greater-or-equal|") = 0 Then
                FailureText = "original comparison storage has no parser operand receipt": Return 0
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot = 1 To StatementCount
        If (NativeCount(Slot) > 0 OrElse FoldedCount(Slot) > 0) AndAlso Missing(Slot) = 0 Then
            Statements(Slot).NeedsEager = 0
            Statements(Slot).OriginalReplaySites = 0
        End If
        If NativeCount(Slot) = 0 AndAlso DiagnosticBad(Slot) = 0 AndAlso Len(AssertionIds(Slot)) > 0 AndAlso _
           DiagnosticCounts(Slot, 0) = 1 AndAlso DiagnosticCounts(Slot, 1) = 4 AndAlso _
           DiagnosticCounts(Slot, 2) = 1 AndAlso DiagnosticCounts(Slot, 3) = 3 AndAlso DiagnosticCounts(Slot, 4) = 3 Then
            StatementRow = Schema27Find("ST", Schema27Value(Statements(Slot).RowIndex, 2))
            Dim As LongInt ParentSlot
            ParentSlot = 0
            If StatementRow > 0 Then ParentSlot = Schema27Rows(StatementRow).WorkOrdinal
            If ParentSlot > 0 AndAlso ParentSlot <= StatementCount Then
                If (NativeCount(ParentSlot) > 0 OrElse FoldedCount(ParentSlot) > 0) AndAlso Missing(ParentSlot) = 0 AndAlso _
                   AssertionIds(Slot) = AssertionIds(ParentSlot) Then
                    Statements(Slot).NeedsEager = 0
                    Statements(Slot).OriginalReplaySites = 0
                End If
            End If
        End If
    Next Slot
    If WorkLeft < 0 Then
        FailureText = "original comparison coverage exceeds work budget": Return 0
    End If
    Return -1
End Function

' The caller stages this family's findings with the other Boolean checks.
' Expanded observations are used only after the compiler replay frame matches;
' their reporting site is the original statement, never a temporary filename.
' -------------------------------------------------------------------------
' Comparison finding collection
' -------------------------------------------------------------------------

Function CollectCompilerComparisonPolicies(ByRef RootPath As String, Statements() As BooleanReplayStatement, _
    ByVal StatementCount As LongInt, Findings() As CompilerBooleanFinding, ByRef FindingCount As LongInt, _
    ByVal IsReplay As Integer, ByRef FailureText As String) As Integer
    Dim As Integer CheckPlacement = (SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-BOOL-028", "bool"))
    Dim As Integer CheckZero = (SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-BOOL-029", "bool"))
    Dim As Integer CheckLiteral = RuleIsEnabled("FBL-BOOL-014", "bool")
    Dim As LongInt RowIndex = Schema27First("EX")
    Dim As LongInt ExpressionRow, LeftRow, RightRow, OwnerRow, StatementRow, Slot, ValueRow
    Dim As Integer LeftConstant, RightConstant, TruthValue, SiteLine, SiteColumn
    Dim As String OperatorText, RuleId, MessageText, SitePath
    Dim As String CategoryText = "bool"
    Dim As LongInt MaxExpressionId, WorkLeft = CLngInt(Schema27RowCount) * 128 + 1
    Dim Unevaluated() As UByte, OriginHeads() As LongInt, NextOrigins() As LongInt
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    If WorkLeft < 0 Then
        FailureText = "compiler comparison provenance exceeds work budget": Return 0
    End If
    ' The old physical constant pass can be disabled by rule selection, so its
    ' cached dialect is not this query's evidence. Read the accepted model.
    If Schema27Count("Q") <> 1 OrElse _
       Schema20Choice(Schema27Value(Schema27First("Q"), 4), "|fb|deprecated|fblite|qb|") = 0 Then
        FailureText = "compiler comparison dialect receipt is incomplete"
        Return 0
    End If
    Do While RowIndex > 0
        OperatorText = Schema27Value(RowIndex, 3)
        If Schema27Value(RowIndex, 2) <> "binary" OrElse _
           Schema20Choice(OperatorText, "|equal|not-equal|less-than|greater-than|less-or-equal|greater-or-equal|") = 0 Then
            RowIndex = Schema27Rows(RowIndex).NextTag
            Continue Do
        End If
        ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 1))
        LeftRow = Schema27Find("E", Schema27Value(RowIndex, 4))
        RightRow = Schema27Find("E", Schema27Value(RowIndex, 5))
        OwnerRow = Schema27Find("OWN", "expression", Schema27Value(ExpressionRow, 1))
        StatementRow = Schema27Find("ST", Schema27Value(OwnerRow, 3))
        Slot = 0
        If StatementRow > 0 Then Slot = Schema27Rows(StatementRow).WorkOrdinal
        Dim As LongInt ExpressionId = Schema27Number(ExpressionRow, 1)
        If ExpressionId < 1 OrElse ExpressionId > MaxExpressionId Then
            FailureText = "compiler comparison identity exceeds provenance index": Return 0
        End If
        If Unevaluated(ExpressionId) Then
            RowIndex = Schema27Rows(RowIndex).NextTag
            Continue Do
        End If
        Dim As Integer IsBuiltin = (Schema27Value(ExpressionRow, 11) = "builtin" OrElse _
            (Schema27Value(ExpressionRow, 11) = "none" AndAlso _
             Schema27Number(ExpressionRow, 8) = FBLINT_SEMANTIC_NODE_CLASS_CONST))
        If ExpressionRow > 0 AndAlso Slot > 0 AndAlso Slot <= StatementCount AndAlso _
           ((Statements(Slot).NeedsEager <> 0) = (IsReplay <> 0)) AndAlso _
           IsBuiltin <> 0 Then
            If LeftRow = 0 OrElse RightRow = 0 Then
                FailureText = "compiler comparison policy operands are incomplete"
                Return 0
            End If
            If (CheckZero <> 0 OrElse CheckLiteral <> 0) AndAlso _
               (ComparisonConstantEvidenceComplete(LeftRow) = 0 OrElse ComparisonConstantEvidenceComplete(RightRow) = 0) Then
                FailureText = "compiler comparison constant value receipt is missing"
                Return 0
            End If
            LeftConstant = BooleanExpressionIsConstant(LeftRow)
            RightConstant = BooleanExpressionIsConstant(RightRow)
            If IsReplay <> 0 OrElse Statements(Slot).OriginalReplaySites <> 0 Then
                With Statements(Slot)
                    SitePath = .SitePath: SiteLine = .SiteLine: SiteColumn = .SiteColumn
                End With
            Else
                BooleanExpressionSite RootPath, ExpressionRow, -1, SitePath, SiteLine, SiteColumn
            End If
            If CheckPlacement <> 0 AndAlso LeftConstant <> 0 AndAlso RightConstant = 0 Then
                RuleId = "FBL-BOOL-028"
                MessageText = "constant-left built-in comparison; prefer the runtime value first, reversing an ordered comparison when necessary."
                If AppendCompilerBooleanFinding(Findings(), FindingCount, RuleId, CategoryText, _
                    SitePath, SiteLine, SiteColumn, MessageText, FailureText) = 0 Then Return 0
            End If
            If OperatorText = "equal" OrElse OperatorText = "not-equal" Then
                ' Calls and compound values are evaluated once by these
                ' expressions and once by the suggested form. Folded Boolean
                ' comparisons need their original inputs, not final AST shape.
                ValueRow = 0
                If LeftConstant <> 0 AndAlso RightConstant = 0 Then ValueRow = RightRow
                If RightConstant <> 0 AndAlso LeftConstant = 0 Then ValueRow = LeftRow
                If CheckLiteral <> 0 AndAlso LeftConstant <> 0 AndAlso RightConstant <> 0 Then
                    If ComparisonBooleanConstant(LeftRow, TruthValue) <> 0 AndAlso _
                       Schema27Rows(RightRow).WorkValue <> 0 Then
                        ValueRow = RightRow
                    ElseIf ComparisonBooleanConstant(RightRow, TruthValue) <> 0 AndAlso _
                           Schema27Rows(LeftRow).WorkValue <> 0 Then
                        ValueRow = LeftRow
                    End If
                End If
                If ValueRow > 0 Then
                    Dim As LongInt ConstantRow = LeftRow
                    If ValueRow = LeftRow Then ConstantRow = RightRow
                    If CheckLiteral <> 0 AndAlso Schema27Rows(ValueRow).WorkValue <> 0 AndAlso _
                       ComparisonBooleanConstant(ConstantRow, TruthValue) <> 0 Then
                        RuleId = "FBL-BOOL-014"
                        If BooleanExpressionIsConstant(ValueRow) Then
                            If ComparisonFoldedBooleanMessage(ExpressionRow, ValueRow, TruthValue, _
                                OperatorText, MessageText, FailureText) = 0 Then Return 0
                        Else
                            MessageText = ComparisonBooleanMessage(ExpressionRow, ValueRow, TruthValue, OperatorText)
                        End If
                        If AppendCompilerBooleanFinding(Findings(), FindingCount, RuleId, CategoryText, _
                            SitePath, SiteLine, SiteColumn, MessageText, FailureText) = 0 Then Return 0
                    End If
                    If CheckZero <> 0 AndAlso ComparisonExpressionIsInteger(ValueRow) <> 0 AndAlso _
                       ComparisonIntegerZero(ConstantRow) <> 0 Then
                        RuleId = "FBL-BOOL-029"
                        MessageText = ComparisonIntegerTruthMessage(OperatorText)
                        If AppendCompilerBooleanFinding(Findings(), FindingCount, RuleId, CategoryText, _
                            SitePath, SiteLine, SiteColumn, MessageText, FailureText) = 0 Then Return 0
                    End If
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

#EndIf
' end of fb_linter_comparison_rules.bi
