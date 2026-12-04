' Project: fb-linter
' File: fb_linter_float_literal_rules.bi
' Purpose: Review accepted decimal floating literals in their native precision.
' Responsibilities: Exact whole-value loss, shortest precision and initializer policy.
' This file intentionally does NOT reparse source, infer destination types or offer fixes.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_FLOAT_LITERAL_RULES_BI
#Define FB_LINTER_FLOAT_LITERAL_RULES_BI
#Include Once "fb_linter_float_decimal.bi"

' -------------------------------------------------------------------------
' Native literal policy
' -------------------------------------------------------------------------

Function FloatLiteralWholeInput(ByVal ExpressionRow As LongInt, ByRef WholeText As String) As Integer
    If NumericLiteralProperty(ExpressionRow, "original-float-text-complete") <> "1" Then Return 0
    Dim As String TokenText = NumericLiteralProperty(ExpressionRow, "original-float-text")
    Return NumericDecimalWhole(TokenText, WholeText)
End Function

Function FloatLiteralNative(ByVal ExpressionRow As LongInt, ByRef Value As FloatDecimalValue) As Integer
    Dim As ConversionNumericType LiteralType
    If NumericSemanticExpressionType(ExpressionRow, LiteralType) = 0 OrElse LiteralType.IsFloating = 0 Then Return 0
    Dim As LongInt ValueRow = NumericSemanticValue(ExpressionRow)
    Dim As ULongInt Bits
    If Schema27Value(ValueRow, 3) <> "float64-bits" OrElse _
       ConversionFloatBits(Schema27Value(ValueRow, 4), Bits) = 0 Then Return 0
    Return FloatDecimalDecode(Bits, LiteralType.BitWidth, Value)
End Function

Function FloatLiteralPolicy(ByVal ExpressionRow As LongInt, ByVal CheckLoss As Integer, _
    ByVal CheckPrecision As Integer, ByRef WorkLeft As LongInt, ByRef Flags As UByte) As Integer
    Dim As FloatDecimalValue Value
    If FloatLiteralNative(ExpressionRow, Value) = 0 Then Return 0
    ' The compiler owns literal typing; an assignment to Single does not turn
    ' an original Double into a Single. Precision advice skips infinities,
    ' while NUM-023 retains its existing exact-whole overflow warning.
    Dim As String WholeText, StoredText
    If Value.Finite = 0 Then
        If CheckLoss AndAlso FloatLiteralWholeInput(ExpressionRow, WholeText) Then Flags Or= 1
        Return -1
    End If
    Dim As String TokenText = NumericLiteralProperty(ExpressionRow, "original-float-text")
    Dim As Integer HasExponent = (NumericLiteralProperty(ExpressionRow, "original-float-exponent") = "1")
    If CheckLoss Then
        If Value.Whole Then
            If FloatDecimalWhole(Value, StoredText, WorkLeft) = 0 Then Return 0
            If HasExponent = 0 Then
                ' Clippy also catches fractions which round to a different
                ' integral part. An original 1.000... rounding to 1 stays quiet.
                Dim As Integer DotPosition = InStr(TokenText, ".")
                If DotPosition Then
                    WholeText = Left(TokenText, DotPosition - 1)
                Else
                    WholeText = TokenText
                End If
                While Len(WholeText) > 1 AndAlso Left(WholeText, 1) = "0"
                    WholeText = Mid(WholeText, 2)
                Wend
                If Len(WholeText) = 0 Then WholeText = "0"
                If WholeText <> StoredText Then Flags Or= 1
            Else
                ' Preserve NUM-023's stronger exact-integer exponent check.
                ' Rust's display spelling can hide the exact integer at large
                ' magnitudes. Our proof compares the actual IEEE integer.
                If NumericLiteralProperty(ExpressionRow, "original-float-text-complete") <> "1" Then Return 0
                If FloatLiteralWholeInput(ExpressionRow, WholeText) AndAlso WholeText <> StoredText Then Flags Or= 1
            End If
        ElseIf FloatLiteralWholeInput(ExpressionRow, WholeText) Then
            Flags Or= 1
        End If
    End If
    ' A whole result without an exponent belongs to the loss policy, including
    ' its quiet equal-integer cases. Do not issue a second precision warning.
    If CheckPrecision = 0 OrElse (Value.Whole AndAlso HasExponent = 0) OrElse (Flags And 1) Then Return -1
    Dim As Integer OriginalDigits = CInt(ValLng(NumericLiteralProperty(ExpressionRow, "original-float-digits")))
    Dim As Integer NativeDigits = IIf(Value.Precision = 24, 6, 15)
    If OriginalDigits <= NativeDigits Then Return -1
    Dim As String InitializerKind = NumericLiteralProperty(ExpressionRow, "original-float-initializer")
    If InitializerKind <> "value" AndAlso OriginalDigits >= Options.ConstLiteralDigitsThreshold Then Return -1
    Dim As Integer ShortestDigits = FloatDecimalShortestDigits(Value, WorkLeft)
    If ShortestDigits < 0 Then Return 0
    If ShortestDigits < OriginalDigits Then Flags Or= 2
    Return -1
