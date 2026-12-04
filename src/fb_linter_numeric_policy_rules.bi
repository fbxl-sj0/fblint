' Project: fb-linter
' File: fb_linter_numeric_policy_rules.bi
' Purpose: Review selected numeric policies from original compiler operands.
' Responsibilities: Integer identities, division and widening.
' This file intentionally does NOT evaluate source text or rewrite operations.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_NUMERIC_POLICY_RULES_BI
#Define FB_LINTER_NUMERIC_POLICY_RULES_BI
#Include Once "fb_linter_numeric_ranges.bi"
#Include Once "fb_linter_late_widening.bi"

Type NumericPolicyFindingSite
    Path As String
    LineNumber As Integer
    ColumnNumber As Integer
End Type

Function NumericPolicyRulesEnabled() As Integer
    Return (RuleIsEnabled("FBL-NUM-015", "num") OrElse RuleIsEnabled("FBL-NUM-022", "num") OrElse _
        RuleIsEnabled("FBL-NUM-027", "num") OrElse _
        RuleIsEnabled("FBL-NUM-028", "num") OrElse RuleIsEnabled("FBL-NUM-030", "num") OrElse _
        RuleIsEnabled("FBL-NUM-031", "num") OrElse RuleIsEnabled("FBL-NUM-032", "num") OrElse _
        RuleIsEnabled("FBL-NUM-033", "num") OrElse RuleIsEnabled("FBL-NUM-036", "num") OrElse _
        RuleIsEnabled("FBL-NUM-039", "num") OrElse RuleIsEnabled("FBL-NUM-017", "num"))
End Function

Function NumericPolicyZero(ByVal ExpressionRow As LongInt) As Integer
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If NumericSemanticInteger(ExpressionRow, Magnitude, NegativeValue) Then Return (Magnitude = 0)
    Dim As LongInt ValueRow = NumericSemanticValue(ExpressionRow)
    If Schema27Value(ValueRow, 3) <> "float64-bits" Then Return 0
    Dim As ConversionFloat64 Value
    If ConversionFloatBits(Schema27Value(ValueRow, 4), Value.Bits) = 0 Then Return 0
    Return (Value.Value = 0)
End Function

Function NumericModuloPolicy(ByVal OperandRow As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt ExpressionId = Schema27Number(OperandRow, 1)
    Dim As ConversionNumericType ResultType
    If NumericSemanticExpressionType(Schema27Find("E", LTrim(Str(ExpressionId))), ResultType) = 0 OrElse _
       ResultType.IsFloating Then WorkLeft = -1: Return 0
    If ResultType.IsSigned = 0 Then Return 0
    Dim As LongInt LeftRow = NumericSelectedOperand(ExpressionId, 0)
    Dim As LongInt RightRow = NumericSelectedOperand(ExpressionId, -1)
    Dim As ConversionNumericType LeftType, RightType
    Dim As Integer EnumInputs
    If LeftRow = 0 AndAlso RightRow = 0 Then
        LeftRow = Schema27Find("E", Schema27Value(OperandRow, 4))
        RightRow = Schema27Find("E", Schema27Value(OperandRow, 5))
        ' The producer's numeric-input capture excludes enum operands. The
        ' built-in Mod result still states the selected signed integer domain.
        ' Unknown enum values need no guessed coercion. Known original values
        ' must fit that domain before their signs can establish an exemption.
        EnumInputs = ((Schema27Number(LeftRow, 12) And &H1FF) = 10 AndAlso Schema27Number(LeftRow, 14) > 0) OrElse _
            ((Schema27Number(RightRow, 12) And &H1FF) = 10 AndAlso Schema27Number(RightRow, 14) > 0)
        If EnumInputs = 0 Then WorkLeft = -1: Return 0
    Else
        If NumericSemanticExpressionType(LeftRow, LeftType) = 0 OrElse _
           NumericSemanticExpressionType(RightRow, RightType) = 0 OrElse _
           LeftType.IsFloating OrElse RightType.IsFloating Then WorkLeft = -1: Return 0
    End If
    Dim As ULongInt LeftMagnitude, RightMagnitude
    Dim As Integer LeftNegative, RightNegative
    Dim As Integer LeftKnown = NumericSemanticInteger(LeftRow, LeftMagnitude, LeftNegative)
    Dim As Integer RightKnown = NumericSemanticInteger(RightRow, RightMagnitude, RightNegative)
    If LeftKnown AndAlso RightKnown Then
        If EnumInputs AndAlso (ConversionIntegerFits(LeftMagnitude, LeftNegative, ResultType) = 0 OrElse _
           ConversionIntegerFits(RightMagnitude, RightNegative, ResultType) = 0) Then WorkLeft = -1: Return 0
        ' Remainder sign conventions differ when the two constants have
        ' opposite signs. Two negative constants are not that proposition.
        Return (LeftNegative <> RightNegative)
    End If
    Return -1
End Function

Sub NumericModuloZeroComparisons(QuietSites() As UByte, ByRef WorkLeft As LongInt)
    Dim As LongInt RowIndex = Schema27First("EX")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As String OperationText = Schema27Value(RowIndex, 3)
        If Schema27Value(RowIndex, 2) = "binary" AndAlso _
           (OperationText = "equal" OrElse OperationText = "not-equal") Then
            Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 1))
            If Schema27Value(ExpressionRow, 11) <> "overloaded" Then
                For OperandField As Integer = 4 To 5
                    ' EX stores the two original operands in fields 4 and 5.
                    Dim As Integer OtherField = 9 - OperandField
                    Dim As LongInt OtherRow = Schema27Find("E", Schema27Value(RowIndex, OtherField))
                    If NumericPolicyZero(OtherRow) = 0 Then Continue For
                    Dim As LongInt InputRow = NumericUngroup( _
                        Schema27Find("E", Schema27Value(RowIndex, OperandField)), WorkLeft)
                    Dim As LongInt InputId = Schema27Number(InputRow, 1)
                    Dim As LongInt InputOperands = Schema27Find("EX", LTrim(Str(InputId)))
                    If Schema27Value(InputOperands, 2) = "binary" AndAlso _
                       Schema27Value(InputOperands, 3) = "modulo" Then QuietSites(InputId) = -1
                Next OperandField
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
End Sub

