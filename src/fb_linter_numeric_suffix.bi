' Project: fb-linter literal presentation policy
' File: fb_linter_numeric_suffix.bi
' Purpose: Review type suffix spelling on compiler-owned numeric literals.
' Responsibilities: Native suffix grammar, full-suffix preferences and macro origins.
' This file intentionally does NOT evaluate expressions, expand macros or rewrite code.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_NUMERIC_SUFFIX_BI
#Define FB_LINTER_NUMERIC_SUFFIX_BI

' Parser-owned K observations retain only suffixes selected by native literal
' parsing. LOC and MR distinguish physical tokens from generated macro text.
' Older producers remain usable for mapped physical E literals only; enabling
' macro diagnostics requires complete parsed-numeric-suffixes coverage.
Const NUMERIC_SUFFIX_WORK_LIMIT As LongInt = 16000000
Const NUMERIC_SUFFIX_SITE_LIMIT As Integer = 250000

' -------------------------------------------------------------------------
' Whole-suffix preferences and native token boundaries
' -------------------------------------------------------------------------

Function NumericSuffixValid(ByRef ValueText As String) As Integer
    Select Case UCase(ValueText)
    Case "U", "UL", "ULL", "L", "LL", "F", "D": Return -1
    End Select
    Return 0
End Function

Function NumericSuffixConfiguration(ByRef OptionName As String, ByRef ValueText As String) As String
    Dim As String Result, SeenText = ";"
    Dim As Integer First = 1
    If Len(ValueText) > 128 OrElse InStr(ValueText, Chr(0)) Then
        Print "fb-linter: "; OptionName; " suffix list exceeds its limit": End 2
    End If
    If Len(Trim(ValueText)) = 0 Then Return ""
    For Position As Integer = 1 To Len(ValueText) + 1
        If Position <= Len(ValueText) AndAlso Mid(ValueText, Position, 1) <> ";" Then Continue For
        Dim As String ItemText = Trim(Mid(ValueText, First, Position - First))
        First = Position + 1
        If NumericSuffixValid(ItemText) = 0 OrElse InStr(SeenText, ";" + UCase(ItemText) + ";") Then
            Print "fb-linter: "; OptionName; " requires distinct native U, UL, ULL, L, LL, F or D suffixes": End 2
        End If
        SeenText += UCase(ItemText) + ";"
        If Len(Result) Then Result += ";"
        Result += ItemText
    Next Position
    Return Result
End Function

Function NumericSuffixPreferred(ByRef SuffixText As String) As String
    If Len(Options.NumericSuffixes) = 0 Then
        ' Keep the previous strict/default L/LL scope. Selecting the rule or
        ' the style profile requests every native alphabetic suffix family.
        If Options.Profile <> "style" AndAlso SelectedRuleCount = 0 AndAlso _
           UCase(SuffixText) <> "L" AndAlso UCase(SuffixText) <> "LL" Then Return SuffixText
        Return UCase(SuffixText)
    End If
    Dim As Integer First = 1
    For Position As Integer = 1 To Len(Options.NumericSuffixes) + 1
        If Position <= Len(Options.NumericSuffixes) AndAlso Mid(Options.NumericSuffixes, Position, 1) <> ";" Then Continue For
        Dim As String ItemText = Mid(Options.NumericSuffixes, First, Position - First)
        First = Position + 1
        If UCase(ItemText) = UCase(SuffixText) Then Return ItemText
    Next Position
    Return SuffixText
End Function

Function NumericSuffixDigit(ByRef Ch As String, ByVal Radix As Integer) As Integer
    If Len(Ch) = 0 Then Return 0
    If Ch >= "0" AndAlso Ch <= "9" Then Return (Asc(Ch) - Asc("0") < Radix)
    Return (Radix = 16 AndAlso UCase(Ch) >= "A" AndAlso UCase(Ch) <= "F")
End Function