End Function

' -------------------------------------------------------------------------
' Complete-model collection and ordered publication
' -------------------------------------------------------------------------

Sub RunFloatLiteralChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SemanticFloatLiteralRulesEnabled() = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: floating literal review requires a complete current compiler model for " + RootPath
        Exit Sub
    End If
    If NumericPolicyCapabilities(RootPath) = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "original-float-literal-inputs"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "parsed-numeric-literals"), 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: original floating literal inputs are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    Dim As Integer CheckLoss = (SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-NUM-023", "num"))
    Dim As Integer CheckPrecision = ((Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso RuleIsEnabled("FBL-NUM-049", "num"))
    Dim As LongInt WorkLeft = NUMERIC_SEMANTIC_WORK_LIMIT
    Dim As LongInt MaxExpressionId, OriginHeads(), NextOrigins()
    Dim As UByte Unevaluated(), Findings()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    ReDim Findings(0 To MaxExpressionId)
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "expression" Then
            Dim As LongInt ExpressionId = Schema27Number(RowIndex, 2)
            If Unevaluated(ExpressionId) = 0 Then
                Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 2))
                If Schema27Value(RowIndex, 3) = "original-float-text" Then
                    If FloatLiteralPolicy(ExpressionRow, CheckLoss, CheckPrecision, WorkLeft, Findings(ExpressionId)) = 0 Then
                        RecordAnalysisFailure "fb-linter: floating literal value proof is incomplete or exceeds its budget for " + RootPath
                        Exit Sub
                    End If
                ElseIf CheckLoss AndAlso Schema27Value(RowIndex, 3) = "assignment-target-dtype" Then
                    Dim As ConversionNumericType TargetType
                    If NumericSemanticType(Schema27Number(RowIndex, 4), 0, TargetType, Schema27Rows(RowIndex).ModuleOrdinal) AndAlso TargetType.IsFloating Then
                        Dim As LongInt LiteralRow = NumericLiteralOrigin(ExpressionRow, OriginHeads(), WorkLeft)
                        If LiteralRow > 0 AndAlso NumericLiteralProperty(LiteralRow, "numeric-literal-kind") = "float" AndAlso _
                           NumericLiteralProperty(LiteralRow, "numeric-literal-base") = "decimal" Then
                            Dim As String WholeText
                            If FloatLiteralWholeInput(LiteralRow, WholeText) Then
                                Dim As LongInt ValueRow = NumericSemanticValue(LiteralRow)
                                If ConversionValueFits(Schema27Value(ValueRow, 3), Schema27Value(ValueRow, 4), TargetType) = 0 Then _
                                    Findings(Schema27Number(LiteralRow, 1)) Or= 1
                            End If
                        End If
                    End If
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As LongInt SiteSlots(), SiteCount
    Dim Sites() As NumericPolicyFindingSite
    ReDim SiteSlots(0 To MaxExpressionId)
    ReDim Sites(0 To 31)
    For ExpressionId As LongInt = 1 To MaxExpressionId
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        If Findings(ExpressionId) = 0 Then Continue For
        SiteCount += 1
        If SiteCount > UBound(Sites) Then ReDim Preserve Sites(0 To (UBound(Sites) + 1) * 2)
        If NumericMaskLiteralSite(Schema27Find("E", LTrim(Str(ExpressionId))), Sites(SiteCount)) = 0 Then
            RecordAnalysisFailure "fb-linter: floating literal physical origin is unavailable for " + RootPath
            Exit Sub
        End If
        SiteSlots(ExpressionId) = SiteCount
    Next ExpressionId
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: floating literal work budget exceeded for " + RootPath: Exit Sub
    For ExpressionId As LongInt = 1 To MaxExpressionId
        If Findings(ExpressionId) And 1 Then
            NumericPolicyReport ExpressionId, "FBL-NUM-023", "decimal floating literal changes its integral value in the compiler-selected literal type or accepted floating destination; review the intended value.", SiteSlots(), Sites()
        ElseIf Findings(ExpressionId) And 2 Then
            NumericPolicyReport ExpressionId, "FBL-NUM-049", "decimal floating literal specifies more significant digits than its native precision needs; use an intentional precision or a named constant for highly specified values.", SiteSlots(), Sites()
        End If
    Next ExpressionId
End Sub

#EndIf
' end of fb_linter_float_literal_rules.bi
