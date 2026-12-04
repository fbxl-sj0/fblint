' Project: fb-linter numeric policies
' File: fb_linter_math_constants.bi
' Purpose: Review written approximations of available mathematical constants.
' Responsibilities: Typed literals, active definitions and atomic physical sites.
' This file intentionally does NOT infer intent or rewrite numeric values.
#Ifndef FB_LINTER_MATH_CONSTANTS_BI
#Define FB_LINTER_MATH_CONSTANTS_BI
#Include Once "fb_linter_math_catalog.bi"

Const MATH_CONSTANT_WORK_LIMIT As LongInt = 16000000
Const MATH_CONSTANT_SITE_LIMIT As Integer = 4096

Private Function MathConstantInputs(ByRef Fact As SemanticExpressionFact, Definitions() As LongInt, _
    Dtypes() As LongInt, Values() As ConversionFloat64, ByRef FailureText As String, ByVal Catalog As Integer = 0) As Integer
    Dim As String PropertyKey = IIf(Catalog, "visible-math-catalog-inputs", "visible-math-constant-inputs")
    Dim As LongInt LastPosition = IIf(Catalog, MATH_CATALOG_COUNT - 1, 2)
    Dim As LongInt PropertyRow = Schema27Find("K", "expression", LTrim(Str(Fact.Identity)), PropertyKey)
    If PropertyRow = 0 OrElse Schema27Rows(PropertyRow).ModuleOrdinal <> Fact.ModuleOrdinal Then
        FailureText = "mathematical constant visibility input is missing": Return 0
    End If
    Dim As String Payload, Encoded = Schema27Value(PropertyRow, 4)
    If Len(Encoded) > 1024 OrElse FblintSemanticDecodeField(Encoded, Payload) = 0 Then
        FailureText = "mathematical constant visibility payload is invalid": Return 0
    End If
    If FblintTsvFieldCount(Payload) <> 1 + (LastPosition + 1) * 3 OrElse FblintTsvField(Payload, 0) <> "1" Then
        FailureText = "mathematical constant visibility shape is invalid": Return 0
    End If
    For Position As Integer = 0 To LastPosition
        Dim As String ValueBits = FblintTsvField(Payload, 3 + Position * 3)
        If FblintParseSemanticInteger(FblintTsvField(Payload, 1 + Position * 3), Definitions(Position)) = 0 OrElse _
           FblintParseSemanticInteger(FblintTsvField(Payload, 2 + Position * 3), Dtypes(Position)) = 0 OrElse _
           Len(ValueBits) <> 16 OrElse ConversionFloatBits("0x" + ValueBits, Values(Position).Bits) = 0 Then
            FailureText = "mathematical constant visibility value is invalid": Return 0
        End If
        If Definitions(Position) = 0 Then
            If Dtypes(Position) <> 0 OrElse Values(Position).Bits <> 0 Then FailureText = "absent mathematical constant has a value": Return 0
            Continue For
        End If
        Dim As LongInt DefinitionRow = Schema27Find("MD", LTrim(Str(Definitions(Position))))
        Dim As String ExpectedName = IIf(Position = 0, "M_PI", IIf(Position = 1, "M_E", "M_TAU"))
        If Catalog Then
            Dim As ULongInt UnusedBits
            Dim As String UnusedShortest, UnusedExact
            Dim As Integer UnusedDigits
            MathCatalogEntry Position, ExpectedName, UnusedBits, UnusedShortest, UnusedExact, UnusedDigits
        End If
        If DefinitionRow = 0 OrElse Schema27Rows(DefinitionRow).ModuleOrdinal <> Fact.ModuleOrdinal OrElse _
           Schema27Value(DefinitionRow, 5) <> ExpectedName Then
            FailureText = "mathematical constant definition identity is invalid": Return 0
        End If
        If Dtypes(Position) = 0 Then
            If Values(Position).Bits <> 0 Then FailureText = "unavailable mathematical constant has a value": Return 0
            Continue For
        End If
        ' Primitive identifiers differ between compiler ABIs. The accepted
        ' module table supplies the name for this definition's datatype.
        Dim As String PrimitiveName = Schema27PrimitiveName(Dtypes(Position), Fact.ModuleOrdinal)
        If Dtypes(Position) <> (Dtypes(Position) And 31) OrElse _
           (PrimitiveName <> "single" AndAlso PrimitiveName <> "double") OrElse _
           Schema27Value(DefinitionRow, 6) <> "text" OrElse Schema27Number(DefinitionRow, 7) <> 0 OrElse Schema27Number(DefinitionRow, 9) <> 0 Then
            FailureText = "mathematical constant replacement is not a scalar floating definition": Return 0
        End If
        If PrimitiveName = "single" Then
            Dim As ConversionFloat64 Expanded
            Expanded.Value = CSng(Values(Position).Value)
            If Expanded.Bits <> Values(Position).Bits Then FailureText = "mathematical constant single value is not expanded exactly": Return 0
        End If
    Next Position
    Return -1
