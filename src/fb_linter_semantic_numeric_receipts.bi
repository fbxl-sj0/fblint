' Project: fb-linter compiler model reader
' File: fb_linter_semantic_numeric_receipts.bi
' Purpose: Validate selected numeric operands and parser literal observations.
' Responsibilities: Complete groups, primitive types and module ownership.
' This file intentionally does NOT reproduce compiler coercion decisions.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_NUMERIC_RECEIPTS_BI
#Define FB_LINTER_SEMANTIC_NUMERIC_RECEIPTS_BI

Function Schema27WideIntegerType(ByVal Dtype As LongInt, ByVal ModuleOrdinal As LongInt) As Integer
    ' Stable-v1 appends these two scalar types rather than moving old slots.
    ' This validates type receipts only. Value evaluation stays within its
    ' existing 64-bit magnitude carrier even when a type occupies sixteen bytes.
    If Dtype < 0 OrElse (Dtype And &H1E0) <> 0 Then Return 0
    Dim As LongInt BaseType = Dtype And 31
    If BaseType <> 27 AndAlso BaseType <> 28 Then Return 0
    Dim As String ModuleText = LTrim(Str(ModuleOrdinal))
    Dim As LongInt PrimitiveRow = Schema27Find("Y", ModuleText, LTrim(Str(BaseType)))
    Return Schema27Value(Schema27Find("CAP", ModuleText, "stable-primitive-type-abi-v1"), 3) = "available" AndAlso _
        Schema27Value(PrimitiveRow, 2) = IIf(BaseType = 27, "integer128", "uinteger128") AndAlso _
        Schema27Value(PrimitiveRow, 3) = "integer" AndAlso Schema27Number(PrimitiveRow, 4) = 16 AndAlso _
        Schema27Number(PrimitiveRow, 6) = IIf(BaseType = 27, 1, 0)
End Function

' Primitive IDs differ between the stable and extended compiler ABIs. Resolve
' each numeric type through its own module's primitive table rather than
' assuming that the legacy single and double slots never move.
' Return 1 for integer, 2 for floating point and 3 for Boolean.
Function Schema27NumericPrimitiveClass(ByVal Dtype As LongInt, ByVal ModuleOrdinal As LongInt) As Integer
    If Dtype < 0 OrElse (Dtype And &H1E0) <> 0 Then Return 0
    Dim As LongInt BaseType = Dtype And 31
    Dim As String ModuleText = LTrim(Str(ModuleOrdinal))
    Dim As LongInt PrimitiveRow = Schema27Find("Y", ModuleText, LTrim(Str(BaseType)))
    If PrimitiveRow = 0 Then Return 0
    Dim As String NameText = Schema27Value(PrimitiveRow, 2)
    Dim As String ClassText = Schema27Value(PrimitiveRow, 3)
    Select Case NameText
    Case "boolean"
        If ClassText = "integer" Then Return 3
    Case "byte", "ubyte", "short", "ushort", "integer", "uinteger", _
         "long", "ulong", "longint", "ulongint"
        If ClassText = "integer" Then Return 1
    Case "integer128", "uinteger128"
        Dim As String Capability = "extended-integer-type-abi"
        If BaseType = 27 OrElse BaseType = 28 Then Capability = "stable-primitive-type-abi-v1"
        If Schema27Value(Schema27Find("CAP", ModuleText, Capability), 3) <> "available" Then Return 0
        If ClassText <> "integer" OrElse Schema27Number(PrimitiveRow, 4) <> 16 Then Return 0
        If Schema27Number(PrimitiveRow, 6) <> IIf(NameText = "integer128", 1, 0) Then Return 0
        Return 1
    Case "single", "double"
        If ClassText = "float" Then Return 2
    End Select
    Return 0
End Function

