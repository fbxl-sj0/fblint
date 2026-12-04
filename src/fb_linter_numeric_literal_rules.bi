' Project: fb-linter
' File: fb_linter_numeric_literal_rules.bi
' Purpose: Review compiler-recognized literals without reparsing source lines.
' Responsibilities: Direct comparison values and decimal mask spellings.
' This file intentionally does NOT treat named or computed constants as literals.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_NUMERIC_LITERAL_RULES_BI
#Define FB_LINTER_NUMERIC_LITERAL_RULES_BI
#Include Once "fb_linter_numeric_decimal.bi"

Function NumericLiteralOrigin(ByVal ExpressionRow As LongInt, OriginHeads() As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    Dim As Integer Depth
    Do While ExpressionRow > 0
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > NUMERIC_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
        Dim As String IdentityText = Schema27Value(ExpressionRow, 1)
        If Schema27Find("K", "expression", IdentityText, "numeric-literal-kind") > 0 Then Return ExpressionRow
        Dim As LongInt OperandRow = Schema27Find("EX", IdentityText)
        If OperandRow > 0 Then
            Dim As String KindText = Schema27Value(OperandRow, 2)
            If KindText <> "group" AndAlso (KindText <> "unary" OrElse Schema27Value(OperandRow, 3) <> "negate") Then Return 0
            ExpressionRow = Schema27Find("E", Schema27Value(OperandRow, 4))
        Else
            Dim As LongInt PredecessorRow = OriginHeads(Schema27Number(ExpressionRow, 1))
            ExpressionRow = Schema27Find("E", Schema27Value(PredecessorRow, 4))
        End If
    Loop
    Return 0
End Function

Function NumericLiteralProperty(ByVal ExpressionRow As LongInt, ByRef KeyText As String) As String
    Return Schema27Value(Schema27Find("K", "expression", Schema27Value(ExpressionRow, 1), KeyText), 4)
End Function

' -------------------------------------------------------------------------
' Decimal mask literals, separate from magic-number and float-loss policy
' -------------------------------------------------------------------------

Function NumericMaskNamedConstant(ByVal ExpressionRow As LongInt, ByRef WorkLeft As LongInt) As Integer
    ' CONST AST nodes do not retain their symbol pointer. Accepted B records
    ' identify a named constant by its compiler-owned exact expression extent.
    ' Scan only otherwise unclassified leaves, with a shared work bound. No
    ' global index is mutated while ordered source-rule workers are running.
    Dim As LongInt RowIndex = Schema27First("B")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Rows(RowIndex).ModuleOrdinal = Schema27Rows(ExpressionRow).ModuleOrdinal AndAlso _
           Schema27Value(RowIndex, 2) = "reference" AndAlso _
           Schema27Value(RowIndex, 4) = Schema27Value(ExpressionRow, 3) AndAlso _
           Schema27Number(RowIndex, 5) = Schema27Number(ExpressionRow, 4) AndAlso _
           Schema27Number(RowIndex, 6) = Schema27Number(ExpressionRow, 5) AndAlso _
           Schema27Number(RowIndex, 7) = Schema27Number(ExpressionRow, 6) AndAlso _
           Schema27Number(RowIndex, 8) = Schema27Number(ExpressionRow, 7) Then
            Dim As LongInt SymbolRow = Schema27Find("S", Schema27Value(RowIndex, 1))
            If Schema27Number(SymbolRow, 3) = FBLINT_SEMANTIC_SYMBOL_CLASS_CONST Then Return -1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return 0
End Function

Function NumericMaskLiteralOrigin(ByVal ExpressionRow As LongInt, OriginHeads() As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    Dim As Integer Depth
    Do While ExpressionRow > 0
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > NUMERIC_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
        Dim As String IdentityText = Schema27Value(ExpressionRow, 1)
        If Schema27Value(ExpressionRow, 11) = "overloaded" OrElse _
           Schema27Find("MR", "expression", IdentityText, "start") > 0 Then Return 0
        If Schema27Find("K", "expression", IdentityText, "numeric-literal-kind") > 0 Then Return ExpressionRow
        Dim As LongInt OperandRow = Schema27Find("EX", IdentityText)
        If OperandRow > 0 Then
            Select Case Schema27Value(OperandRow, 2)
            Case "group", "cast"
            Case "unary"
                Select Case Schema27Value(OperandRow, 3)
                Case "negate", "not", "unary-plus"
                Case Else: Return 0
                End Select
            Case Else: Return 0
            End Select
            ExpressionRow = Schema27Find("E", Schema27Value(OperandRow, 4))
        Else
            ' Precedence observations retain a literal leaf. Do not cross an
            ' actual operation, named constant or call to invent one.
            If Len(Schema27Value(ExpressionRow, 10)) > 0 Then Return 0
            Dim As LongInt PredecessorRow = OriginHeads(Schema27Number(ExpressionRow, 1))
            If PredecessorRow = 0 AndAlso Schema27Number(ExpressionRow, 2) <> 0 AndAlso _
               Schema27Number(ExpressionRow, 8) = FBLINT_SEMANTIC_NODE_CLASS_CONST AndAlso _
               Schema27Number(ExpressionRow, 13) = 0 Then
                Dim As ConversionNumericType LiteralType
                ' A physical primitive CONST leaf without a symbol or an
                ' original operation is a parser literal. With available
                ' literal coverage, losing its entire K group is incomplete
                ' evidence, not a newly invented named-constant exemption.
                If NumericSemanticExpressionType(ExpressionRow, LiteralType) AndAlso _
                   NumericMaskNamedConstant(ExpressionRow, WorkLeft) = 0 Then WorkLeft = -1
            End If
            ExpressionRow = Schema27Find("E", Schema27Value(PredecessorRow, 4))
        End If
    Loop
    Return 0
End Function

Function NumericMaskLiteralMagnitude(ByVal LiteralRow As LongInt, ByRef Magnitude As ULongInt) As Integer
    If NumericLiteralProperty(LiteralRow, "numeric-literal-text-complete") <> "1" Then Return 0
    Dim As Integer NegativeText, NegativeValue
    Dim As ULongInt StoredMagnitude
    ' This is the compiler's canonical integer token payload, not a source
    ' line approximation. Typed decimal literals can store a signed bit
    ' pattern, but the spelling exemption concerns the original magnitude.
    If ConversionIntegerMagnitude(NumericLiteralProperty(LiteralRow, "numeric-literal-text"), _
       Magnitude, NegativeText) = 0 OrElse NegativeText Then Return 0
    If NumericSemanticInteger(LiteralRow, StoredMagnitude, NegativeValue) = 0 Then Return 0
    Dim As ConversionNumericType LiteralType
    If NumericSemanticExpressionType(LiteralRow, LiteralType) = 0 OrElse LiteralType.IsFloating Then Return 0
    Dim As ULongInt StoredBits = StoredMagnitude
    If NegativeValue Then StoredBits = Not(StoredMagnitude - 1)
    Dim As ULongInt WidthMask = NumericRangeMask(LiteralType.BitWidth)
    Return ((StoredBits And WidthMask) = (Magnitude And WidthMask))
End Function

Sub NumericMaskOperation(ByVal OperandRow As LongInt, OriginHeads() As LongInt, Findings() As UByte, _
    ByRef WorkLeft As LongInt)
    Dim As String IdentityText = Schema27Value(OperandRow, 1)
    If Schema27Find("MR", "expression", IdentityText, "operator") > 0 Then Exit Sub
    Dim As ConversionNumericType ResultType
    If NumericSemanticExpressionType(Schema27Find("E", IdentityText), ResultType) = 0 OrElse _
       ResultType.IsFloating Then Exit Sub
    For OperandField As Integer = 4 To 5
        Dim As LongInt LiteralRow = NumericMaskLiteralOrigin( _
            Schema27Find("E", Schema27Value(OperandRow, OperandField)), OriginHeads(), WorkLeft)
        If LiteralRow = 0 OrElse NumericLiteralProperty(LiteralRow, "numeric-literal-kind") <> "integer" OrElse _
           NumericLiteralProperty(LiteralRow, "numeric-literal-base") <> "decimal" Then Continue For
        Dim As ULongInt Magnitude
        If NumericMaskLiteralMagnitude(LiteralRow, Magnitude) = 0 Then WorkLeft = -1: Exit Sub
        If Magnitude <= 9 Then Continue For
        If (Magnitude And (Magnitude - 1)) = 0 Then Continue For
        ' The original Rust payload is u128. Our largest literal magnitude is
        ' 2^64-1, also an all-ones mask; guard it before computing value+1.
        If Magnitude = &HFFFFFFFFFFFFFFFFull Then Continue For
        Dim As ULongInt NextMagnitude = Magnitude + 1
        If (NextMagnitude And (NextMagnitude - 1)) = 0 Then Continue For
        Findings(Schema27Number(LiteralRow, 1)) Or= 4
    Next OperandField
End Sub

Function NumericMaskLiteralSite(ByVal ExpressionRow As LongInt, ByRef Site As NumericPolicyFindingSite) As Integer
    Dim As LongInt LocationRow = Schema27Find("LOC", "expression", Schema27Value(ExpressionRow, 1), "range")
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

Sub NumericLiteralOperation(ByVal OperandRow As LongInt, OriginHeads() As LongInt, Findings() As UByte, _
    ByRef WorkLeft As LongInt)
    If Schema27Value(OperandRow, 2) <> "binary" Then Exit Sub
    Dim As LongInt ExpressionId = Schema27Number(OperandRow, 1)
    Dim As LongInt ExpressionRow = Schema27Find("E", LTrim(Str(ExpressionId)))
    If Schema27Value(ExpressionRow, 11) = "overloaded" Then Exit Sub
    Dim As String OperationText = Schema27Value(OperandRow, 3)
    Dim As Integer IsComparison = NumericComparisonOperator(OperationText)
    Dim As Integer IsMask = (OperationText = "and" OrElse OperationText = "or" OrElse OperationText = "xor")
    If IsMask AndAlso SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-NUM-029", "num") Then _
        NumericMaskOperation OperandRow, OriginHeads(), Findings(), WorkLeft

End Sub

Sub RunNumericLiteralChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 Then Exit Sub
    If SelectedRuleCount = 0 OrElse RuleIsEnabled("FBL-NUM-029", "num") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 Then
        If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-NUM-029", "num") Then _
            RecordAnalysisFailure "fb-linter: selected decimal-mask review requires complete current compiler operands for " + RootPath
        Exit Sub
    End If
    If NumericPolicyCapabilities(RootPath) = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "parsed-numeric-literals"), 3) <> "available" Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: parsed numeric literals are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = NUMERIC_SEMANTIC_WORK_LIMIT
    Dim As LongInt MaxExpressionId, OriginHeads(), NextOrigins()
    Dim As UByte Unevaluated(), Findings()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    ReDim Findings(0 To MaxExpressionId)
    Dim As LongInt RowIndex = Schema27First("EX")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Unevaluated(Schema27Number(RowIndex, 1)) = 0 Then NumericLiteralOperation RowIndex, OriginHeads(), Findings(), WorkLeft
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: numeric literal work budget exceeded for " + RootPath: Exit Sub
    Dim As LongInt SiteSlots(), SiteCount
    Dim Sites() As NumericPolicyFindingSite
    ReDim SiteSlots(0 To MaxExpressionId)
    ReDim Sites(0 To 31)
    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-NUM-029", "num") Then
        For ExpressionId As LongInt = 1 To MaxExpressionId
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit For
            If (Findings(ExpressionId) And 4) = 0 Then Continue For
            SiteCount += 1
            If SiteCount > UBound(Sites) Then ReDim Preserve Sites(0 To (UBound(Sites) + 1) * 2)
            If NumericMaskLiteralSite(Schema27Find("E", LTrim(Str(ExpressionId))), Sites(SiteCount)) = 0 Then
                RecordAnalysisFailure "fb-linter: decimal-mask physical literal origin is unavailable for " + RootPath
                Exit Sub
            End If
            SiteSlots(ExpressionId) = SiteCount
        Next ExpressionId
    End If
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: decimal-mask site budget exceeded for " + RootPath: Exit Sub
    For ExpressionId As LongInt = 1 To MaxExpressionId
        If Findings(ExpressionId) = 0 Then Continue For
        Dim As LongInt ExpressionRow = Schema27Find("E", LTrim(Str(ExpressionId)))
        If Findings(ExpressionId) And 4 Then NumericPolicyReport ExpressionId, "FBL-NUM-029", "decimal integer literal above nine is used in a built-in bitwise operation; consider a radix spelling that shows its bits.", SiteSlots(), Sites()
    Next ExpressionId
End Sub

#EndIf
' end of fb_linter_numeric_literal_rules.bi