End Function

Private Function MathConstantMatches(ByRef Fact As SemanticExpressionFact, ByVal Expected As Double) As Integer
    Dim As ConversionFloat64 Original
    If Fact.ValueKind <> "float64-bits" OrElse ConversionFloatBits(Fact.ValueText, Original.Bits) = 0 Then Return 0
    Dim As Double LowerBound, UpperBound
    If Expected < 3.0 Then
        LowerBound = 2.71: UpperBound = 2.72
    ElseIf Expected < 4.0 Then
        LowerBound = 3.14: UpperBound = 3.15
    Else
        LowerBound = 6.28: UpperBound = 6.29
    End If
    ' These are the upstream's half-open bands. In particular the coarse
    ' rounded value 2.72 is deliberately excluded despite rounding from e.
    If Original.Value < LowerBound OrElse Original.Value >= UpperBound Then Return 0
    ' Ruff tests decimal places 2 through 15 with a binary64 epsilon.
    ' Compare in the original literal's native precision, including Single.
    Dim As Double Scale = 100.0
    For Digits As Integer = 2 To 15
        For Rounded As Integer = 0 To 1
            Dim As Double Candidate = Int(Expected * Scale + IIf(Rounded, 0.5, 0.0)) / Scale
            If Fact.Primitive = "single" Then Candidate = CSng(Candidate)
            If Abs(Candidate - Original.Value) < 2.2204460492503131E-16 Then Return -1
        Next Rounded
        Scale *= 10.0
    Next Digits
    Return 0
End Function

Private Function MathConstantChoice(ByRef Fact As SemanticExpressionFact, Definitions() As LongInt, Dtypes() As LongInt, _
    Values() As ConversionFloat64) As String
    Dim As ConversionFloat64 Canonical(0 To 2)
    Canonical(0).Bits = &H400921FB54442D18ULL
    Canonical(1).Bits = &H4005BF0A8B145769ULL
    Canonical(2).Bits = &H401921FB54442D18ULL
    For Position As Integer = 0 To 2
        If MathConstantMatches(Fact, Canonical(Position).Value) = 0 Then Continue For
        For Attempt As Integer = 0 To IIf(Position = 2, 1, 0)
            Dim As Integer Chosen = Position
            Dim As String Spelling = IIf(Position = 0, "M_PI", IIf(Position = 1, "M_E", "M_TAU"))
            If Attempt = 1 Then Chosen = 0: Spelling = "(2 * M_PI)"
            If Definitions(Chosen) = 0 OrElse Dtypes(Chosen) = 0 Then Continue For
            ' An available lower-precision replacement cannot supply a Double
            ' constant. A Double macro can be explicitly selected as Single.
            Dim As String ReplacementPrimitive = Schema27PrimitiveName(Dtypes(Chosen), Fact.ModuleOrdinal)
            If Fact.Primitive = "double" AndAlso ReplacementPrimitive <> "double" Then Continue For
            Dim As ConversionFloat64 Expected = Canonical(Chosen)
            If ReplacementPrimitive = "single" Then Expected.Value = CSng(Expected.Value)
            If Expected.Bits <> Values(Chosen).Bits Then Continue For
            If Fact.Primitive = "single" AndAlso ReplacementPrimitive = "double" Then Spelling = "CSng(" + Spelling + ")"
            Return Spelling
        Next Attempt
    Next Position
    Return ""