Function NumericSuffixToken(ByRef Text As String, ByVal First As Integer, _
    ByRef AfterToken As Integer, ByRef SuffixPosition As Integer) As Integer
    Dim As Integer Position = First, Radix = 10, HasDigit, Floating, HasUnsigned
    Dim As String Ch = Mid(Text, Position, 1)
    AfterToken = First: SuffixPosition = 0
    If Ch = "&" Then
        Select Case UCase(Mid(Text, Position + 1, 1))
        Case "H": Radix = 16: Position += 2
        Case "O": Radix = 8: Position += 2
        Case "B": Radix = 2: Position += 2
        Case "0" To "7": Radix = 8: Position += 1
        Case Else: Return 0
        End Select
    ElseIf Ch <> "." AndAlso NumericSuffixDigit(Ch, 10) = 0 Then
        Return 0
    End If
    Do While Position <= Len(Text)
        Ch = Mid(Text, Position, 1)
        If NumericSuffixDigit(Ch, Radix) = 0 Then Exit Do
        HasDigit = -1: Position += 1
    Loop
    If Radix = 10 Then
        If Mid(Text, Position, 1) = "." Then
            Floating = -1: Position += 1
            Do While Position <= Len(Text)
                Ch = Mid(Text, Position, 1)
                If NumericSuffixDigit(Ch, 10) = 0 Then Exit Do
                HasDigit = -1: Position += 1
            Loop
        End If
        If HasDigit = 0 Then Return 0
        Ch = UCase(Mid(Text, Position, 1))
        If Ch = "E" OrElse Ch = "D" Then
            ' D is the decimal double exponent marker, even without digits.
            ' It is a suffix only after a nondecimal token whose radix did not
            ' already consume it as a hexadecimal digit.
            Floating = -1: Position += 1
            Ch = Mid(Text, Position, 1)
            If Ch = "+" OrElse Ch = "-" Then Position += 1
            Do While Position <= Len(Text)
                Ch = Mid(Text, Position, 1)
                If NumericSuffixDigit(Ch, 10) = 0 Then Exit Do
                Position += 1
            Loop
        End If
    End If
    SuffixPosition = Position
    Ch = UCase(Mid(Text, Position, 1))
    If Floating Then
        If Ch = "F" Then Position += 1
    Else
        If Ch = "U" Then HasUnsigned = -1: Position += 1
        Ch = UCase(Mid(Text, Position, 1))
        If Ch = "L" Then
            Position += 1
            If UCase(Mid(Text, Position, 1)) = "L" Then Position += 1
        ElseIf HasUnsigned = 0 AndAlso (Ch = "F" OrElse Ch = "D") Then
            Position += 1
        End If
    End If
    AfterToken = Position
    If AfterToken = SuffixPosition Then SuffixPosition = 0
    ' The caller requires the entire mapped physical literal range. No suffix
    ' is rescued from an invalid tail or a folded composite expression.
    Ch = Mid(Text, Position, 1)
    If Len(Ch) AndAlso (ParserIsIdentChar(Ch) OrElse Ch = ".") Then Return 0
    Return -1
End Function

' -------------------------------------------------------------------------
' Verified physical revisions and bounded deferred sites
' -------------------------------------------------------------------------