Function NumericPolicyNegativeUnit(ByVal ExpressionRow As LongInt) As Integer
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If NumericSemanticInteger(ExpressionRow, Magnitude, NegativeValue) Then _
        Return (NegativeValue AndAlso Magnitude = 1)
    Dim As LongInt ValueRow = NumericSemanticValue(ExpressionRow)
    If Schema27Value(ValueRow, 3) <> "float64-bits" Then Return 0
    Dim As ConversionFloat64 Value
    If ConversionFloatBits(Schema27Value(ValueRow, 4), Value.Bits) = 0 Then Return 0
    Return (Value.Value = -1.0)
End Function

Function NumericPolicyOperation(ByVal OperandRow As LongInt, ByRef WorkLeft As LongInt, _
    WideningMemo() As NumericWideningWidth, WideningTargets() As UByte, _
    OriginHeads() As LongInt, NextOrigins() As LongInt) As Integer
    Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(OperandRow, 1))
    If ExpressionRow = 0 OrElse Schema27Value(ExpressionRow, 11) = "overloaded" Then Return 0
    Dim As LongInt LeftRow = Schema27Find("E", Schema27Value(OperandRow, 4))
    Dim As LongInt RightRow = Schema27Find("E", Schema27Value(OperandRow, 5))
    Dim As ConversionNumericType LeftType, RightType, ResultType
    Dim As String KindText = Schema27Value(OperandRow, 2)
    Dim As String OperationText = Schema27Value(OperandRow, 3)
    Dim As Integer Findings
    If KindText = "cast" Then
        If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-NUM-030", "num") AndAlso _
           NumericWideningMacro(ExpressionRow) = 0 Then
            Dim As Integer Widening = NumericWideningCalculation(LeftRow, Schema27Number(ExpressionRow, 12), _
                WideningTargets(Schema27Number(ExpressionRow, 1)), WideningMemo(), OriginHeads(), NextOrigins(), WorkLeft)
            If Widening Then Findings Or= 32
            If Widening = 2 Then Findings Or= NUMERIC_POLICY_PORTABLE_WIDENING
        End If
        Return Findings
    End If
    If NumericSemanticExpressionType(ExpressionRow, ResultType) = 0 Then Return 0
    If KindText <> "binary" Then Return 0
    If OperationText = "modulo" AndAlso ResultType.IsFloating = 0 AndAlso _
       SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-NUM-015", "num") Then
        If NumericModuloPolicy(OperandRow, WorkLeft) Then Findings Or= 1
    End If
    If NumericSemanticExpressionType(LeftRow, LeftType) = 0 OrElse _
       NumericSemanticExpressionType(RightRow, RightType) = 0 Then Return Findings
    If ResultType.IsFloating Then
        Select Case OperationText
        Case "add", "subtract", "multiply", "divide", "power": Findings Or= 2
        End Select
        ' The advice names the selected result type, not the written operand
        ' type. A Single combined with a Double literal can select Double.
        ' Multiplication can also quiet a signaling NaN or raise an exception;
        ' the message retains that distinction and never offers an autofix.
        If OperationText = "multiply" AndAlso (NumericPolicyNegativeUnit(LeftRow) OrElse _
           NumericPolicyNegativeUnit(RightRow)) Then Findings Or= 512
        If OperationText = "divide" AndAlso NumericPolicyZero(LeftRow) AndAlso NumericPolicyZero(RightRow) Then Findings Or= 128
        Return Findings
    End If
    If OperationText = "integer-divide" Then Findings Or= 8
    If OperationText = "integer-divide" OrElse OperationText = "modulo" Then Findings Or= 1024
    If LeftType.IsFloating OrElse RightType.IsFloating Then
        If OperationText = "integer-divide" Then Findings Or= 4096
        Return Findings
    End If
    Dim As ULongInt LeftMagnitude, RightMagnitude
    Dim As Integer LeftNegative, RightNegative
    Dim As Integer LeftKnown = NumericSemanticInteger(LeftRow, LeftMagnitude, LeftNegative)
    Dim As Integer RightKnown = NumericSemanticInteger(RightRow, RightMagnitude, RightNegative)
    Dim As Integer LeftZero = (LeftKnown AndAlso LeftMagnitude = 0)
    Dim As Integer RightZero = (RightKnown AndAlso RightMagnitude = 0)
    Dim As Integer LeftOne = (LeftKnown AndAlso LeftNegative = 0 AndAlso LeftMagnitude = 1)
    Dim As Integer RightOne = (RightKnown AndAlso RightNegative = 0 AndAlso RightMagnitude = 1)
    Select Case OperationText
    Case "add", "or", "xor"
        If LeftZero OrElse RightZero Then Findings Or= 16
    Case "subtract", "shift-left", "shift-right"
        If RightZero Then Findings Or= 16
    Case "multiply"
        If LeftOne OrElse RightOne Then Findings Or= 16
        If LeftZero OrElse RightZero Then Findings Or= 64
        If ResultType.IsSigned AndAlso ((LeftKnown AndAlso LeftNegative AndAlso LeftMagnitude = 1) OrElse _
           (RightKnown AndAlso RightNegative AndAlso RightMagnitude = 1)) Then Findings Or= 512
    Case "and"
        If LeftZero OrElse RightZero Then Findings Or= 64
    Case "integer-divide"
        If RightOne Then Findings Or= 16
    Case "modulo"
        If RightOne Then
            Findings Or= 256
        ElseIf RightKnown AndAlso RightNegative AndAlso RightMagnitude = 1 AndAlso _
           LeftType.IsSigned AndAlso ResultType.IsSigned Then
            Findings Or= 256
            ' A narrower signed input cannot reach the selected result's minimum.
            If LeftType.BitWidth >= ResultType.BitWidth AndAlso (LeftKnown = 0 OrElse _
               (LeftNegative AndAlso LeftMagnitude = (1ull Shl (ResultType.BitWidth - 1)))) Then Findings Or= 2048
        End If
    End Select
    Return Findings