End Function

Sub RunMathConstantChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled("FBL-NUM-062", "num") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: mathematical constants require complete compiler inputs for " + RootPath: Exit Sub
    End If
    Dim As String Required(0 To 5) = {"original-float-width-inputs", "visible-math-catalog-inputs", "visible-math-constant-inputs", "typed-source-expressions", "parsed-numeric-literals", "macro-expansions"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Position As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Position)) = 0 Then
                RecordAnalysisFailure "fb-linter: mathematical constants require " + Required(Position) + " for " + RootPath: Exit Sub
            End If
        Next Position
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = MATH_CONSTANT_WORK_LIMIT, ByteCount, SiteCount
    Dim As String FailureText, Bytes(0 To FORMAL_SPAN_FILE_LIMIT), Messages(0 To MATH_CONSTANT_SITE_LIMIT - 1)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    Dim As FormalSpanFinding Sites(0 To MATH_CONSTANT_SITE_LIMIT - 1)
    Dim As LongInt Counts(0 To Schema27Count("M")), Observed(0 To Schema27Count("M")), CatalogObserved(0 To Schema27Count("M"))
    Dim As LongInt CheckRow = Schema27First("K")
    Do While CheckRow > 0 AndAlso Len(FailureText) = 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As String KeyText = Schema27Value(CheckRow, 3)
        Dim As LongInt ModuleOrdinal = Schema27Rows(CheckRow).ModuleOrdinal
        If Left(KeyText, Len("visible-math-constant-count:")) = "visible-math-constant-count:" Then
            Dim As LongInt CountValue
            If Schema27Value(CheckRow, 1) <> "symbol" OrElse ModuleOrdinal < 1 OrElse ModuleOrdinal > UBound(Counts) OrElse _
               KeyText <> "visible-math-constant-count:" + LTrim(Str(ModuleOrdinal)) OrElse Counts(ModuleOrdinal) <> 0 OrElse _
               FblintParseSemanticInteger(Schema27Value(CheckRow, 4), CountValue) = 0 OrElse CountValue > 1000000 Then
                FailureText = "mathematical constant closure count is invalid": Exit Do
            End If
            Counts(ModuleOrdinal) = CountValue + 1
        ElseIf KeyText = "visible-math-constant-inputs" OrElse KeyText = "visible-math-catalog-inputs" Then
            Dim As SemanticExpressionFact InputFact
            If Schema27Value(CheckRow, 1) <> "expression" OrElse _
               SemanticExpressionRead(Schema27Number(CheckRow, 2), InputFact) = 0 Then
                FailureText = "mathematical constant observation owner is invalid": Exit Do
            End If
            If Schema27Value(Schema27Find("K", "expression", LTrim(Str(InputFact.Identity)), "numeric-literal-kind"), 4) <> "float" OrElse _
               InputFact.ModuleOrdinal <> ModuleOrdinal Then
                FailureText = "mathematical constant observation has no original floating literal": Exit Do
            End If
            If KeyText = "visible-math-constant-inputs" Then
                Observed(ModuleOrdinal) += 1
            Else
                CatalogObserved(ModuleOrdinal) += 1
            End If
        End If
        CheckRow = Schema27Rows(CheckRow).NextTag
    Loop
    For ModuleOrdinal As LongInt = 1 To UBound(Counts)
        If Counts(ModuleOrdinal) = 0 OrElse Counts(ModuleOrdinal) - 1 <> Observed(ModuleOrdinal) OrElse CatalogObserved(ModuleOrdinal) <> Observed(ModuleOrdinal) Then _
            FailureText = "mathematical constant observation closure is incomplete"
    Next ModuleOrdinal
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If DeniedVerifySources(Bytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: mathematical constant sources are incomplete: " + FailureText: Exit Sub
    End If
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "expression" AndAlso Schema27Value(RowIndex, 3) = "numeric-literal-kind" AndAlso Schema27Value(RowIndex, 4) = "float" Then
            Dim As SemanticExpressionFact Fact
            If SemanticExpressionRead(Schema27Number(RowIndex, 2), Fact) = 0 Then FailureText = "mathematical constant literal type is unavailable": Exit Do
            Dim As LongInt Definitions(0 To 2), Dtypes(0 To 2)
            Dim As ConversionFloat64 Values(0 To 2)
            If MathConstantInputs(Fact, Definitions(), Dtypes(), Values(), FailureText) = 0 Then Exit Do
            Dim As LongInt CatalogDefinitions(0 To MATH_CATALOG_COUNT - 1), CatalogDtypes(0 To MATH_CATALOG_COUNT - 1)
            Dim As ConversionFloat64 CatalogValues(0 To MATH_CATALOG_COUNT - 1)
            If MathConstantInputs(Fact, CatalogDefinitions(), CatalogDtypes(), CatalogValues(), FailureText, -1) = 0 Then Exit Do
            For Previous As Integer = 0 To 2
                Dim As Integer CatalogSlot = IIf(Previous = 0, 16, IIf(Previous = 1, 0, 18))
                If Definitions(Previous) <> CatalogDefinitions(CatalogSlot) OrElse Dtypes(Previous) <> CatalogDtypes(CatalogSlot) OrElse Values(Previous).Bits <> CatalogValues(CatalogSlot).Bits Then
                    FailureText = "mathematical catalogue disagrees with its shared constant snapshot": Exit For
                End If
            Next Previous
            If Len(FailureText) Then Exit Do
            Dim As String Choice = MathConstantChoice(Fact, Definitions(), Dtypes(), Values())
            If Len(Choice) = 0 Then Choice = MathCatalogChoice(Fact, CatalogDefinitions(), CatalogDtypes(), CatalogValues(), FailureText)
            If Len(FailureText) Then Exit Do
            If Len(Choice) Then
                Dim As SemanticExpressionOrigin Origin
                If SemanticExpressionGetOrigin(Fact, Origin, WorkLeft) = 0 Then FailureText = "mathematical constant origin is unavailable": Exit Do
                ' Checked LOC ranges preserve physical tokens under #line.
                ' Expanded macros may already be the named constant and do
                ' not acquire literal advice at the invocation's name.
                If Origin.HasPhysicalRange AndAlso Origin.MacroRow = 0 Then
                    If SiteCount >= MATH_CONSTANT_SITE_LIMIT Then FailureText = "mathematical constant site limit exceeded": Exit Do
                    Dim As String AnchorText
                    If UnusedRoundingLocation(Origin.LocationRow, Sites(SiteCount), AnchorText, Bytes(), Files(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                    Messages(SiteCount) = "Floating literal resembles a mathematical constant. Review the available " + Choice + _
                        " in the selected " + Fact.Primitive + " domain. Replacing a rounded or truncated value can change results; preserve the intended precision. No automatic rewrite."
                    SiteCount += 1
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "mathematical constant traversal budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Position As LongInt = 0 To SiteCount - 1
        ConstantReportAt Sites(Position).Path, Sites(Position).LineNumber, Sites(Position).ColumnNumber, "FBL-NUM-062", Messages(Position), "num"
    Next Position
End Sub

#EndIf
' end of fb_linter_math_constants.bi
