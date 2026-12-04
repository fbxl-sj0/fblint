' Project: fb-linter
' File: fb_linter_conditional_rules.bi
' Purpose: Report compiler-confirmed conditional conversions and readability.
' Responsibilities: Independent policies, original result types and effect-aware advice.
' This file intentionally does NOT rewrite source or select UDT cast overloads.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_CONDITIONAL_RULES_BI
#Define FB_LINTER_CONDITIONAL_RULES_BI
#Include Once "fb_linter_conditional_model.bi"
#Include Once "fb_linter_identical_iif.bi"
#Include Once "fb_linter_nested_conditionals.bi"

Function CompilerConditionalExpressionsEnabled() As Integer
    Return (CompilerIdenticalIifEnabled() OrElse CompilerInvertedSubtractionEnabled() OrElse CompilerNestedConditionalsEnabled() OrElse CompilerBooleanConstantTestsEnabled() OrElse (SelectedRuleCount > 0 AndAlso _
        (RuleIsEnabled("FBL-BOOL-024", "bool") OrElse RuleIsEnabled("FBL-BOOL-017", "bool"))))
End Function

Function ConditionalConstantValue(ByVal ExpressionRow As LongInt, ByRef ValueOut As Integer, _
    ByRef IsBoolean As Integer, ByRef FailureText As String) As Integer
    IsBoolean = 0
    If BooleanExpressionIsConstant(ExpressionRow) = 0 Then Return 0
    Dim As LongInt TypeRow = Schema27Find("NT", "expression", Schema27Value(ExpressionRow, 1), "value")
    Dim As LongInt ConstantRow = Schema27Find("C", "expression", Schema27Value(ExpressionRow, 1))
    If TypeRow = 0 OrElse ConstantRow = 0 Then
        FailureText = "compiler conditional constant receipt is missing": Return 0
    End If
    If Schema27Number(TypeRow, 6) <> 0 Then Return 0
    IsBoolean = (Schema27Value(TypeRow, 4) = "boolean")
    If IsBoolean = 0 AndAlso BooleanAlgebraIntegral(ExpressionRow) = 0 Then Return 0
    Dim As String ValueText = Schema27Value(ConstantRow, 4)
    If Schema27Value(ConstantRow, 3) <> "signed" AndAlso Schema27Value(ConstantRow, 3) <> "unsigned" Then Return 0
    Select Case ValueText
    Case "0", "-0": ValueOut = 0
    Case "1": ValueOut = 1
    Case "-1": ValueOut = -1
    Case Else: Return 0
    End Select
    Return -1
End Function

Function ConditionalConversionAdvice(ByVal ConditionRow As LongInt, ByVal Negated As Integer, _
    ByVal IntegerResult As Integer) As String
    Dim As String TruthText = "CBool", CastText = "Cast", TypeOfText = "TypeOf", IntegerText = "CInt"
    If Schema27Value(Schema27First("Q"), 4) = "qb" Then
        TruthText = "__CBool": CastText = "__Cast": TypeOfText = "__TypeOf"
    End If
    Dim As LongInt TypeRow = Schema27Find("NT", "expression", Schema27Value(ConditionRow, 1), "value")
    Dim As String ValueText = TruthText + "(condition)"
    If Schema27Number(TypeRow, 6) > 0 Then ValueText = TruthText + "(condition <> 0)"
    If Schema27Value(TypeRow, 4) = "type" AndAlso Schema27Number(TypeRow, 6) = 0 Then
        ValueText = "the Boolean result of the same compiler-selected condition cast"
        If Negated <> 0 Then ValueText = "the negation of " + ValueText
        If IntegerResult <> 0 Then ValueText = "Abs(" + IntegerText + "(" + ValueText + "))"
        Return ValueText + ", converted to the original result type"
    End If
    If Negated <> 0 Then ValueText = "Not " + ValueText
    If IntegerResult <> 0 Then ValueText = "Abs(" + IntegerText + "(" + ValueText + "))"
    Return CastText + "(" + TypeOfText + "(original expression), " + ValueText + ")"
End Function