End Function

Function NumericPolicyCapabilities(ByRef RootPath As String) As Integer
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "parsed-expression-origins"), 3) <> "available" Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: parsed numeric expression origins are unavailable for " + RootPath
            Return 0
        End If
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "parsed-macro-expressions"), 3) <> "available" Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: parsed macro expressions are unavailable for " + RootPath
            Return 0
        End If
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "parsed-compound-operators"), 3) <> "available" Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: parsed compound operators are unavailable for " + RootPath
            Return 0
        End If
    Next ModuleOrdinal
    Return -1
End Function

Function NumericPolicyOriginalSite(ByVal ExpressionRow As LongInt, ByRef Site As NumericPolicyFindingSite, _
    ByVal AtOperator As Integer = -1) As Integer
    Dim As String IdentityText = Schema27Value(ExpressionRow, 1)
    ' The written operator can have a logical filename after #line. LOC uses
    ' decoded physical positions, including continuations and macro calls.
    Dim As String RoleText = IIf(AtOperator, "operator", "range")
    Dim As LongInt LocationRow = Schema27Find("LOC", "expression", IdentityText, RoleText)
    If LocationRow = 0 AndAlso AtOperator Then
        ' A macro-owned operator has no editable token at the call site. Its
        ' range anchors that invocation. A missing physical operator is not
        ' permission to substitute the expression's start column.
        If Schema27Find("MR", "expression", IdentityText, "operator") = 0 Then Return 0
        LocationRow = Schema27Find("LOC", "expression", IdentityText, "range")
    End If
    Dim As String StateText = Schema27Value(LocationRow, 11)
    If StateText <> "physical" AndAlso StateText <> "mapped" Then Return 0
    Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
    Dim As LongInt LineValue = Schema27Number(LocationRow, 5)
    Dim As LongInt ColumnValue = Schema27Number(LocationRow, 6)
    If FileRow = 0 OrElse LineValue < 1 OrElse LineValue > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
       ColumnValue < 0 OrElse ColumnValue >= CONSTRUCT_METRIC_POSITION_LIMIT Then Return 0
    Site.Path = Schema27Value(FileRow, 2)
    Site.LineNumber = CInt(LineValue): Site.ColumnNumber = CInt(ColumnValue + 1)
    Return -1
