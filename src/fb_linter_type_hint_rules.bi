' Project: fb-linter native identifier policy
' File: fb_linter_type_hint_rules.bi
' Purpose: Review original type suffixes on user declarations and references.
' Responsibilities: Complete native binding inputs, verified spans and atomic findings.
' This file intentionally does NOT infer suffixes from types, parse macros or rewrite ABI types.
#Ifndef FB_LINTER_TYPE_HINT_RULES_BI
#Define FB_LINTER_TYPE_HINT_RULES_BI

Private Function TypeHintNumber(ByRef TextValue As String, ByRef NumberValue As LongInt, _
    ByVal Minimum As LongInt = 1) As Integer
    If DeclarationInputInteger(TextValue, NumberValue, Minimum) = 0 Then Return 0
    Return TextValue = LTrim(Str(NumberValue))
End Function

Private Function TypeHintEligible(ByVal SymbolId As LongInt) As Integer
    Dim As LongInt SymbolRow = Schema27Find("S", LTrim(Str(SymbolId)))
    Dim As LongInt TypeRow = Schema27Find("T", LTrim(Str(SymbolId)))
    If SymbolRow = 0 OrElse Schema27Value(TypeRow, 18) = "runtime" Then Return 0
    Dim As String NameText = Schema27Value(SymbolRow, 2)
    If Len(NameText) = 0 Then NameText = Schema27Value(Schema27Find("K", "symbol", LTrim(Str(SymbolId)), "declaration-name"), 4)
    Select Case Schema27Number(SymbolRow, 3)
    Case FBLINT_SEMANTIC_SYMBOL_CLASS_VAR, FBLINT_SEMANTIC_SYMBOL_CLASS_CONST, _
         FBLINT_SEMANTIC_SYMBOL_CLASS_PROC, FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM, FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD
        Return Len(NameText) > 0 AndAlso Left(NameText, 1) <> "{"
    End Select
    Return 0
End Function