Function Schema27ValidateNumericSelections(ByVal RowIndex As LongInt, Fields() As String) As Integer
    Dim As LongInt SubjectIndex = Schema27Subject("expression", Fields(2))
    If Fields(1) <> "expression" OrElse SubjectIndex = 0 OrElse _
       Schema27Rows(SubjectIndex).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then Return 0
    If Schema20Choice(Fields(3), "|numeric-selected-left-dtype|numeric-selected-right-dtype|numeric-selected-left-expression|numeric-selected-right-expression|") = 0 Then Return 0
    ' An explicitly unavailable capability cannot carry selected facts.
    ' Older models without the capability retain their structural validation.
    Dim As LongInt CapabilityRow = Schema27Find("CAP", LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal)), "selected-numeric-operands")
    If CapabilityRow AndAlso Schema27Value(CapabilityRow, 3) = "unavailable" Then Return 0
    Dim As LongInt TargetIndex = Schema27Find("EX", Fields(2))
    If Schema27Value(TargetIndex, 2) <> "binary" Then Return 0
    ' A compound update can retain the aggregate member base in EX while the
    ' compiler records the selected arithmetic operands in the K receipts.
    Dim As String SelectedKeys(0 To 1) = {"numeric-selected-left-dtype", "numeric-selected-right-dtype"}
    For SelectedKey As Integer = 0 To 1
        TargetIndex = Schema27Find("K", "expression", Fields(2), SelectedKeys(SelectedKey))
        If TargetIndex = 0 OrElse Schema27Rows(TargetIndex).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then Return 0
        Dim As String TypeText = Schema27Value(TargetIndex, 4)
        Dim As LongInt NumberValue
        If Schema20Decimal(TypeText, 0) = 0 OrElse FblintParseSemanticInteger(TypeText, NumberValue) = 0 Then Return 0
        If NumberValue < 0 OrElse (NumberValue And &H1E0) <> 0 Then Return 0
        If Schema27NumericPrimitiveClass(NumberValue, Schema27Rows(RowIndex).ModuleOrdinal) = 0 Then Return 0
        Dim As String ExpressionKey = "numeric-selected-left-expression"
        If SelectedKey = 1 Then ExpressionKey = "numeric-selected-right-expression"
        TargetIndex = Schema27Find("K", "expression", Fields(2), ExpressionKey)
        If TargetIndex = 0 OrElse Schema27Rows(TargetIndex).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then Return 0
        Dim As String SelectedId = Schema27Value(TargetIndex, 4)
        If Schema20Decimal(SelectedId, 0) = 0 Then Return 0
        TargetIndex = Schema27Find("E", SelectedId)
        If TargetIndex = 0 OrElse Schema27Rows(TargetIndex).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal OrElse _
           Schema27Number(TargetIndex, 1) >= Schema27Number(SubjectIndex, 1) OrElse Schema27Number(TargetIndex, 14) <> 0 OrElse _
           (Schema27Number(TargetIndex, 12) And &H1FF) <> (NumberValue And &H1FF) Then Return 0
    Next SelectedKey
    Return -1
End Function