End Function

Sub NumericPolicyReport(ByVal ExpressionId As LongInt, ByRef RuleId As String, ByRef MessageText As String, _
    SiteSlots() As LongInt, Sites() As NumericPolicyFindingSite)
    If RuleIsEnabled(RuleId, "num") = 0 Then Exit Sub
    Dim As LongInt Slot = SiteSlots(ExpressionId)
    If Slot > 0 Then ConstantReportAt Sites(Slot).Path, Sites(Slot).LineNumber, Sites(Slot).ColumnNumber, _
        RuleId, MessageText, "num"
End Sub

Sub NumericPolicyPublish(ByRef RootPath As String, Findings() As Integer, _
    SiteSlots() As LongInt, Sites() As NumericPolicyFindingSite)
    For ExpressionId As LongInt = 1 To UBound(Findings)
        If SelectedRuleCount = 0 Then Findings(ExpressionId) And= (64 Or 256 Or 2048 Or 4096)
        If Findings(ExpressionId) = 0 Then Continue For
        Dim As LongInt ExpressionRow = Schema27Find("E", LTrim(Str(ExpressionId)))
        If Findings(ExpressionId) And 1 Then NumericPolicyReport ExpressionId, "FBL-NUM-015", "selected Mod operation uses opposite-sign constants or an unknown signed operand; verify remainder conventions when porting. Evaluation and conversions are retained.", SiteSlots(), Sites()
        If Findings(ExpressionId) And 8 Then NumericPolicyReport ExpressionId, "FBL-NUM-027", "compiler-selected integer division discards fractional results.", SiteSlots(), Sites()
        If Findings(ExpressionId) And 32 Then
            Dim As String MessageText = "integer arithmetic is widened after its narrower result is computed; widen an operand when wider arithmetic is intended."
            If Findings(ExpressionId) And NUMERIC_POLICY_PORTABLE_WIDENING Then _
                MessageText = "the calculation uses a target-dependent integer intermediate before conversion to fixed wider storage; widen an operand when that wider arithmetic is intended."
            If Findings(ExpressionId) And NUMERIC_POLICY_IMPLICIT_WIDENING Then
                If (Findings(ExpressionId) And NUMERIC_POLICY_PORTABLE_WIDENING) = 0 Then _
                    MessageText = "integer arithmetic is computed before its implicit wider conversion; widen an operand when wider arithmetic is intended."
            End If
            NumericPolicyReport ExpressionId, "FBL-NUM-030", MessageText, SiteSlots(), Sites()
        End If
        If Findings(ExpressionId) And 128 Then NumericPolicyReport ExpressionId, "FBL-NUM-032", "compiler-valued floating zero divided by zero constructs NaN.", SiteSlots(), Sites()
        If Findings(ExpressionId) And 512 Then NumericPolicyReport ExpressionId, "FBL-NUM-036", "compiler-selected multiplication uses -1; consider unary negation with the same result type and one operand evaluation. For floating operands, retain multiplication if exception state or NaN representation is intentional.", SiteSlots(), Sites()
        If Findings(ExpressionId) And 1024 Then NumericPolicyReport ExpressionId, "FBL-NUM-039", "selected policy forbids built-in integer division and remainder; audit timing requirements separately.", SiteSlots(), Sites()
        If Findings(ExpressionId) And 4096 Then NumericSemanticReport RootPath, ExpressionRow, -1, "FBL-NUM-017", "compiler-selected integer division converts a floating operand to integer before dividing; use `/` if fractional arithmetic is intended."
    Next ExpressionId
