' Project: fb-linter macro replacement policy
' File: fb_linter_macro_parentheses.bi
' Purpose: Review precedence using compiler-owned replacement tokens.
' Responsibilities: Validate definition witnesses, formal identities and sites.
' This file intentionally does NOT contain: directive parsing or macro execution.
#Ifndef FB_LINTER_MACRO_PARENTHESES_BI
#Define FB_LINTER_MACRO_PARENTHESES_BI

Type MacroParenToken
    KindText As String
    FormalNumber As LongInt
End Type

' Payloads contain only versioned native categories and numeric identities.
' Consume once instead of repeatedly scanning a large replacement from its start.
Private Function MacroParenField(ByRef Payload As String, ByRef Position As LongInt) As String
    Dim As LongInt StartPosition = Position
    Do While Position <= Len(Payload)
        If Payload[Position - 1] = 9 Then Exit Do
        Position += 1
    Loop
    Dim As String ValueText = Mid(Payload, StartPosition, Position - StartPosition)
    Position += 1
    Return ValueText
End Function

' Token export marks assignment and equality operators alike as comparisons.
' Reuse the source directive parser so statement replacements keep the same
' treatment in both macro rules.
Private Function MacroParenSourceLooksLikeStatement(ByVal LocationRow As LongInt, _
    SourceBytes() As String, VerifiedFiles() As LongInt, ByVal FileCount As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    If LocationRow = 0 OrElse Schema27Value(LocationRow, 11) <> "mapped" Then
        FailureText = "macro replacement source coordinate is unavailable": Return 0
    End If
    Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
    If SourceRow = 0 OrElse FileRow = 0 Then
        FailureText = "macro replacement source file is unavailable": Return 0
    End If
    Dim As Integer SourceSlot = 1
    Do While SourceSlot <= FileCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "macro replacement source lookup budget exceeded": Return 0
        If VerifiedFiles(SourceSlot) = FileRow Then Exit Do
        SourceSlot += 1
    Loop
    If SourceSlot > FileCount Then
        FailureText = "macro replacement source revision is unavailable": Return 0
    End If

    Dim As String RawText = SourceBytes(SourceSlot)
    ' The mapped offset is byte-based; read only this physical directive line.
    Dim As LongInt Offset = Schema27Number(LocationRow, 9)
    If Offset < 0 OrElse Offset > Len(RawText) Then
        FailureText = "macro replacement source offset is invalid": Return 0
    End If
    Dim As LongInt LineStart = Offset, LineEnd = Offset
    Do While LineStart > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "macro replacement source scan budget exceeded": Return 0
        If RawText[LineStart - 1] = 10 OrElse RawText[LineStart - 1] = 13 Then Exit Do
        LineStart -= 1
    Loop
    Do While LineEnd < Len(RawText)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "macro replacement source scan budget exceeded": Return 0
        If RawText[LineEnd] = 10 OrElse RawText[LineEnd] = 13 Then Exit Do
        LineEnd += 1
    Loop
    Dim As String DirectiveText = Mid(RawText, LineStart + 1, LineEnd - LineStart)
    If InStr(DirectiveText, Chr(0)) <> 0 Then
        FailureText = "macro replacement source directive contains a NUL byte": Return 0
    End If
    If LineStart = 0 AndAlso Left(DirectiveText, 3) = Chr(239) + Chr(187) + Chr(191) Then _
        DirectiveText = Mid(DirectiveText, 4)
    DirectiveText = LTrim(DirectiveText, Any " " + Chr(9))

    Dim As String MacroName, ParameterText, BodyText
    Dim As Integer IsFunctionLike, IsVariadic
    If CompMacroParseDefinition(DirectiveText, 0, MacroName, ParameterText, _
        BodyText, IsFunctionLike, IsVariadic) = 0 Then
        FailureText = "macro replacement source directive could not be parsed": Return 0
    End If
    Return CompMacroBodyLooksLikeStatement(BodyText)
End Function

Private Function MacroParenRisk(Tokens() As MacroParenToken, ByVal Count As LongInt) As UByte
    If Count = 0 Then Return 0
    ' Compound assignments are statements, not replacement expressions.
    For Slot As LongInt = 0 To Count - 2
        If Tokens(Slot + 1).KindText = "comparison" AndAlso _
           (Tokens(Slot).KindText = "arithmetic" OrElse Tokens(Slot).KindText = "sign") Then Return 0
    Next Slot
    ' Operator fragments deliberately splice into another expression. Only
    ' native sign/unary tokens can start a complete expression in this scope.
    Select Case Tokens(0).KindText
    Case "arithmetic", "comparison", "member": Return 0
    End Select
    Select Case Tokens(Count - 1).KindText
    Case "arithmetic", "sign", "comparison", "unary", "member", "open", "index-open": Return 0
    End Select
    Dim As LongInt Depth, Stack(0 To 1023)
    Dim As UByte Risk
    For Slot As LongInt = 0 To Count - 1
        Dim As String KindText = Tokens(Slot).KindText
        Select Case KindText
        Case "open", "index-open"
            Stack(Depth) = IIf(KindText = "open", 1, 2): Depth += 1
        Case "close", "index-close"
            If Depth = 0 Then Return 0
            Depth -= 1
            If Stack(Depth) <> IIf(KindText = "close", 1, 2) Then Return 0
        Case "separator", "other": Return 0
        Case "comma"
            If Depth = 0 Then Return 0
        Case "keyword"
            ' Native expression intrinsics such as ABS are keywords too.
            ' A parenthesized operand list permits their parameter checks;
            ' declaration and statement heads retain their conservative scope.
            If Depth = 0 Then
                If Slot = Count - 1 Then Return 0
                If Tokens(Slot + 1).KindText <> "open" Then Return 0
            End If
        Case "arithmetic", "sign", "comparison", "unary"
            If Depth = 0 Then Risk Or= 1
        End Select
        If Slot > 0 Then
            ' Adjacent value tokens belong to a statement or declaration,
            ' rather than the single expression this policy can protect.
            Dim As String PreviousKind = Tokens(Slot - 1).KindText
            If (KindText = "identifier" OrElse KindText = "call" OrElse KindText = "number" OrElse KindText = "string") AndAlso _
               (PreviousKind = "identifier" OrElse PreviousKind = "call" OrElse PreviousKind = "number" OrElse PreviousKind = "string") Then Return 0
        End If
        If Tokens(Slot).FormalNumber > 0 Then
            Dim As String LeftKind, RightKind
            If Slot > 0 Then LeftKind = Tokens(Slot - 1).KindText
            If Slot < Count - 1 Then RightKind = Tokens(Slot + 1).KindText
            If LeftKind = "member" Then Continue For
            Dim As Integer ProtectedLeft = (LeftKind = "open" OrElse LeftKind = "index-open" OrElse LeftKind = "comma")
            Dim As Integer ProtectedRight = (RightKind = "close" OrElse RightKind = "index-close" OrElse RightKind = "comma")
            If ProtectedLeft AndAlso ProtectedRight Then Continue For
            If LeftKind = "arithmetic" OrElse LeftKind = "sign" OrElse LeftKind = "comparison" OrElse LeftKind = "unary" OrElse _
               RightKind = "arithmetic" OrElse RightKind = "sign" OrElse RightKind = "comparison" OrElse RightKind = "unary" Then Risk Or= 2
        End If
    Next Slot
    If Depth <> 0 Then Return 0
    Return Risk
End Function

Private Function MacroParenInputs(ByVal DefinitionRow As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As UByte
    Dim As LongInt SymbolId = Schema27Number(DefinitionRow, 2)
    Dim As String DefinitionText = Schema27Value(DefinitionRow, 1)
    Dim As LongInt PropertyRow = Schema27Find("K", "symbol", LTrim(Str(SymbolId)), "macro-replacement-tokens:" + DefinitionText)
    If PropertyRow = 0 OrElse Schema27Rows(PropertyRow).ModuleOrdinal <> Schema27Rows(DefinitionRow).ModuleOrdinal Then
        FailureText = "macro replacement token witness is missing": Return 0
    End If
    Dim As String Payload, Encoded = Schema27Value(PropertyRow, 4)
    If Len(Encoded) > 65536 OrElse FblintSemanticDecodeField(Encoded, Payload) = 0 Then
        FailureText = "macro replacement token payload is invalid": Return 0
    End If
    WorkLeft -= Len(Payload)
    If WorkLeft < 0 Then FailureText = "macro replacement token budget exceeded": Return 0
    Dim As LongInt Position = 1, Count, ParameterCount
    Dim As String VersionText = MacroParenField(Payload, Position), StatusText = MacroParenField(Payload, Position)
    If VersionText <> "1" OrElse FblintParseSemanticInteger(MacroParenField(Payload, Position), Count) = 0 OrElse _
       FblintParseSemanticInteger(MacroParenField(Payload, Position), ParameterCount) = 0 Then
        FailureText = "macro replacement token header is invalid": Return 0
    End If
    If Count > 1024 OrElse ParameterCount > 256 OrElse ParameterCount <> Schema27Number(DefinitionRow, 7) Then
        FailureText = "macro replacement definition shape disagrees": Return 0
    End If
    If StatusText = "unsupported" Then
        If Count <> 0 OrElse Position <> Len(Payload) + 2 Then FailureText = "unsupported macro token witness has entries"
        Return 0
    End If
    If StatusText <> "complete" OrElse InStr(Schema27Value(DefinitionRow, 6), "callback") Then
        FailureText = "macro replacement token status is invalid": Return 0
    End If
    Dim As MacroParenToken Tokens(0 To 1023)
    Dim As LongInt Seen(0 To 255), Expected(0 To 255)
    For Slot As LongInt = 0 To Count - 1
        Dim As LongInt Dtype
        With Tokens(Slot)
            .KindText = MacroParenField(Payload, Position)
            Select Case .KindText
            Case "open", "close", "index-open", "index-close", "comma", "separator", "member", "arithmetic", "sign", _
                 "comparison", "unary", "call", "number", "string", "identifier", "keyword", "other"
            Case Else: FailureText = "macro replacement token category is invalid": Return 0
            End Select
            If FblintParseSemanticInteger(MacroParenField(Payload, Position), .FormalNumber) = 0 OrElse _
               FblintParseSemanticInteger(MacroParenField(Payload, Position), Dtype) = 0 Then
                FailureText = "macro replacement token value is invalid": Return 0
            End If
            If .FormalNumber > ParameterCount OrElse Dtype > 255 OrElse _
               (.FormalNumber > 0 AndAlso .KindText <> "identifier") OrElse (.KindText <> "number" AndAlso Dtype <> 0) Then
                FailureText = "macro replacement token identity is invalid": Return 0
            End If
            If .FormalNumber > 0 Then Seen(.FormalNumber - 1) += 1
        End With
    Next Slot
    If Position <> Len(Payload) + 2 Then FailureText = "macro replacement token arity is invalid": Return 0
    ' Match every native formal occurrence against the already accepted MT
    ' definition graph. Names and lowered expression shapes are not substitutes.
    For Ordinal As LongInt = 0 To 32768
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "macro replacement piece budget exceeded": Return 0
        Dim As LongInt PieceRow = Schema27Find("MT", DefinitionText, "body", LTrim(Str(Ordinal)))
        If PieceRow = 0 Then Exit For
        If Ordinal = 32768 Then FailureText = "macro replacement piece limit exceeded": Return 0
        If Schema27Value(PieceRow, 3) = "parameter-reference" Then
            Dim As LongInt FormalNumber = Schema27Number(PieceRow, 4)
            If FormalNumber < 0 OrElse FormalNumber >= ParameterCount Then FailureText = "macro formal declaration is invalid": Return 0
            Expected(FormalNumber) += 1
        ElseIf Schema27Value(PieceRow, 3) = "stringify-reference" OrElse Schema27Number(PieceRow, 5) <> 0 Then
            FailureText = "opaque macro piece was marked token-complete": Return 0
        End If
    Next Ordinal
    For FormalNumber As LongInt = 0 To ParameterCount - 1
        If Seen(FormalNumber) <> Expected(FormalNumber) Then FailureText = "macro formal occurrences disagree": Return 0
    Next FormalNumber
    Return MacroParenRisk(Tokens(), Count)
End Function

Sub RunSemanticMacroParenthesesChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse RuleIsEnabled("FBL-PP-001", "preproc") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        If Options.RequireSemantic OrElse SelectedRuleCount > 0 Then _
            RecordAnalysisFailure "fb-linter: macro parentheses require complete compiler facts for " + RootPath
        Exit Sub
    End If
    Dim As LongInt WorkLeft = FormalSpanWorkBudget(), ByteCount, ModuleCount = Schema27Count("M")
    Dim As String FailureText, SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), Closed(), Observed()
    Dim As UByte Risks()
    ReDim Closed(0 To ModuleCount), Observed(0 To ModuleCount), Risks(0 To Schema27RowCount)
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        Closed(ModuleOrdinal) = -1
        If ExpressionReceiptCapability(ModuleOrdinal, "macro-replacement-tokens") = 0 Then
            RecordAnalysisFailure "fb-linter: macro-replacement-tokens are unavailable for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
        If Left(KeyText, Len("macro-replacement-count:")) = "macro-replacement-count:" Then
            Dim As LongInt ModuleRow = Schema27Find("M", Mid(KeyText, Len("macro-replacement-count:") + 1))
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse ModuleRow = 0 OrElse _
               Schema27Rows(ModuleRow).ModuleOrdinal <> ModuleOrdinal OrElse Closed(ModuleOrdinal) <> -1 OrElse _
               FblintParseSemanticInteger(Schema27Value(RowIndex, 4), Closed(ModuleOrdinal)) = 0 Then
                FailureText = "macro replacement count witness is invalid": Exit Do
            End If
        ElseIf Left(KeyText, Len("macro-replacement-tokens:")) = "macro-replacement-tokens:" Then
            Dim As LongInt DefinitionRow = Schema27Find("MD", Mid(KeyText, Len("macro-replacement-tokens:") + 1))
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse DefinitionRow = 0 OrElse _
               Schema27Rows(DefinitionRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Value(DefinitionRow, 2) <> Schema27Value(RowIndex, 2) Then
                FailureText = "orphan macro replacement token witness": Exit Do
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("MD")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0 AndAlso WorkLeft >= 0
        Observed(Schema27Rows(RowIndex).ModuleOrdinal) += 1
        Risks(RowIndex) = MacroParenInputs(RowIndex, WorkLeft, FailureText)
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        If Closed(ModuleOrdinal) <> Observed(ModuleOrdinal) Then FailureText = "macro replacement definition count disagrees": Exit For
    Next ModuleOrdinal
    Dim As Integer FileCount
    If Len(FailureText) = 0 Then
        If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 AndAlso Len(FailureText) = 0 Then _
            FailureText = "macro parentheses source verification failed"
    End If
    Dim As PrivateUseFinding Pending()
    Dim As LongInt PendingCount
    ReDim Pending(0 To 31)
    RowIndex = Schema27First("ML")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As String ActionText = Schema27Value(RowIndex, 3)
        If ActionText = "define" OrElse ActionText = "identical" Then
            Dim As LongInt DefinitionRow = Schema27Find("MD", Schema27Value(RowIndex, 2))
            If DefinitionRow > 0 AndAlso Risks(DefinitionRow) <> 0 Then
                Dim As LongInt LocationRow = Schema27Find("LOC", "macro-lifetime", Schema27Value(RowIndex, 1), "range")
                Dim As FormalSpanFinding Site
                Dim As String AnchorText
                If UnusedRoundingLocation(LocationRow, Site, AnchorText, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                Dim As Integer IsStatement = MacroParenSourceLooksLikeStatement(LocationRow, _
                    SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText)
                If Len(FailureText) Then Exit Do
                If IsStatement = 0 AndAlso CompilerPolicySdkSource(Site.Path) = 0 Then _
                    PrivateUseAppend Pending(), PendingCount, Site, "FBL-PP-001", _
                    "macro replacement expression or parameter use lacks protective parentheses; caller expressions can change its precedence.", WorkLeft
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 Then FailureText = "macro parentheses traversal budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: macro parentheses publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText, "preproc"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_macro_parentheses.bi