Function NumericSuffixLocation(ByVal LocationRow As LongInt, ByRef Site As FormalSpanFinding, _
    ByRef Text As String, SourceBytes() As String, VerifiedFiles() As LongInt, _
    ByVal FileCount As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If Schema27Value(LocationRow, 11) <> "mapped" Then FailureText = "numeric suffix source coordinates unavailable": Return 0
    Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
    Dim As Integer Slot = 1
    Do While Slot <= FileCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "numeric suffix source lookup budget exceeded": Return 0
        If VerifiedFiles(Slot) = FileRow Then Exit Do
        Slot += 1
    Loop
    If Slot > FileCount Then FailureText = "numeric suffix revision unavailable": Return 0
    Dim As LongInt FirstByte = Schema27Number(LocationRow, 9), AfterByte = Schema27Number(LocationRow, 10)
    Dim As LongInt LineNumber = Schema27Number(LocationRow, 5), ColumnNumber = Schema27Number(LocationRow, 6)
    If FirstByte < 0 OrElse AfterByte <= FirstByte OrElse AfterByte > Len(SourceBytes(Slot)) OrElse _
       LineNumber < 1 OrElse LineNumber > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
       ColumnNumber < 0 OrElse ColumnNumber >= CONSTRUCT_METRIC_POSITION_LIMIT Then
        FailureText = "numeric suffix physical range invalid": Return 0
    End If
    WorkLeft -= AfterByte - FirstByte
    If WorkLeft < 0 Then FailureText = "numeric suffix decoding budget exceeded": Return 0
    Text = Mid(SourceBytes(Slot), CInt(FirstByte + 1), CInt(AfterByte - FirstByte))
    Dim As String Marker, Decoded
    Select Case Schema27Value(FileRow, 5)
    Case "utf-16le": Marker = Chr(255, 254)
    Case "utf-16be": Marker = Chr(254, 255)
    Case "utf-32le": Marker = Chr(255, 254, 0, 0)
    Case "utf-32be": Marker = Chr(0, 0, 254, 255)
    End Select
    If Len(Marker) Then
        Text = Marker + Text
        If SourceUnicodeDecodeWide(Text, Decoded, FailureText) = 0 Then Return 0
        Text = Decoded
    End If
    Site.Path = Schema27Value(FileRow, 2)
    Site.LineNumber = CInt(LineNumber): Site.ColumnNumber = CInt(ColumnNumber + 1)
    Return -1
End Function

Function NumericSuffixStage(ByRef Site As FormalSpanFinding, ByRef SuffixText As String, _
    ByRef OriginText As String, Pending() As FormalSpanFinding, ByRef Count As Integer, _
    ByRef FailureText As String) As Integer
    Dim As String Preferred = NumericSuffixPreferred(SuffixText)
    If Preferred = SuffixText Then Return -1
    If Count >= NUMERIC_SUFFIX_SITE_LIMIT Then FailureText = "numeric suffix finding budget exceeded": Return 0
    If Count > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2)
    Pending(Count) = Site
    Pending(Count).NameText = "Numeric literal suffix '" + SuffixText + "' should be '" + Preferred + "'." + OriginText
    Count += 1
    Return -1
End Function

Function NumericSuffixReceiptsAvailable() As Integer
    Dim As LongInt ModuleRow = Schema27First("M")
    If ModuleRow = 0 Then Return 0
    Do While ModuleRow > 0
        Dim As String ModuleId = LTrim(Str(Schema27Rows(ModuleRow).ModuleOrdinal))
        Dim As LongInt CapabilityRow = Schema27Find("CAP", ModuleId, "parsed-numeric-suffixes")
        If Schema27Value(CapabilityRow, 3) <> "available" Then Return 0
        ModuleRow = Schema27Rows(ModuleRow).NextTag
    Loop
    Return -1
End Function

