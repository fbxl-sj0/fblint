' Project: fb-linter
' File: fb_linter_numeric_comparison_rules.bi
' Purpose: Review numeric comparisons and shifts from selected compiler inputs.
' Responsibilities: Signedness, ranges, bit masks, bindings and precedence.
' This file intentionally does NOT infer flags from names or reparse expressions.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_NUMERIC_COMPARISON_RULES_BI
#Define FB_LINTER_NUMERIC_COMPARISON_RULES_BI
#Include Once "fb_linter_numeric_ranges.bi"
#Include Once "fb_linter_bit_mask_facts.bi"

Function NumericComparisonRulesEnabled() As Integer
    Return (RuleIsEnabled("FBL-NUM-004", "num") OrElse RuleIsEnabled("FBL-NUM-006", "num") OrElse _
        RuleIsEnabled("FBL-NUM-008", "num") OrElse RuleIsEnabled("FBL-NUM-019", "num") OrElse _
        RuleIsEnabled("FBL-NUM-020", "num") OrElse _
        RuleIsEnabled("FBL-NUM-035", "num") OrElse RuleIsEnabled("FBL-NUM-038", "num") OrElse _
        RuleIsEnabled("FBL430", "numeric") OrElse RuleIsEnabled("FBL421", "type-safety"))
End Function

Function NumericComparisonPrecedence(ByVal LeftRow As LongInt, ByVal RightRow As LongInt) As Integer
    Dim As LongInt LeftOperands = Schema27Find("EX", Schema27Value(LeftRow, 1))
    Dim As LongInt RightOperands = Schema27Find("EX", Schema27Value(RightRow, 1))
    Dim As Integer LeftComparison = (Schema27Value(LeftOperands, 2) = "binary" AndAlso _
        NumericComparisonOperator(Schema27Value(LeftOperands, 3)))
    Dim As Integer RightComparison = (Schema27Value(RightOperands, 2) = "binary" AndAlso _
        NumericComparisonOperator(Schema27Value(RightOperands, 3)))
    ' A group node preserves explicit parentheses. Two comparison operands are
    ' an ordinary eager Boolean expression, which belongs to FBL-NUM-007.
    Return (LeftComparison <> RightComparison)
End Function

Function NumericComparisonMask(ByVal MaskedRow As LongInt, ByVal ComparedRow As LongInt, _
    ByVal ComparisonInput As LongInt, ByRef OperationText As String, OriginHeads() As LongInt, _
    NextOrigins() As LongInt, ByRef WorkLeft As LongInt) As Integer
    Return NumericBitMaskFacts(MaskedRow, ComparedRow, ComparisonInput, OperationText, _
        OriginHeads(), NextOrigins(), WorkLeft)
End Function

