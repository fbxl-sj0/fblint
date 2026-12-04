' Project: fb-linter mathematical constant policies
' File: fb_linter_math_catalog.bi
' Purpose: Apply Clippy's precision predicate to compiler-owned literal facts.
' Responsibilities: Numeric prefix identity and exact binary64 decimal rounding.
' This file intentionally does NOT scan source lines or invent available APIs.
#Ifndef FB_LINTER_MATH_CATALOG_BI
#Define FB_LINTER_MATH_CATALOG_BI
#Include Once "fb_linter_math_catalog_data.bi"

Private Function MathCatalogRounded(ByRef Exact As String, ByVal Places As Integer) As String
    Dim As Integer DotPosition = InStr(Exact, "."), IntegerDigits = DotPosition - 1
    If DotPosition = 0 OrElse Places < 0 OrElse Places > 1024 Then Return ""
    Dim As String Digits = Left(Exact, IntegerDigits) + Mid(Exact, DotPosition + 1)
    Dim As Integer KeptCount = IntegerDigits + Places
    If Len(Digits) <= KeptCount Then Digits += String(KeptCount + 1 - Len(Digits), "0")
    Dim As String Kept = Left(Digits, KeptCount)
    Dim As Integer NextDigit = Asc(Digits, KeptCount + 1) - Asc("0"), RoundUp
    If NextDigit > 5 Then
        RoundUp = -1
    ElseIf NextDigit = 5 Then
        ' Rust's fixed formatting rounds ties to even. Exact is the full
        ' terminating decimal expansion of the binary64 reference value.
        RoundUp = ((Asc(Kept, Len(Kept)) - Asc("0")) And 1)
        For Position As Integer = KeptCount + 2 To Len(Digits)
            If Mid(Digits, Position, 1) <> "0" Then RoundUp = -1: Exit For
        Next Position
    End If
    If RoundUp Then
        Dim As Integer Position = Len(Kept)
        Do While Position > 0 AndAlso Mid(Kept, Position, 1) = "9"
            Mid(Kept, Position, 1) = "0": Position -= 1
        Loop
        If Position = 0 Then
            Kept = "1" + Kept
        Else
            Mid(Kept, Position, 1) = Chr(Asc(Kept, Position) + 1)
        End If
    End If
    If Places = 0 Then Return Kept
    Return Left(Kept, Len(Kept) - Places) + "." + Right(Kept, Places)
End Function

Private Function MathCatalogMatches(ByRef LiteralText As String, ByVal Parsed As Double, ByRef Shortest As String, _
    ByRef Exact As String, ByVal MinimumDigits As Integer) As Integer
    If Len(LiteralText) <= MinimumDigits Then Return 0
    ' Instead of depending on a host's shortest-float formatter, enumerate
    ' prefixes of the reference's shortest decimal and compare native values.
    ' This is equivalent for a successful prefix match, including trailing zeros
    ' and over-precise source spellings that round to the same binary64 value.
    For LengthValue As Integer = MinimumDigits + 1 To Len(Shortest)
        Dim As String Prefix = Left(Shortest, LengthValue)
        Do While Len(Prefix) AndAlso Right(Prefix, 1) = "0"
            Prefix = Left(Prefix, Len(Prefix) - 1)
        Loop
        If Len(Prefix) > MinimumDigits AndAlso Right(Prefix, 1) <> "." AndAlso Val(Prefix) = Parsed Then Return -1
    Next LengthValue
    Dim As Integer DotPosition = InStr(LiteralText, "."), Places
    If DotPosition Then Places = Len(LiteralText) - DotPosition
    Dim As String Rounded = MathCatalogRounded(Exact, Places)
    If Len(Rounded) < Len(LiteralText) Then Rounded = String(Len(LiteralText) - Len(Rounded), "0") + Rounded
    Return (LiteralText = Rounded)
End Function

Private Function MathCatalogChoice(ByRef Fact As SemanticExpressionFact, Definitions() As LongInt, Dtypes() As LongInt, _
    Values() As ConversionFloat64, ByRef FailureText As String) As String
    Dim As String Identity = LTrim(Str(Fact.Identity)), LiteralText
    If Schema27Value(Schema27Find("K", "expression", Identity, "original-float-text-complete"), 4) <> "1" OrElse _
       FblintSemanticDecodeField(Schema27Value(Schema27Find("K", "expression", Identity, "original-float-text"), 4), LiteralText) = 0 OrElse Len(LiteralText) > 1024 Then
        FailureText = "mathematical catalogue needs the complete compiler literal token": Return ""
    End If
    Dim As LongInt LeadingZeros
    If FblintParseSemanticInteger(Schema27Value(Schema27Find("K", "expression", Identity, "original-float-leading-zeros"), 4), LeadingZeros) = 0 OrElse _
       LeadingZeros > 1024 OrElse LeadingZeros + Len(LiteralText) > 1024 Then
        FailureText = "mathematical catalogue literal width is unavailable": Return ""
    End If
    LiteralText = String(LeadingZeros, "0") + LiteralText
    ' FreeBASIC permits an omitted integer zero; Rust requires it.
    If Left(LiteralText, 1) = "." Then LiteralText = "0" + LiteralText
    Dim As Double Parsed = Val(LiteralText)
    For Position As Integer = 0 To MATH_CATALOG_COUNT - 1
        If Definitions(Position) = 0 OrElse Dtypes(Position) = 0 Then Continue For
        Dim As String ReplacementPrimitive = Schema27PrimitiveName(Dtypes(Position), Fact.ModuleOrdinal)
        If Fact.Primitive = "double" AndAlso ReplacementPrimitive <> "double" Then Continue For
        Dim As String MacroName, Shortest, Exact
        Dim As Integer MinimumDigits
        Dim As ConversionFloat64 Canonical
        MathCatalogEntry Position, MacroName, Canonical.Bits, Shortest, Exact, MinimumDigits
        If ReplacementPrimitive = "single" Then Canonical.Value = CSng(Canonical.Value)
        If Canonical.Bits <> Values(Position).Bits Then Continue For
        If MathCatalogMatches(LiteralText, Parsed, Shortest, Exact, MinimumDigits) Then
            If Fact.Primitive = "single" AndAlso ReplacementPrimitive = "double" Then MacroName = "CSng(" + MacroName + ")"
            Return MacroName
        End If
    Next Position
    Return ""
End Function

#EndIf
' end of fb_linter_math_catalog.bi