Function NumericSuffixParsed(Pending() As FormalSpanFinding, ByRef Count As Integer, _
    SourceBytes() As String, VerifiedFiles() As LongInt, ByVal FileCount As Integer, _
    ByRef RootPath As String, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Const PrefixText As String = "parsed-numeric-suffix-"
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "numeric suffix receipt budget exceeded": Return 0
        Dim As String PropertyText = Schema27Value(RowIndex, 3)
        If Left(PropertyText, Len(PrefixText)) <> PrefixText Then
            RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
        End If
        Dim As String OwnerId = Schema27Value(RowIndex, 2), Payload = Schema27Value(RowIndex, 4)
        Dim As LongInt Identity, Values(0 To 3)
        If Schema27Value(RowIndex, 1) <> "symbol" OrElse _
           FblintParseSemanticInteger(Mid(PropertyText, Len(PrefixText) + 1), Identity) = 0 OrElse Identity < 1 OrElse _
           FblintTsvFieldCount(Payload) <> 5 OrElse Len(Payload) > 128 OrElse _
           Schema27Find("K", "symbol", OwnerId, PropertyText) <> RowIndex Then
            FailureText = "numeric suffix receipt invalid or duplicated": Return 0
        End If
        For FieldIndex As Integer = 0 To 3
            If FblintParseSemanticInteger(FblintTsvField(Payload, FieldIndex), Values(FieldIndex)) = 0 Then
                FailureText = "numeric suffix receipt identity invalid": Return 0
            End If
        Next FieldIndex
        Dim As String SuffixText = FblintTsvField(Payload, 4)
        Dim As LongInt OwnerRow = Schema27Find("S", OwnerId)
        Dim As LongInt SourceRow = Schema27Find("SRC", LTrim(Str(Values(0))))
        Dim As LongInt ContextRow = Schema27Find("CTX", LTrim(Str(Values(1))))
        Dim As LongInt ModuleId = Schema27Rows(RowIndex).ModuleOrdinal
        If Schema27Number(OwnerRow, 3) <> 8 OrElse Schema27Rows(OwnerRow).ModuleOrdinal <> ModuleId OrElse _
           SourceRow = 0 OrElse Schema27Number(SourceRow, 4) <> ModuleId OrElse _
           ContextRow = 0 OrElse Schema27Number(ContextRow, 2) <> ModuleId OrElse _
           ConstantNumericTypeIndex(Values(3)) < 0 OrElse NumericSuffixValid(SuffixText) = 0 OrElse Len(SuffixText) > 3 Then
            FailureText = "numeric suffix receipt ownership invalid": Return 0
        End If
        Dim As LongInt LocationRow = Schema27Find("LOC", "source-context", LTrim(Str(Values(0))), PropertyText)
        Dim As LongInt OriginRow = Schema27Find("MR", "symbol", OwnerId, PropertyText)
        Dim As FormalSpanFinding Site
        Dim As String Text, OriginText
        If Values(2) > 0 Then
            If OriginRow = 0 OrElse Schema27Number(OriginRow, 3) <> Values(2) Then
                FailureText = "numeric suffix expansion origin unavailable": Return 0
            End If
            Dim As LongInt InvocationRow = Schema27Find("MI", LTrim(Str(Values(2))))
            Dim As LongInt ResultRow = Schema27Find("ME", LTrim(Str(Values(2))))
            If InvocationRow = 0 OrElse Schema27Rows(InvocationRow).ModuleOrdinal <> ModuleId OrElse _
               Schema27Value(ResultRow, 2) <> "expanded" Then
                FailureText = "numeric suffix expansion receipt incomplete": Return 0
            End If
            If Options.NumericSuffixIgnoreMacros Then RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
            Dim As String MacroName
            If DeniedApiMacroSite(Values(2), LocationRow, MacroName, WorkLeft, FailureText, -1) = 0 Then Return 0
            If NumericSuffixLocation(LocationRow, Site, Text, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Return 0
            ' Several parsed literals can share one invocation. Their receipt
            ' identities keep distinct findings without inventing editable
            ' offsets in generated replacement text.
            OriginText = " In expansion '" + MacroName + "', parsed literal " + LTrim(Str(Identity)) + "."
        Else
            If OriginRow > 0 OrElse Schema27Number(LocationRow, 4) <> Values(0) OrElse _
               Schema27Number(LocationRow, 5) <> Schema27Number(LocationRow, 7) Then
                FailureText = "numeric suffix physical ownership unavailable": Return 0
            End If
            If NumericSuffixLocation(LocationRow, Site, Text, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Return 0
            Dim As Integer AfterToken, SuffixPosition
            If NumericSuffixToken(Text, 1, AfterToken, SuffixPosition) = 0 OrElse _
               AfterToken <> Len(Text) + 1 OrElse SuffixPosition = 0 OrElse Mid(Text, SuffixPosition) <> SuffixText Then
                FailureText = "numeric suffix source revision disagrees with parser receipt": Return 0
            End If
            Site.ColumnNumber += SuffixPosition - 1
        End If
        If ComparablePath(Site.Path) = ComparablePath(RootPath) OrElse PathLooksExternalIncludeBinding(Site.Path) = 0 Then
            If NumericSuffixStage(Site, SuffixText, OriginText, Pending(), Count, FailureText) = 0 Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

' -------------------------------------------------------------------------
' Parser-owned receipts, with physical-expression support for older producers
' -------------------------------------------------------------------------

Sub RunNumericSuffixChecks(ByRef RootPath As String)
    If RuleIsEnabled("FBL-STYLE-002", "style") = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ConstantExpressionFactsComplete = 0 Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
            RecordAnalysisFailure "fb-linter: numeric suffix policy requires complete compiler ownership for " + RootPath
        Exit Sub
    End If
    Dim As LongInt WorkLeft = NUMERIC_SUFFIX_WORK_LIMIT, ByteCount
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT), FailureText
    Dim As Integer FileCount, Count
    Dim As FormalSpanFinding Pending(Any)
    ReDim Pending(0 To 31)
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As Integer HasReceipts = NumericSuffixReceiptsAvailable()
    If HasReceipts Then
        If NumericSuffixParsed(Pending(), Count, SourceBytes(), VerifiedFiles(), FileCount, RootPath, WorkLeft, FailureText) = 0 Then
            RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
        End If
    ElseIf Options.NumericSuffixIgnoreMacros = 0 Then
        RecordAnalysisFailure "fb-linter: numeric suffix macro policy requires parsed-numeric-suffixes coverage for " + RootPath: Exit Sub
    End If
    Dim As LongInt ExpressionRow
    If HasReceipts = 0 Then ExpressionRow = Schema27First("E")
    Do While ExpressionRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "numeric suffix expression budget exceeded": Exit Do
        If Schema27Number(ExpressionRow, 8) = FBLINT_SEMANTIC_NODE_CLASS_CONST AndAlso _
           Len(Schema27Value(ExpressionRow, 10)) = 0 AndAlso _
           ConstantNumericTypeIndex(Schema27Number(ExpressionRow, 12)) >= 0 Then
            Dim As LongInt LocationRow = Schema27Find("LOC", "expression", Schema27Value(ExpressionRow, 1), "range")
            ' #LINE makes the legacy E coordinates logical. Only mapped LOC
            ' coordinates identify the spelling in the opened physical file.
            If Schema27Value(LocationRow, 11) <> "mapped" OrElse _
               Schema27Number(LocationRow, 5) <> Schema27Number(LocationRow, 7) Then
                ExpressionRow = Schema27Rows(ExpressionRow).NextTag: Continue Do
            End If
            Dim As FormalSpanFinding Site
            Dim As String Text, SuffixText, OriginText
            If NumericSuffixLocation(LocationRow, Site, Text, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
            If ComparablePath(Site.Path) = ComparablePath(RootPath) OrElse PathLooksExternalIncludeBinding(Site.Path) = 0 Then
                Dim As Integer AfterToken, SuffixPosition
                If NumericSuffixToken(Text, 1, AfterToken, SuffixPosition) <> 0 AndAlso AfterToken = Len(Text) + 1 AndAlso SuffixPosition <> 0 Then
                    Site.ColumnNumber += SuffixPosition - 1
                    SuffixText = Mid(Text, SuffixPosition)
                    If NumericSuffixStage(Site, SuffixText, OriginText, Pending(), Count, FailureText) = 0 Then Exit Do
                End If
            End If
        End If
        ExpressionRow = Schema27Rows(ExpressionRow).NextTag
    Loop
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "numeric suffix ownership budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If Count > 0 AndAlso Count > WorkLeft \ (CLngInt(FindingCount) + Count) Then
        RecordAnalysisFailure "fb-linter: numeric suffix publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    Dim As String RuleId = "FBL-STYLE-002", CategoryText = "style"
    For Slot As Integer = 0 To Count - 1
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, .NameText, CategoryText
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_numeric_suffix.bi
