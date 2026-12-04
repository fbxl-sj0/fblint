' Project: fb-linter floating accuracy policies
' File: fb_linter_floating_accuracy.bi
' Purpose: Review compiler-selected patterns with dedicated numeric counterparts.
' Responsibilities: Accuracy/performance advice, context, physical sites and refusal.
' This file intentionally does NOT promise bit equality, speedups or source rewrites.
#Ifndef FB_LINTER_FLOATING_ACCURACY_BI
#Define FB_LINTER_FLOATING_ACCURACY_BI
#Include Once "fb_linter_floating_accuracy_inputs.bi"
#Include Once "fb_linter_floating_angle_inputs.bi"

Const FLOATING_ACCURACY_WORK_LIMIT As LongInt = 96000000
Const FLOATING_ACCURACY_SITE_LIMIT As LongInt = 4096

Private Function FloatingAccuracyClassify(ByRef Fact As SemanticExpressionFact, ByRef Keys As FloatingAccuracyContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If FloatingAccuracyFloat(Fact) = 0 Then
        Dim As ConversionNumericType IntegerType
        If FloatingIntegerAbsType(Fact, IntegerType) Then Return FloatingAccuracyAbs(Fact, Keys, WorkLeft, FailureText)
        Return 0
    End If
    Dim As SemanticExpressionOperation UnaryOperation, Operation, Child, LeftSquare, RightSquare
    If FloatingAccuracyIntrinsic(Fact, "logarithm", Keys, UnaryOperation, WorkLeft, FailureText) Then
        If FloatingAccuracyBinary(UnaryOperation.OriginalLeft, "add", Keys, Child, WorkLeft, FailureText) AndAlso _
           SemanticExpressionSameType(Fact, Child.Result) Then
            If (FloatingAccuracyValue(Child.SelectedLeft, 1) AndAlso FloatingAccuracyPure(Child.OriginalLeft, Keys, WorkLeft)) OrElse _
               (FloatingAccuracyValue(Child.SelectedRight, 1) AndAlso FloatingAccuracyPure(Child.OriginalRight, Keys, WorkLeft)) Then Return FLOAT_ACCURACY_LOG1P
        End If
    End If
    If FloatingAccuracyIntrinsic(Fact, "square-root", Keys, UnaryOperation, WorkLeft, FailureText) Then
        If FloatingAccuracyBinary(UnaryOperation.OriginalLeft, "add", Keys, Child, WorkLeft, FailureText) AndAlso _
           SemanticExpressionSameType(Fact, Child.Result) Then
            Dim As SemanticExpressionFact LeftBase, RightBase, LeftDomain, RightDomain
            If FloatingAccuracySquare(Child.OriginalLeft, Keys, LeftBase, LeftDomain, WorkLeft, FailureText) AndAlso _
               FloatingAccuracySquare(Child.OriginalRight, Keys, RightBase, RightDomain, WorkLeft, FailureText) AndAlso _
               SemanticExpressionSameType(Child.Result, LeftDomain) AndAlso SemanticExpressionSameType(Child.Result, RightDomain) Then Return FLOAT_ACCURACY_HYPOT
        End If
        If FloatingAccuracyFusedNorm(UnaryOperation.OriginalLeft, UnaryOperation.Result, Keys, WorkLeft, FailureText) Then _
            Return FLOAT_ACCURACY_HYPOT
    End If
    If FloatingAccuracyBinary(Fact, "subtract", Keys, Operation, WorkLeft, FailureText) Then
        If FloatingAccuracyValue(Operation.SelectedRight, 1) AndAlso FloatingAccuracyPure(Operation.OriginalRight, Keys, WorkLeft) AndAlso _
           FloatingAccuracyIntrinsic(Operation.OriginalLeft, "exponential", Keys, UnaryOperation, WorkLeft, FailureText) AndAlso _
           SemanticExpressionSameType(Operation.Result, UnaryOperation.Result) Then Return FLOAT_ACCURACY_EXPM1
    End If
    If FloatingAccuracyBinary(Fact, "power", Keys, Operation, WorkLeft, FailureText) Then
        Dim As ULongInt Bits
        If FloatingAccuracyPure(Operation.OriginalLeft, Keys, WorkLeft) Then
            If FloatingAccuracyOperandValue(Operation, 0, 2, Keys, WorkLeft, FailureText) Then Return FLOAT_ACCURACY_EXP2
            If FloatingAccuracyCanonicalE(Operation, 0, Keys, WorkLeft, FailureText) Then Return FLOAT_ACCURACY_EXP
        End If
        If FloatingAccuracyPure(Operation.OriginalRight, Keys, WorkLeft) Then
            If FloatingAccuracyOperandValue(Operation, 1, 0.5, Keys, WorkLeft, FailureText) Then Return FLOAT_ACCURACY_SQRT
            If FloatingAccuracyOperandConstant(Operation, 1, Keys, Bits, WorkLeft, FailureText) Then
                If (Operation.Result.Primitive = "double" AndAlso Bits = &H3FD5555555555555ULL) OrElse _
                   (Operation.Result.Primitive = "single" AndAlso Bits = &H3FD5555560000000ULL) Then Return FLOAT_ACCURACY_CBRT
            End If
            If FloatingAccuracyOperandValue(Operation, 1, 2, Keys, WorkLeft, FailureText) AndAlso _
               SemanticExpressionSameType(Operation.Result, Operation.OriginalLeft) AndAlso _
               FloatingAccuracyPure(Operation.OriginalLeft, Keys, WorkLeft) Then Return FLOAT_ACCURACY_SQUARE
        End If
    End If
    If FloatingAccuracyBinary(Fact, "divide", Keys, Operation, WorkLeft, FailureText) Then
        Dim As SemanticExpressionOperation Numerator, Denominator
        If FloatingAccuracyIntrinsic(Operation.OriginalLeft, "any-logarithm", Keys, Numerator, WorkLeft, FailureText) AndAlso _
           FloatingAccuracyIntrinsic(Operation.OriginalRight, "any-logarithm", Keys, Denominator, WorkLeft, FailureText) AndAlso _
           Numerator.OperatorText = Denominator.OperatorText AndAlso _
           SemanticExpressionSameType(Operation.Result, Numerator.Result) AndAlso _
           SemanticExpressionSameType(Operation.Result, Denominator.Result) AndAlso _
           FloatingAccuracyPure(Denominator.OriginalLeft, Keys, WorkLeft) Then
            If FloatingAccuracyOperandValue(Denominator, 0, 2, Keys, WorkLeft, FailureText) Then Return FLOAT_ACCURACY_LOG2
            If FloatingAccuracyOperandValue(Denominator, 0, 10, Keys, WorkLeft, FailureText) Then Return FLOAT_ACCURACY_LOG10
            If FloatingAccuracyCanonicalE(Denominator, 0, Keys, WorkLeft, FailureText) Then Return FLOAT_ACCURACY_NATURAL_LOG
        End If
        Dim As Integer AnglePattern = FloatingAngleOperation(Operation, Keys, WorkLeft, FailureText)
        If AnglePattern Then Return AnglePattern
    End If
    Dim As Integer IsAddition = FloatingAccuracyBinary(Fact, "add", Keys, Operation, WorkLeft, FailureText)
    If IsAddition = 0 Then
        If FloatingAccuracyBinary(Fact, "subtract", Keys, Operation, WorkLeft, FailureText) = 0 Then
            If FloatingAccuracyBinary(Fact, "multiply", Keys, Operation, WorkLeft, FailureText) Then _
                Return FloatingAngleOperation(Operation, Keys, WorkLeft, FailureText)
            Return FloatingAccuracyAbs(Fact, Keys, WorkLeft, FailureText)
        End If
    End If
    Dim As SemanticExpressionFact Addend
    Dim As Integer HasMultiply
    If FloatingAccuracyProduct(Operation.OriginalLeft, Keys, Child, WorkLeft, FailureText) Then
        Addend = Operation.OriginalRight: HasMultiply = -1
    ElseIf FloatingAccuracyProduct(Operation.OriginalRight, Keys, Child, WorkLeft, FailureText) Then
        Addend = Operation.OriginalLeft: HasMultiply = -1
    End If
    If HasMultiply AndAlso SemanticExpressionSameType(Operation.Result, Child.Result) AndAlso _
       FloatingAccuracyPure(Child.OriginalLeft, Keys, WorkLeft) AndAlso _
       FloatingAccuracyPure(Child.OriginalRight, Keys, WorkLeft) AndAlso _
       FloatingAccuracyPure(Addend, Keys, WorkLeft) Then Return FLOAT_ACCURACY_FMA
    Return 0
End Function

Private Function FloatingAccuracyRule(ByVal Pattern As Integer) As String
    If Pattern >= FLOAT_ACCURACY_EXPM1 Then Return "FBL-NUM-059"
    Return "FBL-NUM-058"
End Function

Private Function FloatingAccuracyMessage(ByVal Pattern As Integer, ByRef Fact As SemanticExpressionFact) As String
    Dim As String FunctionText, DetailText
    If Pattern = FLOAT_ACCURACY_INTEGER_ABS OrElse Pattern = FLOAT_ACCURACY_INTEGER_NEGATIVE_ABS OrElse _
       Pattern = FLOAT_ACCURACY_PROMOTED_ABS OrElse Pattern = FLOAT_ACCURACY_PROMOTED_NEGATIVE_ABS Then
        Dim As Integer NegativeMagnitude = (Pattern = FLOAT_ACCURACY_INTEGER_NEGATIVE_ABS OrElse Pattern = FLOAT_ACCURACY_PROMOTED_NEGATIVE_ABS)
        Dim As String Counterpart = IIf(NegativeMagnitude, "-Abs", "Abs")
        Dim As String RangeText
        If Pattern = FLOAT_ACCURACY_INTEGER_ABS OrElse Pattern = FLOAT_ACCURACY_INTEGER_NEGATIVE_ABS Then _
            RangeText = " Preserve the signed-minimum case; negation and Abs in that signed domain can overflow."
        Return "Compiler-selected signed integer choice: review " + Counterpart + _
            " with the compiler's integer promotion and existing destination conversions. Keep the input evaluation unchanged." + _
            RangeText + " No automatic rewrite."
    End If
    If Pattern = FLOAT_ACCURACY_RADIANS OrElse Pattern = FLOAT_ACCURACY_DEGREES Then
        Dim As String FactorText = IIf(Pattern = FLOAT_ACCURACY_RADIANS, "pi / 180", "180 / pi")
        Return "Compiler-selected " + Fact.Primitive + " angle conversion: review multiplication by a constant factor (" + _
            FactorText + ") formed in the same precision. Keep the input evaluation once. Reassociation can change " + _
            "rounding, signed zero, NaNs, range/exception behavior and performance; preserve the numeric contract. No automatic rewrite."
    End If
    Select Case Pattern
    Case FLOAT_ACCURACY_FMA: FunctionText = "fma": DetailText = "a multiply/add or multiply/subtract shape can use one final rounding"
    Case FLOAT_ACCURACY_EXP2: FunctionText = "exp2": DetailText = "the selected power base is exactly two"
    Case FLOAT_ACCURACY_EXP: FunctionText = "Exp": DetailText = "the selected power base is the canonical representation of e"
    Case FLOAT_ACCURACY_SQRT: FunctionText = "Sqr/sqrt": DetailText = "the selected exponent is exactly one half"
    Case FLOAT_ACCURACY_SQUARE: FunctionText = "multiplication": DetailText = "a stable floating input is raised to exactly two"
    Case FLOAT_ACCURACY_LOG2: FunctionText = "log2": DetailText = "a natural-log ratio computes a base-two logarithm"
    Case FLOAT_ACCURACY_LOG10: FunctionText = "log10": DetailText = "a natural-log ratio computes a base-ten logarithm"
    Case FLOAT_ACCURACY_NATURAL_LOG: FunctionText = "Log/log": DetailText = "an equal-base log ratio computes a natural logarithm at the canonical representation of e"
    Case FLOAT_ACCURACY_ABS: FunctionText = "Abs": DetailText = "the pure conditional selects an absolute-value shape"
    Case FLOAT_ACCURACY_NEGATIVE_ABS: FunctionText = "-Abs": DetailText = "the pure conditional selects a negative absolute-value shape"
    Case FLOAT_ACCURACY_EXPM1: FunctionText = "expm1": DetailText = "subtracting one from Exp can lose small results to cancellation"
    Case FLOAT_ACCURACY_LOG1P: FunctionText = "log1p": DetailText = "adding one before Log can erase a small input"
    Case FLOAT_ACCURACY_HYPOT: FunctionText = "hypot": DetailText = "square-root of a sum of floating squares can overflow or underflow before the root"
    Case FLOAT_ACCURACY_CBRT: FunctionText = "cbrt": DetailText = "the exponent is the canonical one-third approximation; negative-input behavior differs"
    End Select
    Return "Compiler-selected " + Fact.Primitive + " pattern: " + DetailText + ". Review " + FunctionText + _
        " in the same precision where the target math library provides it. Rounding, signed zero, NaNs, range/exception behavior and performance may differ; preserve evaluation and the numeric contract. No automatic rewrite."
End Function

#Include Once "fb_linter_floating_abs_flow.bi"

Sub RunFloatingAccuracyChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       (RuleIsEnabled("FBL-NUM-058", "num") = 0 AndAlso RuleIsEnabled("FBL-NUM-059", "num") = 0) Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: floating accuracy needs complete compiler-owned inputs for " + RootPath: Exit Sub
    End If
    Dim As String Required(0 To 8) = {"typed-source-expressions", "parsed-expression-origins", "selected-numeric-operands", _
        "original-iif-inputs", "lowered-ast", "procedure-linkage", "selected-call-argument-inputs", _
        "formal-passing-modes", "source-call-macro-references"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Position As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Position)) = 0 Then
                RecordAnalysisFailure "fb-linter: floating accuracy needs " + Required(Position) + " for " + RootPath: Exit Sub
            End If
        Next Position
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = FLOATING_ACCURACY_WORK_LIMIT, ByteCount
    Dim As String FailureText
    Dim As UByte Blocked(0 To FLOAT_ACCURACY_CBRT)
    Dim As FloatingAccuracyContext Keys
    Dim As SemanticExpressionPolicyIndex Context
    If FloatingAccuracyBodyGuards(Blocked(), WorkLeft, FailureText) = 0 OrElse _
       SemanticExpressionPolicyBuild(Context, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    RepeatedValueIndex Keys.Values, WorkLeft
    If FloatingCallIndexBuild(Keys, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As UByte Candidates(), Kinds(), Covered()
    ReDim Candidates(0 To Schema27RowCount): ReDim Kinds(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("E")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "floating accuracy expression work limit exceeded": Exit Do
        Dim As SemanticExpressionFact Fact
        If Keys.ExpressionCalls(RowIndex) > 0 OrElse Schema27Find("EX", Schema27Value(RowIndex, 1)) > 0 OrElse _
           Schema27Find("K", "expression", Schema27Value(RowIndex, 1), "original-iif-inputs") > 0 Then
            If SemanticExpressionRead(Schema27Number(RowIndex, 1), Fact) = 0 Then FailureText = "floating accuracy expression type is unavailable": Exit Do
            ' Preprocessor expressions have no executable statement. Use the
            ' accepted value-use graph to distinguish those from damaged code
            ' expressions which still have a real native use but lack an owner.
            If Fact.StatementRow = 0 Then
                Dim As Integer CodeUse
                If SemanticExpressionHasUse(Fact, Context.Uses(), Context.UseEpoch, CodeUse, WorkLeft, FailureText) = 0 Then Exit Do
                If CodeUse = 0 Then RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
            End If
            Dim As Integer ConstantDeclaration, HasUse
            If SemanticExpressionPolicyContext(Context, Fact, ConstantDeclaration, HasUse, WorkLeft, FailureText) = 0 Then Exit Do
            If ConstantDeclaration = 0 AndAlso HasUse Then
                Dim As Integer Pattern = FloatingAccuracyClassify(Fact, Keys, WorkLeft, FailureText)
                If Len(FailureText) Then Exit Do
                If Pattern AndAlso Blocked(Pattern) = 0 Then
                    Dim As String RuleId = FloatingAccuracyRule(Pattern)
                    If RuleIsEnabled(RuleId, "num") Then Candidates(RowIndex) = 1: Kinds(RowIndex) = CUByte(Pattern)
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "floating accuracy traversal budget exhausted"
    If Len(FailureText) = 0 Then
        If SemanticExpressionPolicyDescendants(Context, Candidates(), Covered(), WorkLeft, FailureText) = 0 Then _
            FailureText = "floating accuracy ancestry is incomplete: " + FailureText
    End If
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If Len(FailureText) = 0 Then
        If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then _
            FailureText = "floating accuracy physical sources are incomplete: " + FailureText
    End If
    Dim As FormalSpanFinding Sites(0 To FLOATING_ACCURACY_SITE_LIMIT - 1)
    Dim As String Messages(0 To FLOATING_ACCURACY_SITE_LIMIT - 1), Rules(0 To FLOATING_ACCURACY_SITE_LIMIT - 1)
    Dim As LongInt SiteCount
    RowIndex = Schema27First("E")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "floating accuracy reporting budget exhausted": Exit Do
        If Candidates(RowIndex) AndAlso Covered(RowIndex) = 0 Then
            If SiteCount >= FLOATING_ACCURACY_SITE_LIMIT Then FailureText = "floating accuracy finding limit exceeded": Exit Do
            Dim As SemanticExpressionFact Fact
            Dim As SemanticExpressionOrigin Origin
            If SemanticExpressionRead(Schema27Number(RowIndex, 1), Fact) = 0 OrElse _
               SemanticExpressionGetOrigin(Fact, Origin, WorkLeft, Fact.OperatorRow > 0) = 0 Then
                FailureText = "floating accuracy physical origin is unavailable for expression " + Schema27Value(RowIndex, 1) + _
                    " pattern " + LTrim(Str(Kinds(RowIndex))): Exit Do
            End If
            Dim As String AnchorText
            If UnusedRoundingLocation(Origin.LocationRow, Sites(SiteCount), AnchorText, SourceBytes(), VerifiedFiles(), _
                FileCount, WorkLeft, FailureText) = 0 Then Exit Do
            Rules(SiteCount) = FloatingAccuracyRule(Kinds(RowIndex))
            Messages(SiteCount) = FloatingAccuracyMessage(Kinds(RowIndex), Fact)
            SiteCount += 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) = 0 AndAlso RuleIsEnabled("FBL-NUM-058", "num") Then
        If FloatingAbsCollectStatements(Keys, Blocked(), Sites(), Messages(), Rules(), SiteCount, _
            SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then
            If Len(FailureText) = 0 Then FailureText = "floating absolute-value statement analysis failed"
        End If
    End If
    SemanticExpressionPolicyReset Context
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Position As LongInt = 0 To SiteCount - 1
        If PlanFindingPublication(Sites(Position).Path, Sites(Position).LineNumber, Sites(Position).ColumnNumber, Rules(Position), Messages(Position)) = 0 Then Exit For
    Next Position
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: floating accuracy publication failed for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Position As LongInt = 0 To SiteCount - 1
        ConstantReportAt Sites(Position).Path, Sites(Position).LineNumber, Sites(Position).ColumnNumber, Rules(Position), Messages(Position), "num", SEVERITY_INFO
    Next Position
End Sub

#EndIf
' end of fb_linter_floating_accuracy.bi