' Original input is separate from the legacy 64-character canonical token.
' The initializer subject comes from the parser after declaration acceptance;
' a matching CONST name or enclosing source line cannot establish this link.
Function Schema27ValidateOriginalFloatLiteral(ByVal SubjectIndex As LongInt) As Integer
    If SubjectIndex = 0 Then Return 0
    Dim As String IdentityText = Schema27Value(SubjectIndex, 1)
    Dim As LongInt ModuleOrdinal = Schema27Rows(SubjectIndex).ModuleOrdinal
    Dim As String CheckedKey = Schema27Key("original-float-checked", IdentityText)
    If Schema27Alias(CheckedKey) > 0 Then Return -1
    If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "original-float-literal-inputs"), 3) <> "available" OrElse _
       Schema27Value(Schema27Find("K", "expression", IdentityText, "numeric-literal-kind"), 4) <> "float" OrElse _
       Schema27Value(Schema27Find("K", "expression", IdentityText, "numeric-literal-base"), 4) <> "decimal" Then Return 0
    Dim As String Keys(0 To 5) = {"original-float-text", "original-float-text-complete", _
        "original-float-digits", "original-float-exponent", "original-float-initializer", "original-float-initializer-symbol"}
    Dim Values(0 To 5) As String
    For KeyIndex As Integer = 0 To 5
        Dim As LongInt PropertyRow = Schema27Find("K", "expression", IdentityText, Keys(KeyIndex))
        If PropertyRow = 0 OrElse Schema27Rows(PropertyRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
        Values(KeyIndex) = Schema27Value(PropertyRow, 4)
    Next KeyIndex
    ' Width is an independent capability, so older valid bundles remain valid.
    Dim As LongInt WidthRow = Schema27Find("K", "expression", IdentityText, "original-float-leading-zeros"), LeadingZeros
    If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "original-float-width-inputs"), 3) = "available" Then
        If WidthRow = 0 OrElse Schema27Rows(WidthRow).ModuleOrdinal <> ModuleOrdinal OrElse _
           FblintParseSemanticInteger(Schema27Value(WidthRow, 4), LeadingZeros) = 0 OrElse LeadingZeros > 1048576 Then Return 0
    ElseIf WidthRow > 0 Then
        Return 0
    End If
    Dim As LongInt DigitCount, SymbolId
    If Len(Values(0)) < 1 OrElse Len(Values(0)) > 1024 OrElse _
       (Values(1) <> "0" AndAlso Values(1) <> "1") OrElse _
       (Values(3) <> "0" AndAlso Values(3) <> "1") OrElse _
       Schema20Decimal(Values(2), 0) = 0 OrElse FblintParseSemanticInteger(Values(2), DigitCount) = 0 OrElse _
       DigitCount > 1048576 OrElse Schema20Decimal(Values(5), 0) = 0 OrElse _
       FblintParseSemanticInteger(Values(5), SymbolId) = 0 Then Return 0
    Dim As Integer ObservedDigits, SeenNonzero, SeenDot, SeenExponent, MantissaDigits, ExponentDigits
    For Position As Integer = 1 To Len(Values(0))
        Dim As String CharacterText = Mid(Values(0), Position, 1)
        If InStr("0123456789.eEdD+-", CharacterText) = 0 Then Return 0
        If CharacterText >= "0" AndAlso CharacterText <= "9" Then
            If SeenExponent Then
                ExponentDigits += 1
            Else
                MantissaDigits += 1
                If CharacterText <> "0" Then SeenNonzero = -1
                If SeenNonzero Then ObservedDigits += 1
            End If
        ElseIf CharacterText = "." Then
            If Values(1) = "1" AndAlso (SeenDot OrElse SeenExponent) Then Return 0
            SeenDot = -1
        ElseIf InStr("eEdD", CharacterText) Then
            If Values(1) = "1" AndAlso (SeenExponent OrElse MantissaDigits = 0) Then Return 0
            SeenExponent = Position
        ElseIf Values(1) = "1" Then
            If SeenExponent = 0 OrElse Position <> SeenExponent + 1 Then Return 0
        End If
    Next Position
    If Values(1) = "1" Then
        ' The lexer accepts an omitted exponent as zero, including a trailing
        ' sign: 1E, 1D+ and 1E- are complete accepted numeric spellings.
        If MantissaDigits = 0 OrElse _
           ObservedDigits <> DigitCount OrElse (SeenExponent <> 0) <> (Values(3) = "1") Then Return 0
    ElseIf Len(Values(0)) <> 1024 OrElse DigitCount < ObservedDigits Then
        Return 0
    End If
    ' New producers distinguish written payloads from newly re-lexed output.
    ' Its expansion and unit must agree with the token's existing macro input,
    ' rather than using a caller's physical line as numeric replacement text.
    Dim As LongInt ProvenanceRow = Schema27Find("K", "expression", IdentityText, "original-float-provenance")
    Dim As Integer PayloadAvailable = (Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "macro-numeric-payloads"), 3) = "available")
    If PayloadAvailable Then
        If ProvenanceRow = 0 OrElse Schema27Rows(ProvenanceRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
        Dim As String ProvenanceText = Schema27Value(ProvenanceRow, 4)
        Dim As Integer FirstTab = InStr(ProvenanceText, Chr(9))
        Dim As Integer SecondTab = InStr(FirstTab + 1, ProvenanceText, Chr(9))
        If FirstTab < 2 OrElse SecondTab <= FirstTab + 1 OrElse _
           InStr(SecondTab + 1, ProvenanceText, Chr(9)) <> 0 Then Return 0
        Dim As String KindText = Left(ProvenanceText, FirstTab - 1)
        Dim As String ExpansionText = Mid(ProvenanceText, FirstTab + 1, SecondTab - FirstTab - 1)
        Dim As String OffsetText = Mid(ProvenanceText, SecondTab + 1)
        Dim As LongInt ExpansionId, OffsetValue
        If Schema20Decimal(ExpansionText, 0) = 0 OrElse Schema20Decimal(OffsetText, 0) = 0 OrElse _
           FblintParseSemanticInteger(ExpansionText, ExpansionId) = 0 OrElse _
           FblintParseSemanticInteger(OffsetText, OffsetValue) = 0 Then Return 0
        Dim As LongInt MacroOriginRow = Schema27Find("MR", "expression", IdentityText, "start")
        If KindText = "source" Then
            If ExpansionId <> 0 OrElse OffsetValue <> 0 OrElse MacroOriginRow <> 0 Then Return 0
        ElseIf KindText = "transported" OrElse KindText = "generated" Then
            Dim As LongInt InvocationRow = Schema27Find("MI", ExpansionText)
            Dim As LongInt ResultRow = Schema27Find("ME", ExpansionText)
            Dim As LongInt UnitRow = Schema27Find("K", "expression", IdentityText, "macro-input-unit:" + ExpansionText)
            If ExpansionId = 0 OrElse InvocationRow = 0 OrElse ResultRow = 0 OrElse UnitRow = 0 OrElse _
               Schema27Rows(InvocationRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Rows(ResultRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Rows(UnitRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Number(MacroOriginRow, 3) <> ExpansionId OrElse _
               Schema27Number(UnitRow, 4) <> OffsetValue OrElse _
               OffsetValue >= Schema27Number(ResultRow, 4) Then Return 0
        Else
            Return 0
        End If
    ElseIf ProvenanceRow <> 0 Then
        Return 0
    End If
    If Values(4) = "value" Then
        If SymbolId <> 0 Then Return 0
    Else
        Dim As LongInt SymbolRow = Schema27Find("S", Values(5))
        If SymbolRow = 0 OrElse Schema27Rows(SymbolRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
        Select Case Values(4)
        Case "constant"
            If Schema27Number(SymbolRow, 3) <> 2 Then Return 0
        Case "static"
            Dim As LongInt Attributes = Schema27Number(SymbolRow, 7)
            ' FBC symb.bi: LOCAL=128, STATIC=2. Module variables are static
            ' storage even when their declaration does not spell STATIC.
            If Schema27Number(SymbolRow, 3) <> 1 OrElse ((Attributes And 128) AndAlso (Attributes And 2) = 0) Then Return 0
        Case Else: Return 0
        End Select
    End If
    ' E rows already own the shared expression index alias. A row can own
    ' only one auxiliary alias, so cache this group on its dedicated K row.
    Return Schema27AddAlias(Schema27Find("K", "expression", IdentityText, Keys(0)), CheckedKey)
End Function

Function Schema27ValidateNumericLiteral(ByVal RowIndex As LongInt, Fields() As String) As Integer
    Dim As LongInt SubjectIndex = Schema27Subject("expression", Fields(2))
    If Fields(1) <> "expression" OrElse SubjectIndex = 0 OrElse _
       Schema27Rows(SubjectIndex).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then Return 0
    Dim As String Keys(0 To 3) = {"numeric-literal-kind", "numeric-literal-base", "numeric-literal-text", "numeric-literal-text-complete"}
    Dim As Integer KnownKey
    For KeyIndex As Integer = 0 To 3
        If Fields(3) = Keys(KeyIndex) Then KnownKey = -1
        Dim As LongInt PropertyRow = Schema27Find("K", "expression", Fields(2), Keys(KeyIndex))
        If PropertyRow = 0 OrElse Schema27Rows(PropertyRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then Return 0
    Next KeyIndex
    If KnownKey = 0 OrElse Schema27Number(SubjectIndex, 14) <> 0 OrElse _
       (Schema27Number(SubjectIndex, 12) And &H1E0) <> 0 Then Return 0
    Dim As Integer PrimitiveClass = Schema27NumericPrimitiveClass( _
        Schema27Number(SubjectIndex, 12), Schema27Rows(RowIndex).ModuleOrdinal)
    If PrimitiveClass <> 1 AndAlso PrimitiveClass <> 2 Then Return 0
    Dim As LongInt ValueRow = Schema27Find("C", "expression", Fields(2))
    If ValueRow = 0 OrElse Schema27Rows(ValueRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then Return 0
    Dim As String KindText = Schema27Value(Schema27Find("K", "expression", Fields(2), Keys(0)), 4)
    If PrimitiveClass = 2 Then
        If KindText <> "float" OrElse Schema27Value(ValueRow, 3) <> "float64-bits" Then Return 0
    Else
        If KindText <> "integer" OrElse Schema20Choice(Schema27Value(ValueRow, 3), "|signed|unsigned|") = 0 Then Return 0
    End If
    Dim As String BaseText = Schema27Value(Schema27Find("K", "expression", Fields(2), Keys(1)), 4)
    Dim As String TokenText = Schema27Value(Schema27Find("K", "expression", Fields(2), Keys(2)), 4)
    Dim As String CompleteText = Schema27Value(Schema27Find("K", "expression", Fields(2), Keys(3)), 4)
    If CompleteText <> "0" AndAlso CompleteText <> "1" Then Return 0
    If Len(TokenText) < 1 OrElse Len(TokenText) > 1024 OrElse (CompleteText = "1" AndAlso Len(TokenText) >= 64) Then Return 0
    Dim As String AllowedCharacters = "0123456789"
    Dim As Integer FirstCharacter = 1
    Select Case BaseText
    Case "decimal"
        If KindText = "float" Then AllowedCharacters += ".eEdD+-"
    Case "hex"
        If UCase(Left(TokenText, 2)) <> "&H" Then Return 0
        AllowedCharacters += "abcdefABCDEF": FirstCharacter = 3
    Case "octal"
        If UCase(Left(TokenText, 2)) <> "&O" Then Return 0
        AllowedCharacters = "01234567": FirstCharacter = 3
    Case "binary"
        If UCase(Left(TokenText, 2)) <> "&B" Then Return 0
        AllowedCharacters = "01": FirstCharacter = 3
    Case Else: Return 0
    End Select
    If FirstCharacter > Len(TokenText) Then Return 0
    For CharacterIndex As Integer = FirstCharacter To Len(TokenText)
        If InStr(AllowedCharacters, Mid(TokenText, CharacterIndex, 1)) = 0 Then Return 0
    Next CharacterIndex
    If Fields(3) = Keys(0) AndAlso KindText = "float" AndAlso BaseText = "decimal" AndAlso _
       Schema27Value(Schema27Find("CAP", LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal)), "original-float-literal-inputs"), 3) = "available" Then
        If Schema27ValidateOriginalFloatLiteral(SubjectIndex) = 0 Then Return 0
    End If
    Return -1
End Function

#EndIf
' end of fb_linter_semantic_numeric_receipts.bi