Private Function TypeHintQueue(ByVal RowIndex As LongInt, ByVal SourceId As LongInt, _
    ByVal SuffixCode As LongInt, ByRef Spelling As String, ByRef RoleText As String, _
    Pending() As OriginalNameFinding, ByRef PendingCount As Integer, SourceBytes() As String, _
    VerifiedFiles() As LongInt, ByVal FileCount As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As String SymbolText = Schema27Value(RowIndex, 2), KeyText = Schema27Value(RowIndex, 3)
    Dim As LongInt LocationRow = Schema27Find("LOC", "source-context", LTrim(Str(SourceId)), KeyText)
    Dim As LongInt MacroId = Schema27Number(Schema27Find("MR", "symbol", SymbolText, KeyText), 3)
    Dim As String RuleId = "FBL-DECL-002"
    Dim As String MessageText = "User " + RoleText + " '" + Spelling + Chr(SuffixCode) + _
        "' uses a legacy type suffix; prefer an explicit AS declaration and unsuffixed uses where compatibility permits."
    If MacroId > 0 Then
        If SuffixCode = 0 Then Return -1
        Dim As OriginalNameFact Fact
        Fact.NameText = UCase(Spelling): Fact.LocationRow = LocationRow: Fact.MacroId = MacroId
        Return OriginalNameQueue(Fact, RuleId, MessageText, Pending(), PendingCount, SourceBytes(), _
            VerifiedFiles(), FileCount, WorkLeft, FailureText)
    End If
    If Schema27Value(LocationRow, 11) <> "mapped" Then FailureText = "type-hint source span is unavailable": Return 0
    Dim As LongInt SourceRow = Schema27Find("SRC", LTrim(Str(SourceId)))
    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
    Dim As Integer FileSlot = 1
    Do While FileSlot <= FileCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "type-hint source budget exceeded": Return 0
        If VerifiedFiles(FileSlot) = FileRow Then Exit Do
        FileSlot += 1
    Loop
    Dim As LongInt FirstByte = Schema27Number(LocationRow, 9), LastByte = Schema27Number(LocationRow, 10)
    If FileRow = 0 OrElse FileSlot > FileCount Then FailureText = "type-hint source revision is unavailable": Return 0
    If FirstByte < 0 OrElse LastByte <= FirstByte OrElse LastByte > Len(SourceBytes(FileSlot)) Then
        FailureText = "type-hint source range is invalid": Return 0
    End If
    WorkLeft -= LastByte - FirstByte
    If WorkLeft < 0 Then FailureText = "type-hint decoding budget exceeded": Return 0
    Dim As String WrittenText = Mid(SourceBytes(FileSlot), CInt(FirstByte + 1), CInt(LastByte - FirstByte))
    Dim As String Marker, DecodedText
    Select Case Schema27Value(FileRow, 5)
    Case "utf-16le": Marker = Chr(255, 254)
    Case "utf-16be": Marker = Chr(254, 255)
    Case "utf-32le": Marker = Chr(255, 254, 0, 0)
    Case "utf-32be": Marker = Chr(0, 0, 254, 255)
    End Select
    If Len(Marker) Then
        WrittenText = Marker + WrittenText
        If SourceUnicodeDecodeWide(WrittenText, DecodedText, FailureText) = 0 Then Return 0
        WrittenText = DecodedText
    End If
    Dim As String NativeName = WrittenText
    If SuffixCode = 0 AndAlso InStr("!#$%&", Right(WrittenText, 1)) > 0 Then
        FailureText = "type-hint suffix was omitted from the native token receipt": Return 0
    End If
    If SuffixCode > 0 Then
        If Len(WrittenText) < 2 OrElse Right(WrittenText, 1) <> Chr(SuffixCode) Then
            FailureText = "type-hint suffix disagrees with the native token": Return 0
        End If
        NativeName = Left(WrittenText, Len(WrittenText) - 1)
    End If
    If UCase(Left(NativeName, 128)) <> UCase(Spelling) Then
        FailureText = "type-hint spelling disagrees with the native token": Return 0
    End If
    If SuffixCode = 0 Then Return -1
    Dim As LongInt LineValue = Schema27Number(LocationRow, 5), ColumnValue = Schema27Number(LocationRow, 6)
    If LineValue < 1 OrElse LineValue > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
       ColumnValue < 0 OrElse ColumnValue >= CONSTRUCT_METRIC_POSITION_LIMIT Then
        FailureText = "type-hint coordinates exceed the supported range": Return 0
    End If
    If PendingCount >= FBLINT_MAX_SEMANTIC_SYMBOL_TYPES Then FailureText = "type-hint finding limit exceeded": Return 0
    If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2)
    With Pending(PendingCount)
        .Site.Path = Schema27Value(FileRow, 2): .Site.LineNumber = CInt(LineValue): .Site.ColumnNumber = CInt(ColumnValue + 1)
        .RuleId = RuleId: .MessageText = MessageText
    End With
    PendingCount += 1
    Return -1
End Function