Function NumericComparisonNaNCall(ByVal ExpressionRow As LongInt, Aliases() As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    ExpressionRow = NumericUngroup(ExpressionRow, WorkLeft)
    If Schema27Number(ExpressionRow, 8) <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then Return 0
    Dim As LongInt ProcedureId = ContractResolveSymbol(Schema27Number(ExpressionRow, 13), Aliases(), WorkLeft)
    If ProcedureId = 0 Then Return 0
    With ContractSymbols(ProcedureId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse .BodyStartLine > 0 OrElse _
           .CallingConvention <> "cdecl" OrElse .ReturnByRef OrElse .SubTypeId <> 0 Then Return 0
        If .AliasText <> "nan" AndAlso .AliasText <> "nanf" AndAlso .AliasText <> "nanl" Then Return 0
        If (.DataTypeId And &H1FF) <> 15 AndAlso (.DataTypeId And &H1FF) <> 16 Then Return 0
        If Schema27Number(Schema27Find("F", LTrim(Str(ProcedureId))), 4) <> 1 Then Return 0
        Dim As LongInt ParameterIndex = ContractParameterAt(ProcedureId, 0)
        If ParameterIndex < 0 Then Return 0
        With ContractParameters(ParameterIndex)
            If .ModeText <> "byval" OrElse .SymbolId < 1 Then Return 0
            If (ContractSymbols(.SymbolId).DataTypeId And &H1FF) <> 36 Then Return 0
        End With
        ' The installed compiler's CRT declaration supplies this external
        ' contract. A same-named application procedure or foreign declaration
        ' elsewhere supplies no evidence that its result is IEEE NaN.
        Dim As String IncludePath = FblintFindCompilerIncludePath(FblintSemanticCachedCompiler)
        If Len(IncludePath) = 0 Then Return 0
        Dim As String ExpectedPath = ComparablePath(JoinPath(JoinPath(IncludePath, "crt"), "math.bi"))
        Dim As LongInt DeclarationIndex = .FirstDeclaration - 1
        Do While DeclarationIndex >= 0 AndAlso DeclarationIndex < ContractDeclarationCount
            WorkLeft -= 1
            If WorkLeft < 0 Then Return 0
            With ContractDeclarations(DeclarationIndex)
                If ComparablePath(.SourcePath) = ExpectedPath Then Return -1
                DeclarationIndex = .NextDeclaration - 1
            End With
        Loop
    End With
    Return 0
End Function

Function NumericComparisonOperation(ByVal OperandRow As LongInt, Aliases() As LongInt, _
    OriginHeads() As LongInt, NextOrigins() As LongInt, ByRef WorkLeft As LongInt) As Integer
    If Schema27Value(OperandRow, 2) <> "binary" Then Return 0
    Dim As LongInt ExpressionId = Schema27Number(OperandRow, 1)
    Dim As LongInt ExpressionRow = Schema27Find("E", LTrim(Str(ExpressionId)))
    If Schema27Value(ExpressionRow, 11) = "overloaded" Then Return 0
    Dim As LongInt LeftRow = Schema27Find("E", Schema27Value(OperandRow, 4))
    Dim As LongInt RightRow = Schema27Find("E", Schema27Value(OperandRow, 5))
    Dim As LongInt SelectedLeft = NumericSelectedOperand(ExpressionId, 0)
    Dim As LongInt SelectedRight = NumericSelectedOperand(ExpressionId, -1)
    Dim As ConversionNumericType LeftType, RightType, SelectedType, RightSelectedType
    If NumericComparisonType(LeftRow, LeftType) = 0 OrElse _
       NumericComparisonType(RightRow, RightType) = 0 OrElse _
       NumericComparisonType(SelectedLeft, SelectedType) = 0 OrElse _
       NumericComparisonType(SelectedRight, RightSelectedType) = 0 Then Return 0
    Dim As String OperationText = Schema27Value(OperandRow, 3)
    Dim As Integer Findings
    If OperationText = "and" OrElse OperationText = "or" Then
        If LeftType.IsFloating = 0 AndAlso RightType.IsFloating = 0 AndAlso _
           LeftType.IsBoolean = 0 AndAlso RightType.IsBoolean = 0 AndAlso _
           NumericComparisonPrecedence(LeftRow, RightRow) Then Return 4
    End If
    If OperationText = "shift-left" OrElse OperationText = "shift-right" Then
        Dim As ULongInt Magnitude
        Dim As Integer NegativeValue
        If SelectedType.IsFloating = 0 AndAlso SelectedType.IsBoolean = 0 AndAlso NumericSemanticInteger(SelectedRight, Magnitude, NegativeValue) Then
            If NegativeValue OrElse Magnitude >= CULngInt(SelectedType.BitWidth) Then Return 2
        End If
        Return 0
    End If
    If NumericComparisonOperator(OperationText) AndAlso SelectedType.IsFloating AndAlso _
       (NumericComparisonNaNCall(LeftRow, Aliases(), WorkLeft) OrElse NumericComparisonNaNCall(RightRow, Aliases(), WorkLeft)) Then Return 128
    If NumericComparisonOperator(OperationText) = 0 OrElse SelectedType.IsFloating OrElse _
       LeftType.IsFloating OrElse RightType.IsFloating Then Return 0
    If LeftType.IsBoolean = 0 AndAlso RightType.IsBoolean = 0 AndAlso _
       LeftType.IsSigned <> RightType.IsSigned AndAlso SelectedType.IsSigned = 0 Then
        Dim As LongInt SignedRow = LeftRow
        If RightType.IsSigned Then SignedRow = RightRow
        If NumericSemanticValue(SignedRow) = 0 OrElse NumericSemanticNegative(SignedRow) Then Findings Or= 1
    End If
    Dim As Integer LeftKnown = (NumericSemanticValue(SelectedLeft) > 0)
    Dim As Integer RightKnown = (NumericSemanticValue(SelectedRight) > 0)
    ' Original masks remain meaningful even when both selected comparison
    ' operands were folded. Other numeric policies retain their existing gate.
    If RightKnown Then
        Findings Or= NumericComparisonMask(LeftRow, SelectedRight, SelectedLeft, OperationText, _
            OriginHeads(), NextOrigins(), WorkLeft)
    ElseIf LeftKnown Then
        Dim As String Reversed = NumericReverseComparison(OperationText)
        Findings Or= NumericComparisonMask(RightRow, SelectedLeft, SelectedRight, Reversed, _
            OriginHeads(), NextOrigins(), WorkLeft)
    End If
    If LeftKnown = RightKnown Then Return Findings
    Dim As NumericOperandRange LeftRange, RightRange
    If NumericRangeForOperand(LeftRow, SelectedLeft, LeftRange) AndAlso _
       NumericRangeForOperand(RightRow, SelectedRight, RightRange) Then
        If NumericRangeTruth(OperationText, LeftRange, RightRange) <> 0 Then Findings Or= 16
    End If
    ' A selected type-range policy can own a duplicate proof. Selecting only
    ' the mask policy must still publish its independently established result.
    If (Findings And 16) AndAlso RuleIsEnabled("FBL-NUM-020", "num") Then Findings And= Not 8
    Return Findings
End Function

Sub NumericComparisonPublish(ByRef RootPath As String, Findings() As UByte)
    For ExpressionId As LongInt = 1 To UBound(Findings)
        If Findings(ExpressionId) = 0 Then Continue For
        Dim As LongInt ExpressionRow = Schema27Find("E", LTrim(Str(ExpressionId)))
        If Findings(ExpressionId) And 1 Then
            ' Prefer the current rule identifier; retain the legacy identifier
            ' for configurations which have not migrated to FBL-NUM-004.
            If RuleIsEnabled("FBL-NUM-004", "num") Then
                NumericSemanticReport RootPath, ExpressionRow, -1, "FBL-NUM-004", _
                    "compiler-selected comparison converts a possibly negative signed integer to unsigned."
            ElseIf RuleIsEnabled("FBL421", "type-safety") Then
                NumericSemanticReport RootPath, ExpressionRow, -1, "FBL421", _
                    "compiler-selected signed/unsigned comparison can convert a negative value to unsigned.", "type-safety"
            End If
        End If
        If Findings(ExpressionId) And 2 Then NumericSemanticReport RootPath, ExpressionRow, -1, "FBL-NUM-006", "compiler-valued shift count is negative or outside the selected operand width before normalization."
        If Findings(ExpressionId) And 2 Then NumericSemanticReport RootPath, ExpressionRow, -1, "FBL430", "compiler-valued shift count is negative or outside the selected operand width before normalization.", "numeric"
        If Findings(ExpressionId) And 4 Then NumericSemanticReport RootPath, ExpressionRow, -1, "FBL-NUM-008", "an ungrouped comparison is an operand of bitwise And/Or; verify the compiler-selected precedence."
        If Findings(ExpressionId) And 8 Then NumericSemanticReport RootPath, ExpressionRow, -1, "FBL-NUM-019", "compiler-valued mask and comparison operand force a constant comparison result; preserve any side effects."
        If Findings(ExpressionId) And 64 Then NumericSemanticReport RootPath, ExpressionRow, -1, "FBL-NUM-035", "compiler-valued Or/Xor mask changes only bits below an aligned comparison boundary."
        If Findings(ExpressionId) And 128 Then NumericSemanticReport RootPath, ExpressionRow, -1, "FBL-NUM-038", "built-in floating comparison consumes a compiler-selected CRT NaN constructor; equality and ordered comparisons are false, and inequality is true."
    Next ExpressionId
End Sub

Sub RunNumericComparisonChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse NumericComparisonRulesEnabled() = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then Exit Sub
    If NumericPolicyCapabilities(RootPath) = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "selected-numeric-operands"), 3) <> "available" Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: selected numeric operands are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = NUMERIC_SEMANTIC_WORK_LIMIT
    Dim As LongInt MaxExpressionId, OriginHeads(), NextOrigins(), Aliases()
    Dim As UByte Unevaluated(), Findings()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    ReDim Findings(0 To MaxExpressionId)
    ReDim Aliases(0 To UBound(ContractSymbols))
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 5) = "canonical-symbol" Then Aliases(Schema27Number(RowIndex, 2)) = Schema27Number(RowIndex, 4)
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("EX")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As LongInt ExpressionId = Schema27Number(RowIndex, 1)
        If Unevaluated(ExpressionId) = 0 Then Findings(ExpressionId) = NumericComparisonOperation(RowIndex, Aliases(), OriginHeads(), NextOrigins(), WorkLeft)
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: numeric comparison work budget exceeded for " + RootPath: Exit Sub
    NumericComparisonPublish RootPath, Findings()
End Sub

#EndIf
' end of fb_linter_numeric_comparison_rules.bi