End Sub

Sub RunNumericPolicyChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse NumericPolicyRulesEnabled() = 0 Then Exit Sub
    If SelectedRuleCount = 0 AndAlso RuleIsEnabled("FBL-NUM-031", "num") = 0 AndAlso _
       RuleIsEnabled("FBL-NUM-033", "num") = 0 AndAlso RuleIsEnabled("FBL-NUM-017", "num") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 Then
        If SelectedRuleCount > 0 AndAlso (RuleIsEnabled("FBL-NUM-015", "num") OrElse _
           RuleIsEnabled("FBL-NUM-027", "num") OrElse _
           RuleIsEnabled("FBL-NUM-032", "num") OrElse RuleIsEnabled("FBL-NUM-036", "num") OrElse _
           RuleIsEnabled("FBL-NUM-039", "num")) Then _
            RecordAnalysisFailure "fb-linter: selected numeric policy requires complete current compiler operands for " + RootPath
        Exit Sub
    End If
    If NumericPolicyCapabilities(RootPath) = 0 Then Exit Sub
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-NUM-015", "num") Then
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "selected-numeric-operands"), 3) <> "available" Then
                RecordAnalysisFailure "fb-linter: selected Mod operands are unavailable for " + RootPath
                Exit Sub
            End If
        Next ModuleOrdinal
    End If
    Dim As LongInt WorkLeft = NUMERIC_SEMANTIC_WORK_LIMIT
    Dim As LongInt MaxExpressionId, OriginHeads(), NextOrigins()
    Dim As UByte Unevaluated()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    Dim As Integer CheckWidening = (SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-NUM-030", "num"))
    Dim As NumericWideningWidth WideningMemo()
    Dim As UByte WideningTargets()
    ReDim WideningMemo(0 To 0): ReDim WideningTargets(0 To 0)
    If CheckWidening Then
        Dim As String Required(0 To 2) = {"selected-numeric-operands", "source-assignment-targets", "source-assignment-inputs"}
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            For Feature As Integer = 0 To UBound(Required)
                If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), Required(Feature)), 3) <> "available" Then
                    RecordAnalysisFailure "fb-linter: late widening requires " + Required(Feature) + " for " + RootPath
                    Exit Sub
                End If
            Next Feature
            If Options.CheckImplicitWideningCasts AndAlso NumericConversionInputsAvailable(ModuleOrdinal) = 0 Then
                RecordAnalysisFailure "fb-linter: implicit late widening requires source-numeric-conversions for " + RootPath
                Exit Sub
            End If
        Next ModuleOrdinal
        Dim As LongInt MemoLimit = NUMERIC_WIDENING_MEMO_BYTES \ Sizeof(NumericWideningWidth) - 1
        If MaxExpressionId < MemoLimit Then MemoLimit = MaxExpressionId
        ReDim WideningMemo(0 To MemoLimit): ReDim WideningTargets(0 To MaxExpressionId)
        If NumericWideningFieldTargets(WideningTargets(), OriginHeads(), NextOrigins(), WorkLeft) = 0 Then
            RecordAnalysisFailure "fb-linter: late widening field destinations are incomplete or exceed their work budget for " + RootPath
            Exit Sub
        End If
    End If
    Dim As Integer Findings()
    ReDim Findings(0 To MaxExpressionId)
    Dim As UByte ModuloQuietSites()
    ReDim ModuloQuietSites(0 To MaxExpressionId)
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-NUM-015", "num") AndAlso _
       Options.AllowModuloComparisonToZero Then NumericModuloZeroComparisons ModuloQuietSites(), WorkLeft
    Dim As LongInt RowIndex = Schema27First("EX")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As LongInt ExpressionId = Schema27Number(RowIndex, 1)
        If Unevaluated(ExpressionId) = 0 Then
            If CheckWidening Then
                ' Parser operands usually precede their parents. Warm the bounded
                ' memo during this one EX visit rather than rewalking each cast.
                Dim As NumericWideningWidth IgnoredWidth
                NumericWideningWidthFor Schema27Find("E", LTrim(Str(ExpressionId))), IgnoredWidth, _
                    WideningMemo(), OriginHeads(), NextOrigins(), WorkLeft
            End If
            Findings(ExpressionId) Or= NumericPolicyOperation(RowIndex, WorkLeft, _
                WideningMemo(), WideningTargets(), OriginHeads(), NextOrigins())
            If ModuloQuietSites(ExpressionId) Then Findings(ExpressionId) And= Not 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If CheckWidening AndAlso Options.CheckImplicitWideningCasts Then
        RowIndex = Schema27First("K")
        Do While RowIndex > 0 AndAlso WorkLeft >= 0
            WorkLeft -= 1
            If Schema27Value(RowIndex, 3) = "numeric-conversion-input" Then
                Dim As String Payload = Schema27Value(RowIndex, 4)
                If FblintTsvField(Payload, 2) = "0" Then
                    Dim As LongInt OriginalId = ValLng(FblintTsvField(Payload, 0))
                    Dim As LongInt InputRow = ExpressionProvenanceOriginal( _
                        Schema27Find("E", LTrim(Str(OriginalId))), OriginHeads(), NextOrigins(), WorkLeft)
                    Dim As LongInt ActualRow = Schema27Find("E", Schema27Value(RowIndex, 2))
                    Dim As LongInt InputId = Schema27Number(InputRow, 1)
                    ' A later carrier can retain an older parser identity. It
                    ' cannot make that old calculation the current input type.
                    If InputId > 0 AndAlso Unevaluated(OriginalId) = 0 AndAlso Unevaluated(InputId) = 0 AndAlso _
                       Schema27Value(InputRow, 12) = Schema27Value(ActualRow, 12) AndAlso _
                       Schema27Value(InputRow, 14) = Schema27Value(ActualRow, 14) Then
                        Dim As Integer Widening = NumericWideningCalculation(InputRow, ValLng(FblintTsvField(Payload, 1)), _
                            WideningTargets(InputId), WideningMemo(), OriginHeads(), NextOrigins(), WorkLeft)
                        If Widening Then Findings(InputId) Or= 32 Or NUMERIC_POLICY_IMPLICIT_WIDENING
                        If Widening = 2 Then Findings(InputId) Or= NUMERIC_POLICY_PORTABLE_WIDENING
                    End If
                End If
            End If
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
    End If
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: numeric policy work budget exceeded for " + RootPath: Exit Sub
    Dim As Integer SiteMask
    If SelectedRuleCount > 0 Then
        If RuleIsEnabled("FBL-NUM-015", "num") Then SiteMask Or= 1
        If RuleIsEnabled("FBL-NUM-027", "num") Then SiteMask Or= 8
        If RuleIsEnabled("FBL-NUM-030", "num") Then SiteMask Or= 32
        If RuleIsEnabled("FBL-NUM-032", "num") Then SiteMask Or= 128
        If RuleIsEnabled("FBL-NUM-036", "num") Then SiteMask Or= 512
        If RuleIsEnabled("FBL-NUM-039", "num") Then SiteMask Or= 1024
    End If
    Dim As LongInt SiteSlots(), SiteCount
    Dim Sites() As NumericPolicyFindingSite
    ReDim SiteSlots(0 To MaxExpressionId)
    ReDim Sites(0 To 31)
    For ExpressionId As LongInt = 1 To MaxExpressionId
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        If (Findings(ExpressionId) And SiteMask) = 0 Then Continue For
        SiteCount += 1
        If SiteCount > UBound(Sites) Then ReDim Preserve Sites(0 To (UBound(Sites) + 1) * 2)
        Dim As Integer AtOperator = ((Findings(ExpressionId) And NUMERIC_POLICY_IMPLICIT_WIDENING) = 0)
        If NumericPolicyOriginalSite(Schema27Find("E", LTrim(Str(ExpressionId))), Sites(SiteCount), AtOperator) = 0 Then
            RecordAnalysisFailure "fb-linter: numeric policy physical origin is unavailable for " + RootPath
            Exit Sub
        End If
        SiteSlots(ExpressionId) = SiteCount
    Next ExpressionId
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: numeric policy site budget exceeded for " + RootPath: Exit Sub
    NumericPolicyPublish RootPath, Findings(), SiteSlots(), Sites()
End Sub

#EndIf
' end of fb_linter_numeric_policy_rules.bi