Sub RunTypeHintChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse RuleIsEnabled("FBL-DECL-002", "decl") = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse _
       Schema27CurrentProducerAvailable() = 0 OrElse Schema27FactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: identifier type hints require complete compiler facts for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "identifier-type-hints"), 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: identifier type-hint inputs are unavailable for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = ORIGINAL_NAME_WORK_LIMIT, ByteCount
    Dim As String FailureText
    If Schema27RowCount > WorkLeft Then RecordAnalysisFailure "fb-linter: type-hint index budget exceeded for " + RootPath: Exit Sub
    Dim As Long Slots(), Seen(), TokenSeen(), ModuleCounts(), DeclaredCounts(), ModuleClosures()
    Dim As UByte MacroDeclarationsSeen()
    ReDim Slots(0 To Schema27RowCount): ReDim Seen(0 To Schema27RowCount)
    ReDim TokenSeen(0 To Schema27RowCount)
    ReDim MacroDeclarationsSeen(0 To Schema27RowCount)
    ReDim ModuleCounts(0 To Schema27Count("M"))
    ReDim DeclaredCounts(0 To Schema27Count("M")): ReDim ModuleClosures(0 To Schema27Count("M"))
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "type-hint index budget exceeded": Exit Do
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        If Left(KeyText, Len("identifier-type-hint:")) = "identifier-type-hint:" Then
            Dim As LongInt Identity
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse _
               TypeHintNumber(Mid(KeyText, Len("identifier-type-hint:") + 1), Identity) = 0 Then
                FailureText = "type-hint input identity is invalid": Exit Do
            End If
            If Slots(Identity) <> 0 Then FailureText = "type-hint input identity is repeated": Exit Do
            Slots(Identity) = CLng(RowIndex)
            ModuleCounts(Schema27Rows(RowIndex).ModuleOrdinal) += 1
            ' The generic MR is independent closure for a wholly expanded
            ' declaration. Index it once; rescanning K for each MR makes a
            ' small macro-heavy source consume a quadratic work budget.
            If FblintTsvField(Schema27Value(RowIndex, 4), 0) = "declaration" Then
                Dim As String SymbolText = Schema27Value(RowIndex, 2)
                Dim As LongInt MacroId = Schema27Number(Schema27Find("MR", "symbol", SymbolText, KeyText), 3)
                If MacroId > 0 Then
                    Dim As LongInt GenericRow = Schema27Find("MR", "symbol", SymbolText, "declaration-" + LTrim(Str(MacroId)))
                    If GenericRow > 0 Then MacroDeclarationsSeen(GenericRow) = 1
                End If
            End If
        ElseIf Left(KeyText, Len("identifier-hint-count:")) = "identifier-hint-count:" Then
            Dim As LongInt ModuleId, CountValue
            Dim As LongInt OwnerRow = Schema27Find("S", Schema27Value(RowIndex, 2))
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse _
               TypeHintNumber(Mid(KeyText, Len("identifier-hint-count:") + 1), ModuleId) = 0 OrElse _
               ModuleId > UBound(ModuleCounts) OrElse ModuleId <> Schema27Rows(RowIndex).ModuleOrdinal OrElse _
               TypeHintNumber(Schema27Value(RowIndex, 4), CountValue, 0) = 0 OrElse _
               Schema27Number(OwnerRow, 3) <> 8 OrElse Len(Schema27Value(OwnerRow, 2)) Then
                FailureText = "type-hint module closure is invalid": Exit Do
            End If
            ModuleClosures(ModuleId) += 1: DeclaredCounts(ModuleId) = CLng(CountValue)
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If ModuleClosures(ModuleOrdinal) <> 1 OrElse DeclaredCounts(ModuleOrdinal) <> ModuleCounts(ModuleOrdinal) Then
            FailureText = "type-hint module closure is incomplete": Exit For
        End If
    Next ModuleOrdinal
    Dim As LongInt BindingOrdinal
    RowIndex = Schema27First("B")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        BindingOrdinal += 1: WorkLeft -= 1
        Dim As String SymbolText = Schema27Value(RowIndex, 1)
        Dim As LongInt LinkRow = Schema27Find("K", "symbol", SymbolText, "identifier-hint-binding:" + LTrim(Str(BindingOrdinal)))
        Dim As LongInt Identity
        If WorkLeft < 0 OrElse LinkRow = 0 OrElse TypeHintNumber(Schema27Value(LinkRow, 4), Identity) = 0 Then
            FailureText = "type-hint binding closure is incomplete": Exit Do
        End If
        Dim As LongInt InputRow = Slots(Identity)
        If InputRow = 0 OrElse Schema27Value(InputRow, 2) <> SymbolText OrElse Seen(Identity) <> 0 OrElse _
           Schema27Rows(InputRow).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal OrElse _
           FblintTsvField(Schema27Value(InputRow, 4), 0) <> Schema27Value(RowIndex, 2) OrElse _
           FblintTsvField(Schema27Value(InputRow, 4), 3) <> _
               Schema27Value(Schema27Find("ORIG", "binding", LTrim(Str(BindingOrdinal))), 3) Then
            FailureText = "type-hint binding ownership is inconsistent": Exit Do
        End If
        Seen(Identity) = -1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "type-hint result closure budget exceeded": Exit Do
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        If Left(KeyText, Len("identifier-hint-result:")) = "identifier-hint-result:" Then
            Dim As LongInt Identity, StatementId
            If TypeHintNumber(Mid(KeyText, Len("identifier-hint-result:") + 1), Identity) = 0 OrElse _
               TypeHintNumber(Schema27Value(RowIndex, 4), StatementId) = 0 Then
                FailureText = "type-hint result identity is invalid": Exit Do
            End If
            Dim As LongInt InputRow = Slots(Identity), StatementRow = Schema27Find("ST", LTrim(Str(StatementId)))
            Dim As String SymbolText = Schema27Value(RowIndex, 2)
            If InputRow = 0 OrElse Seen(Identity) <> 0 OrElse StatementRow = 0 OrElse _
               Schema27Value(InputRow, 2) <> SymbolText OrElse Schema27Value(StatementRow, 4) <> SymbolText OrElse _
               Schema27Number(Schema27Find("S", SymbolText), 3) <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
               FblintTsvField(Schema27Value(InputRow, 4), 0) <> "reference" OrElse _
               FblintTsvField(Schema27Value(InputRow, 4), 3) <> Schema27Value(StatementRow, 5) OrElse _
               Schema27Rows(InputRow).ModuleOrdinal <> Schema27Rows(StatementRow).ModuleOrdinal Then
                FailureText = "type-hint result ownership is inconsistent": Exit Do
            End If
            Seen(Identity) = -1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("MR")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "type-hint macro closure budget exceeded": Exit Do
        Dim As String RoleText = Schema27Value(RowIndex, 4)
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(RoleText, 10) = "reference-" Then
            Dim As LongInt LinkRow = Schema27Find("K", "symbol", Schema27Value(RowIndex, 2), _
                "identifier-hint-reference:" + Mid(RoleText, 11))
            Dim As LongInt Identity
            If LinkRow = 0 OrElse TypeHintNumber(Schema27Value(LinkRow, 4), Identity) = 0 Then
                FailureText = "type-hint macro reference closure is incomplete": Exit Do
            End If
            Dim As LongInt InputRow = Slots(Identity)
            If InputRow = 0 OrElse Seen(Identity) <> 0 OrElse Schema27Value(InputRow, 2) <> Schema27Value(RowIndex, 2) OrElse _
               Schema27Value(Schema27Find("MR", "symbol", Schema27Value(InputRow, 2), Schema27Value(InputRow, 3)), 3) <> _
                   Schema27Value(RowIndex, 3) OrElse FblintTsvField(Schema27Value(InputRow, 4), 0) <> "reference" Then
                FailureText = "type-hint macro reference ownership is inconsistent": Exit Do
            End If
            Seen(Identity) = -1
        ElseIf Schema27Value(RowIndex, 1) = "symbol" AndAlso RoleText = "declaration-" + Schema27Value(RowIndex, 3) Then
            If MacroDeclarationsSeen(RowIndex) = 0 Then FailureText = "type-hint macro declaration closure is incomplete": Exit Do
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount, PendingCount
    Dim As OriginalNameFinding Pending()
    ReDim Pending(0 To 127)
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "type-hint input budget exceeded": Exit Do
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        If Left(KeyText, Len("identifier-type-hint:")) = "identifier-type-hint:" Then
            Dim As String Payload = Schema27Value(RowIndex, 4)
            Dim As String Parts(0 To 5)
            If FblintTsvFieldCount(Payload) <> 6 Then FailureText = "type-hint payload is incomplete": Exit Do
            For Part As Integer = 0 To 5
                Parts(Part) = FblintTsvField(Payload, Part)
            Next Part
            If Len(FailureText) Then Exit Do
            Dim As LongInt SourceId, ModuleId, SuffixCode, SymbolId, Identity, TokenId
            If TypeHintNumber(Parts(3), SourceId) = 0 OrElse _
               TypeHintNumber(Parts(4), ModuleId) = 0 OrElse TypeHintNumber(Schema27Value(RowIndex, 2), SymbolId) = 0 OrElse _
               TypeHintNumber(Mid(KeyText, Len("identifier-type-hint:") + 1), Identity) = 0 OrElse _
               TypeHintNumber(Parts(5), TokenId) = 0 OrElse TokenId > Identity OrElse _
               FblintParseSemanticSignedInteger(Parts(1), SuffixCode) = 0 OrElse Parts(1) <> LTrim(Str(SuffixCode)) OrElse _
               Schema20Choice(Parts(0), "|declaration|reference|") = 0 Then
                FailureText = "type-hint payload is invalid": Exit Do
            End If
            Dim As LongInt SourceRow = Schema27Find("SRC", LTrim(Str(SourceId)))
            If SourceRow = 0 OrElse ModuleId <> Schema27Rows(RowIndex).ModuleOrdinal OrElse _
               Schema27Rows(SourceRow).ModuleOrdinal <> ModuleId OrElse Schema27Find("S", LTrim(Str(SymbolId))) = 0 Then
                FailureText = "type-hint source ownership is inconsistent": Exit Do
            End If
            If SuffixCode <> -1 AndAlso SuffixCode <> 0 AndAlso SuffixCode <> 33 AndAlso SuffixCode <> 35 AndAlso _
               SuffixCode <> 36 AndAlso SuffixCode <> 37 AndAlso SuffixCode <> 38 Then
                FailureText = "type-hint suffix is outside the native domain": Exit Do
            End If
            Dim As LongInt MacroId = Schema27Number(Schema27Find("MR", "symbol", LTrim(Str(SymbolId)), KeyText), 3)
            Dim As LongInt LocationRow = Schema27Find("LOC", "source-context", LTrim(Str(SourceId)), KeyText)
            If LocationRow = 0 AndAlso MacroId = 0 Then FailureText = "type-hint location receipt is missing": Exit Do
            Dim As LongInt TokenRow = Slots(TokenId)
            If TokenRow = 0 OrElse Schema27Rows(TokenRow).ModuleOrdinal <> ModuleId OrElse _
               Schema27Value(TokenRow, 2) <> LTrim(Str(SymbolId)) Then
                FailureText = "type-hint token ownership is inconsistent": Exit Do
            End If
            Dim As String TokenPayload = Schema27Value(TokenRow, 4)
            If FblintTsvFieldCount(TokenPayload) <> 6 OrElse FblintTsvField(TokenPayload, 1) <> Parts(1) OrElse _
               FblintTsvField(TokenPayload, 2) <> Parts(2) OrElse FblintTsvField(TokenPayload, 3) <> Parts(3) OrElse _
               FblintTsvField(TokenPayload, 5) <> Parts(5) Then
                FailureText = "type-hint token receipts disagree": Exit Do
            End If
            If Seen(Identity) = 0 Then
                If Parts(0) <> "declaration" OrElse MacroId = 0 OrElse _
                   Schema27Find("MR", "symbol", LTrim(Str(SymbolId)), "declaration-" + LTrim(Str(MacroId))) = 0 Then
                    FailureText = "type-hint input has no selected binding": Exit Do
                End If
            End If
            If TypeHintEligible(SymbolId) Then
                ' A merged prototype parameter may have an empty S name and a
                ' definition's T name. Its original declaration receipt wins.
                Dim As LongInt NameRow = Schema27Find("K", "symbol", LTrim(Str(SymbolId)), "declaration-name")
                Dim As String CanonicalName = Schema27Value(NameRow, 4)
                If NameRow = 0 Then CanonicalName = Schema27Value(Schema27Find("S", LTrim(Str(SymbolId))), 2)
                CanonicalName = UCase(CanonicalName)
                If SuffixCode < 0 OrElse UCase(Parts(2)) <> CanonicalName Then
                    FailureText = "type-hint original spelling is unavailable or inconsistent": Exit Do
                End If
                If TokenSeen(TokenId) = 0 Then
                    TypeHintQueue RowIndex, SourceId, SuffixCode, Parts(2), Parts(0), Pending(), PendingCount, _
                        SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText
                    TokenSeen(TokenId) = -1
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount > 0 Then
        BeginFindingPublicationPlan WorkLeft
        For Slot As Integer = 0 To PendingCount - 1
            With Pending(Slot)
                If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText) = 0 Then Exit For
            End With
        Next Slot
        If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: type-hint publication budget exceeded for " + RootPath: Exit Sub
    End If
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText, "decl"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_type_hint_rules.bi
