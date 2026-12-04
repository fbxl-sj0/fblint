' Project: fb-linter explicit declaration visibility
' File: fb_linter_procedure_type_rules.bi
' Purpose: Review native access choices on routines, properties, enums and UDTs.
' Responsibilities: Original declarations, inherited sections and atomic reporting.
' This file intentionally does NOT infer privacy from names or rewrite access/ABI.
#Ifndef FB_LINTER_PROCEDURE_TYPE_RULES_BI
#Define FB_LINTER_PROCEDURE_TYPE_RULES_BI

Private Function VisibilityQbDialect(ByVal StatementRow As LongInt) As Integer
    Dim As String ContextId = Schema27Value(StatementRow, 6)
    Return Schema27Value(Schema27Find("OPT", ContextId, "compiler", "lang"), 4) = "3"
End Function

Private Function VisibilityOwner(ByVal SymbolRow As LongInt) As LongInt
    ' S retains declaration ownership before signature/name projection. A
    ' method definition inherits its TYPE prototype's access, not body syntax.
    Return Schema27Find("S", Schema27Value(SymbolRow, 11))
End Function

Private Function VisibilityImplicitSection(ByVal OwnerRow As LongInt, ByVal StatementRow As LongInt, _
    Bodies() As AggregateBodyInput, BodyBySymbol() As Long, Accesses() As AggregateAccessInput, _
    ByRef IsImplicit As Integer, ByRef FailureText As String) As Integer
    IsImplicit = 0
    Dim As LongInt Slot = BodyBySymbol(OwnerRow)
    If Slot = 0 Then FailureText = "visibility owner has no complete TYPE body": Return 0
    With Bodies(Slot)
        If Schema27Value(Schema27Find("U", Schema27Value(OwnerRow, 1)), 2) = "union" Then Return -1
        If StatementRow <= .StatementRow Then FailureText = "visibility member precedes its TYPE body": Return 0
        If .AccessCount = 0 Then
            IsImplicit = -1
        Else
            ' Every later section is explicit too. Only the prefix before
            ' the first section inherits the TYPE's implicit PUBLIC default.
            IsImplicit = StatementRow < Accesses(.FirstAccess + 1).StatementRow
        End If
    End With
    Return -1
End Function

Private Function VisibilityQueue(ByRef WrittenName As String, ByVal LocationRow As LongInt, _
    ByVal MacroId As LongInt, ByRef MessageText As String, Pending() As OriginalNameFinding, _
    ByRef PendingCount As Integer, SourceBytes() As String, VerifiedFiles() As LongInt, _
    ByVal FileCount As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If PendingCount >= FBLINT_MAX_SEMANTIC_SYMBOL_TYPES Then FailureText = "visibility finding limit exceeded": Return 0
    Dim As FormalSpanFinding Site(0 To 0)
    Site(0).NameText = UCase(WrittenName)
    If MacroId > 0 Then
        If DeniedApiMacroSite(MacroId, LocationRow, Site(0).NameText, WorkLeft, FailureText) = 0 Then Return 0
    End If
    ' The native name receipt is already checked against S. The shared source
    ' verifier can therefore compare FBC's accepted128-character identity when
    ' the compiler warned about truncating a longer physical identifier.
    If LocationRow = 0 OrElse DeniedNameAtLocation(LocationRow, 0, Site(), SourceBytes(), VerifiedFiles(), _
       FileCount, WorkLeft, FailureText, 0, 128) = 0 Then Return 0
    If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2)
    With Pending(PendingCount)
        .Site = Site(0): .RuleId = "FBL-DECL-019": .MessageText = MessageText
        If MacroId > 0 Then .MessageText += " Anchored to the introducing macro invocation."
    End With
    PendingCount += 1
    Return -1
End Function