Function CollectCompilerConditionalExpressions(ByRef RootPath As String, Statements() As BooleanReplayStatement, _
    ByVal StatementCount As LongInt, Findings() As CompilerBooleanFinding, ByRef FindingCount As LongInt, _
    ByVal IsReplay As Integer, ByRef FailureText As String) As Integer
    Dim As CompilerConditionalFrame Frames()
    If IndexCompilerConditionals(Frames(), Statements(), StatementCount, IsReplay, FailureText) = 0 Then Return 0
    Dim As LongInt InvertedTargets(0 To UBound(Frames))
    If CompilerInvertedSubtractionEnabled() Then
        ' Captures after IIf retain the original expression identity. Carry
        ' an observed result destination back through those wrappers only;
        ' an enclosing arithmetic operation is a distinct value boundary.
        For Identity As LongInt = UBound(Frames) To 1 Step -1
            Dim As LongInt CurrentRow = Frames(Identity).RowIndex
            If CurrentRow = 0 Then Continue For
            Dim As LongInt TargetRow = Schema27Find("K", "expression", LTrim(Str(Identity)), "assignment-target-dtype")
            If TargetRow > 0 Then InvertedTargets(Identity) = Schema27Number(TargetRow, 4)
            If InvertedTargets(Identity) = 0 OrElse Frames(Identity).IsIIf Then Continue For
            Dim As LongInt Operands = Schema27Find("EX", LTrim(Str(Identity)))
            Dim As LongInt ChildRow = 0
            If Operands = 0 AndAlso Schema27Value(CurrentRow, 11) = "none" Then ChildRow = Frames(Identity).ParsedSourceRow
            If Schema27Value(Operands, 2) = "group" Then ChildRow = Schema27Find("E", Schema27Value(Operands, 4))
            If ChildRow > 0 Then InvertedTargets(Schema27Number(ChildRow, 1)) = InvertedTargets(Identity)
        Next Identity
    End If
    Dim As LongInt RowIndex = Schema27First("E"), ExpressionId, ConditionRow, TrueRow, FalseRow, Slot
    Dim As Integer TrueValue, FalseValue, TrueBoolean, FalseBoolean, TrueKnown, FalseKnown, Negated
    Dim As Integer SiteLine, SiteColumn, IntegerResult
    Dim As String RuleId, MessageText, SitePath, CategoryText = "bool"
    Dim As LongInt NestedWorkLeft = BOOLEAN_MODEL_WORK_LIMIT
    Do While RowIndex > 0
        ExpressionId = Schema27Number(RowIndex, 1)
        If Frames(ExpressionId).IsIIf = 0 Then RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
        If CompilerNestedConditionalsEnabled() <> 0 Then
            If CollectNestedConditionalOperands(RootPath, ExpressionId, Frames(), Statements(), IsReplay, _
                Findings(), FindingCount, NestedWorkLeft, FailureText) = 0 Then Return 0
        End If
        ConditionRow = Frames(ExpressionId).ArgumentRows(2)
        TrueRow = Frames(ExpressionId).ArgumentRows(1)
        FalseRow = Frames(ExpressionId).ArgumentRows(0)
        Slot = Schema27Rows(Frames(ExpressionId).OwnerRow).WorkOrdinal
        If IsReplay <> 0 OrElse Statements(Slot).OriginalReplaySites <> 0 Then
            With Statements(Slot)
                SitePath = .ConditionalPath: SiteLine = .ConditionalLine: SiteColumn = .ConditionalColumn
            End With
        Else
            BooleanExpressionSite RootPath, RowIndex, 0, SitePath, SiteLine, SiteColumn
            ConditionalMappedSite RootPath, "expression", RowIndex, SitePath, SiteLine, SiteColumn
        End If
        If CompilerInvertedSubtractionEnabled() Then
            Dim As LongInt InvertedTarget = InvertedTargets(ExpressionId)
            If InvertedTarget = 0 Then InvertedTarget = InvertedSubtractionResultType(RowIndex)
            If InvertedSubtractionMatch(ConditionRow, TrueRow, FalseRow, InvertedTarget, _
                Schema27Rows(RowIndex).ModuleOrdinal, NestedWorkLeft, FailureText) Then
                Dim As String NumericRule = "FBL-NUM-060", NumericCategory = "num"
                Dim As String NumericMessage = "IIf integer test selects reversed subtraction that can wrap before result conversion; review the operand order."
                If AppendCompilerBooleanFinding(Findings(), FindingCount, NumericRule, NumericCategory, SitePath, _
                    SiteLine, SiteColumn, NumericMessage, FailureText) = 0 Then Return 0
            End If
            If Len(FailureText) Then Return 0
        End If
        If CompilerBooleanConstantTestsEnabled() <> 0 AndAlso BooleanExpressionIsConstant(ConditionRow) <> 0 Then
            RuleId = "FBL-BOOL-007": MessageText = "condition is constant."
            If AppendCompilerBooleanFinding(Findings(), FindingCount, RuleId, CategoryText, SitePath, _
                SiteLine, SiteColumn, MessageText, FailureText) = 0 Then Return 0
        End If
        If CompilerIdenticalIifEnabled() AndAlso IdenticalIifArms(RowIndex) Then
            RuleId = "FBL-BOOL-045"
            MessageText = "IIf arms have identical compiler-observed structures; review the conditional while preserving condition evaluation, result conversions and temporary lifetimes. No automatic rewrite."
            If AppendCompilerBooleanFinding(Findings(), FindingCount, RuleId, CategoryText, SitePath, _
                SiteLine, SiteColumn, MessageText, FailureText) = 0 Then Return 0
        End If
        RuleId = "": FailureText = ""
        TrueKnown = ConditionalConstantValue(TrueRow, TrueValue, TrueBoolean, FailureText)
        FalseKnown = ConditionalConstantValue(FalseRow, FalseValue, FalseBoolean, FailureText)
        If Len(FailureText) > 0 Then Return 0
        IntegerResult = 0
        If TrueKnown <> 0 AndAlso FalseKnown <> 0 Then
            If TrueBoolean <> 0 AndAlso FalseBoolean <> 0 AndAlso TrueValue <> FalseValue AndAlso _
               SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-BOOL-024", "bool") <> 0 Then
                RuleId = "FBL-BOOL-024": Negated = (TrueValue = 0)
                MessageText = "IIf arms produce opposite Boolean constants; use "
            ElseIf TrueBoolean = 0 AndAlso FalseBoolean = 0 AndAlso TrueValue <> FalseValue AndAlso _
                   (TrueValue = 0 OrElse TrueValue = 1) AndAlso (FalseValue = 0 OrElse FalseValue = 1) AndAlso _
                   SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-BOOL-017", "bool") <> 0 Then
                RuleId = "FBL-BOOL-017": Negated = (TrueValue = 0): IntegerResult = -1
                MessageText = "IIf arms convert a condition to integer 1/0; use "
            End If
        End If
        If Len(RuleId) > 0 Then
            MessageText += ConditionalConversionAdvice(ConditionRow, Negated, IntegerResult) + _
                ". Evaluate the condition once and retain its selected cast and temporary lifetimes."
            If AppendCompilerBooleanFinding(Findings(), FindingCount, RuleId, CategoryText, SitePath, _
                SiteLine, SiteColumn, MessageText, FailureText) = 0 Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    FailureText = ""
    Return -1
End Function

#EndIf
' end of fb_linter_conditional_rules.bi