Sub RunProcedureTypeChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled("FBL-DECL-019", "decl") = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse Schema27CurrentProducerAvailable() = 0 OrElse Schema27FactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: explicit visibility requires complete compiler facts for " + RootPath: Exit Sub
    End If
    Dim As String Features(0 To 5) = {"procedure-typing-inputs", "procedure-callback-inputs", _
        "procedure-declaration-spellings", "type-declaration-spellings", "aggregate-access-sections", "macro-reference-origins"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Slot As Integer = 0 To 5
            If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), Features(Slot)), 3) <> "available" Then
                RecordAnalysisFailure "fb-linter: explicit visibility inputs are unavailable for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    Dim As ProcedureTypeInput Headers()
    Dim As ProcedureAbiInput AbiHeaders()
    Dim As CallbackConventionInput Callbacks()
    Dim As AggregateBodyInput Bodies()
    Dim As AggregateAccessInput Accesses()
    Dim As TypeDeclarationSpelling Types()
    Dim As LongInt HeaderCount, AbiCount, CallbackCount, BodyCount, AccessCount, TypeCount
    If IndexProcedureTypes(Headers(), HeaderCount) = 0 OrElse _
       IndexProcedureCallbacks(AbiHeaders(), AbiCount, Callbacks(), CallbackCount) = 0 OrElse _
       IndexAggregateAccess(Bodies(), BodyCount, Accesses(), AccessCount) = 0 OrElse _
       IndexTypeDeclarationSpellings(Types(), TypeCount) = 0 OrElse HeaderCount <> AbiCount Then
        RecordAnalysisFailure "fb-linter: explicit visibility declaration closure is incomplete for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = ORIGINAL_NAME_WORK_LIMIT, ByteCount
    Dim As String FailureText
    If Schema27RowCount > WorkLeft Then RecordAnalysisFailure "fb-linter: visibility row budget exceeded for " + RootPath: Exit Sub
    Dim As Long AbiByStatement(), BodyBySymbol()
    ReDim AbiByStatement(0 To Schema27RowCount): ReDim BodyBySymbol(0 To Schema27RowCount)
    For Slot As LongInt = 1 To AbiCount
        With AbiHeaders(Slot)
            If AbiByStatement(.StatementRow) <> 0 Then FailureText = "repeated visibility procedure occurrence": Exit For
            AbiByStatement(.StatementRow) = CLng(Slot)
        End With
    Next Slot
    For Slot As LongInt = 1 To BodyCount
        With Bodies(Slot)
            If BodyBySymbol(.SymbolRow) <> 0 Then FailureText = "repeated visibility TYPE body": Exit For
            BodyBySymbol(.SymbolRow) = CLng(Slot)
            Dim As LongInt PreviousStatement = .StatementRow
            For Ordinal As LongInt = 1 To .AccessCount
                WorkLeft -= 1
                Dim As LongInt SectionRow = Accesses(.FirstAccess + Ordinal).StatementRow
                If WorkLeft < 0 OrElse SectionRow <= PreviousStatement Then FailureText = "visibility section order is inconsistent": Exit For
                PreviousStatement = SectionRow
            Next Ordinal
        End With
    Next Slot
    Dim As LongInt NameCount, RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "visibility spelling budget exceeded": Exit Do
        If Left(Schema27Value(RowIndex, 3), Len("procedure-declaration-spelling:")) = "procedure-declaration-spelling:" Then NameCount += 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If NameCount <> HeaderCount Then FailureText = "visibility procedure spelling closure is incomplete"
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount, PendingCount
    Dim As OriginalNameFinding Pending()
    ReDim Pending(0 To 127)
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    For Slot As LongInt = 1 To HeaderCount
        If Len(FailureText) Then Exit For
        WorkLeft -= 1
        With Headers(Slot)
            Dim As LongInt AbiSlot = AbiByStatement(.StatementRow)
            If AbiSlot = 0 Then FailureText = "visibility procedure has no original ABI occurrence": Exit For
            Dim As String SymbolText = Schema27Value(.PropertyRow, 2)
            Dim As String AbiKey = Schema27Value(AbiHeaders(AbiSlot).PropertyRow, 3)
            Dim As String NameKey = "procedure-declaration-spelling:" + Mid(AbiKey, Len("procedure-abi-input:") + 1)
            Dim As LongInt NameRow = Schema27Find("K", "symbol", SymbolText, NameKey)
            If NameRow = 0 OrElse AbiHeaders(AbiSlot).RoleText <> .RoleText OrElse _
               AbiHeaders(AbiSlot).SymbolRow <> .SymbolRow Then FailureText = "visibility procedure identity is inconsistent": Exit For
            If .KindText <> "sub" AndAlso .KindText <> "function" AndAlso .KindText <> "property" Then Continue For
            Dim As String WrittenName = Schema27Value(NameRow, 4), NormalName = UCase(WrittenName)
            If Len(WrittenName) = 0 OrElse PolicyNormalizeName(NormalName, -1) = 0 OrElse _
               NormalName <> UCase(Schema27Value(.SymbolRow, 2)) Then FailureText = "visibility original procedure name is inconsistent": Exit For
            If VisibilityQbDialect(.StatementRow) Then Continue For
            Dim As LongInt OwnerRow = VisibilityOwner(.SymbolRow)
            Dim As LongInt OwnerClass = Schema27Number(OwnerRow, 3)
            Dim As Integer IsImplicit
            Dim As String MessageText
            If OwnerClass = FBLINT_SEMANTIC_SYMBOL_CLASS_NAMESPACE Then
                ' Module DECLARE headers are external prototypes, not the VBA
                ' procedure definitions inspected by this convention.
                If .RoleText <> "definition" OrElse .IsExported Then Continue For
                IsImplicit = .VisibilityText = "default"
                MessageText = "Routine '" + WrittenName + "' omits an explicit Public/Private choice; document its intended scope without changing its current visibility."
            ElseIf OwnerClass = FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT Then
                If .RoleText <> "prototype" Then Continue For
                If VisibilityImplicitSection(OwnerRow, .StatementRow, Bodies(), BodyBySymbol(), Accesses(), IsImplicit, FailureText) = 0 Then Exit For
                MessageText = "Member '" + WrittenName + "' uses its Type's implicit public access; an explicit Public: section documents that existing default."
            Else
                Continue For
            End If
            If IsImplicit Then
                Dim As LongInt LocationRow = Schema27Find("LOC", "source-context", LTrim(Str(AbiHeaders(AbiSlot).SourceId)), AbiKey)
                Dim As LongInt MacroId = Schema27Number(Schema27Find("MR", "symbol", SymbolText, AbiKey), 3)
                VisibilityQueue WrittenName, LocationRow, MacroId, MessageText, Pending(), PendingCount, _
                    SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText
            End If
        End With
    Next Slot
    For Slot As LongInt = 1 To TypeCount
        If Len(FailureText) Then Exit For
        WorkLeft -= 1
        With Types(Slot)
            If .KindText <> "type" AndAlso .KindText <> "union" AndAlso .KindText <> "enum" Then Continue For
            If VisibilityQbDialect(.StatementRow) Then Continue For
            Dim As LongInt OwnerRow = VisibilityOwner(.SymbolRow), OwnerClass = Schema27Number(OwnerRow, 3)
            Dim As Integer IsImplicit
            Dim As String MessageText
            If OwnerClass = FBLINT_SEMANTIC_SYMBOL_CLASS_NAMESPACE Then
                ' Native parser token codes are already checked by the shared
                ' access-section reader: PUBLIC380 and PRIVATE381. These are
                ' accepted header choices, not searches for words in source.
                Dim As LongInt TokenId = Schema27Number(.StatementRow, 9)
                IsImplicit = TokenId <> 380 AndAlso TokenId <> 381
                MessageText = "Declaration of '" + .WrittenName + "' omits an explicit access annotation; document the intended exposure."
                If .KindText <> "enum" Then MessageText += " On FreeBASIC Type/Union declarations, Public/Private annotate intent; namespace and header boundaries determine exposure."
            ElseIf OwnerClass = FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT Then
                If VisibilityImplicitSection(OwnerRow, .StatementRow, Bodies(), BodyBySymbol(), Accesses(), IsImplicit, FailureText) = 0 Then Exit For
                MessageText = "Member type '" + .WrittenName + "' uses its Type's implicit public access; an explicit Public: section documents that existing default."
            Else
                ' Procedure-local types have no module access-modifier choice.
                Continue For
            End If
            If IsImplicit Then VisibilityQueue .WrittenName, .LocationRow, .MacroId, MessageText, Pending(), PendingCount, _
                SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText
        End With
    Next Slot
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "visibility work budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount > 0 Then
        BeginFindingPublicationPlan WorkLeft
        For Slot As Integer = 0 To PendingCount - 1
            With Pending(Slot)
                If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText) = 0 Then Exit For
            End With
        Next Slot
        If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: visibility publication budget exceeded for " + RootPath: Exit Sub
    End If
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText, "decl"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_procedure_type_rules.bi
