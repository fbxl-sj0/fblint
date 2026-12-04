' Project: fb-linter native declaration policies
' File: fb_linter_variable_declaration_rules.bi
' Purpose: Review grouped declarations and omitted variable/parameter types.
' Responsibilities: Compiler grammar membership, native inference and atomic sites.
' This file intentionally does NOT parse headers, resize arrays or choose ABI types.
#Ifndef FB_LINTER_VARIABLE_DECLARATION_RULES_BI
#Define FB_LINTER_VARIABLE_DECLARATION_RULES_BI
#Include Once "fb_linter_native_declaration_inputs.bi"

Private Function VariableAnchorQueue(ByVal LocationRow As LongInt, ByVal MacroId As LongInt, _
    ByRef RuleId As String, ByRef MessageText As String, Pending() As OriginalNameFinding, _
    ByRef PendingCount As Integer, SourceBytes() As String, VerifiedFiles() As LongInt, _
    ByVal FileCount As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If MacroId > 0 Then
        Dim As String MacroName
        If DeniedApiMacroSite(MacroId, LocationRow, MacroName, WorkLeft, FailureText) = 0 Then Return 0
    End If
    If PendingCount >= FBLINT_MAX_SEMANTIC_SYMBOL_TYPES OrElse Schema27Value(LocationRow, 11) <> "mapped" Then
        FailureText = "native declaration anchor is unavailable or exceeds its limit": Return 0
    End If
    Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
    Dim As Integer FileSlot = 1
    Do While FileSlot <= FileCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "native declaration anchor budget exceeded": Return 0
        If VerifiedFiles(FileSlot) = FileRow Then Exit Do
        FileSlot += 1
    Loop
    Dim As LongInt LineValue = Schema27Number(LocationRow, 5), ColumnValue = Schema27Number(LocationRow, 6)
    Dim As LongInt StartByte = Schema27Number(LocationRow, 9), EndByte = Schema27Number(LocationRow, 10)
    If FileRow = 0 OrElse FileSlot > FileCount OrElse LineValue < 1 OrElse LineValue > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
       ColumnValue < 0 OrElse ColumnValue >= CONSTRUCT_METRIC_POSITION_LIMIT Then
        FailureText = "native declaration physical coordinates are invalid": Return 0
    End If
    If StartByte < 0 OrElse EndByte <= StartByte OrElse EndByte > Len(SourceBytes(FileSlot)) Then
        FailureText = "native declaration physical span is invalid": Return 0
    End If
    If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2)
    With Pending(PendingCount)
        .Site.Path = Schema27Value(FileRow, 2): .Site.LineNumber = CInt(LineValue): .Site.ColumnNumber = CInt(ColumnValue + 1)
        .RuleId = RuleId: .MessageText = MessageText
        If MacroId > 0 Then .MessageText += " Anchored to the introducing macro invocation."
    End With
    PendingCount += 1
    Return -1
End Function

Private Function VariableDeclarationQueue(ByVal PropertyRow As LongInt, ByVal SourceId As LongInt, _
    ByVal StatementRow As LongInt, ByVal AtStatement As Integer, ByRef NameText As String, _
    ByRef RuleId As String, ByRef MessageText As String, Pending() As OriginalNameFinding, _
    ByRef PendingCount As Integer, SourceBytes() As String, VerifiedFiles() As LongInt, _
    ByRef FileCount As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As OriginalNameFact Fact
    Fact.NameText = UCase(NameText)
    If AtStatement Then
        Dim As String StatementText = Schema27Value(StatementRow, 1)
        Fact.LocationRow = Schema27Find("LOC", "statement", StatementText, "opening-token")
        Fact.MacroId = Schema27Number(Schema27Find("MR", "statement", StatementText, "start"), 3)
    Else
        Fact.LocationRow = Schema27Find("LOC", "source-context", LTrim(Str(SourceId)), Schema27Value(PropertyRow, 3))
        Fact.MacroId = Schema27Number(Schema27Find("MR", "symbol", Schema27Value(PropertyRow, 2), Schema27Value(PropertyRow, 3)), 3)
    End If
    ' Group anchors are keywords or the first field, not an identifier which
    ' this policy should compare with a synthetic group name.
    If AtStatement OrElse RuleId = "FBL-DECL-016" Then
        Return VariableAnchorQueue(Fact.LocationRow, Fact.MacroId, RuleId, MessageText, Pending(), PendingCount, _
            SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText)
    End If
    Return OriginalNameQueue(Fact, RuleId, MessageText, Pending(), PendingCount, SourceBytes(), _
        VerifiedFiles(), FileCount, WorkLeft, FailureText)
End Function

Private Function VariableFormalQueue(ByRef Item As NativeDeclarationInput, ByRef Group As NativeDeclarationGroup, _
    ByVal Ordinal As LongInt, Pending() As OriginalNameFinding, ByRef PendingCount As Integer, _
    SourceBytes() As String, VerifiedFiles() As LongInt, ByRef FileCount As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As String SymbolText = Schema27Value(Item.SymbolRow, 1)
    Dim As LongInt NameRow = Schema27Find("K", "symbol", SymbolText, "declaration-name")
    If NameRow = 0 Then FailureText = "source parameter has no original name receipt": Return 0
    Dim As OriginalNameFact Fact
    Dim As String NameText = Schema27Value(NameRow, 4)
    Fact.NameText = UCase(NameText)
    Dim As String DeclarationId = Schema27Value(Schema27Find("K", "symbol", SymbolText, "formal-declaration"), 4)
    If Len(DeclarationId) AndAlso DeclarationId <> "0" Then
        Dim As LongInt OwnerStatement = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "declaration", DeclarationId), 3))
        If OwnerStatement <> Group.StatementRow Then FailureText = "source formal belongs to a different parsed signature": Return 0
        Fact.LocationRow = Schema27Find("LOC", "declaration", DeclarationId, "range")
        Fact.MacroId = Schema27Number(Schema27Find("MR", "declaration", DeclarationId, "name"), 3)
    End If
    If Fact.LocationRow = 0 Then Fact.LocationRow = Schema27Find("LOC", "symbol", SymbolText, "formal-range")
    If Fact.MacroId = 0 AndAlso Schema27Value(Fact.LocationRow, 11) <> "mapped" Then
        Fact.MacroId = Schema27Number(Schema27Find("MR", "symbol", SymbolText, "formal-name"), 3)
        If Fact.MacroId = 0 Then Fact.MacroId = Schema27Number(Schema27Find("MR", "symbol", SymbolText, "formal-start"), 3)
    End If
    Dim As String MessageText = "Source parameter"
    If Len(NameText) Then
        MessageText += " '" + NameText + "'"
    Else
        MessageText += " at slot " + LTrim(Str(Ordinal))
    End If
    MessageText += " relies on an omitted type; state the intended AS type or supported suffix."
    If Len(NameText) = 0 Then Return VariableAnchorQueue(Fact.LocationRow, Fact.MacroId, "FBL-DECL-021", _
        MessageText, Pending(), PendingCount, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText)
    Return OriginalNameQueue(Fact, "FBL-DECL-021", MessageText, Pending(), PendingCount, _
        SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText)
End Function

Sub RunVariableDeclarationChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 Then Exit Sub
    Dim As Integer CheckGroups = (Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso RuleIsEnabled("FBL-DECL-016", "decl")
    Dim As Integer CheckTypes = SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-DECL-021", "decl")
    If CheckGroups = 0 AndAlso CheckTypes = 0 Then Exit Sub
    Dim As String FailureText
    If Schema27CurrentProducerAvailable() = 0 OrElse Schema27FactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: variable declarations require complete compiler facts for " + RootPath: Exit Sub
    End If
    Dim As String Features(0 To 4) = {"declaration-typing-inputs", "native-declarator-lists", _
        "source-formal-list-closure", "macro-expansions", "macro-reference-origins"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Slot As Integer = 0 To 4
            If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), Features(Slot)), 3) <> "available" Then
                RecordAnalysisFailure "fb-linter: complete native declaration inputs are unavailable for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    Dim As DeclarationInputGroup OldGroups()
    Dim As DeclarationTypeInput OldInputs()
    Dim As NativeDeclarationGroup Groups()
    Dim As NativeDeclarationInput Inputs()
    Dim As LongInt OldGroupCount, OldInputCount, GroupCount, InputCount
    Dim As Long OldGroupSlots()
    ReDim OldGroupSlots(0 To Schema27RowCount)
    Dim As LongInt WorkLeft = FormalSpanWorkBudget()
    If IndexDeclarationTypes(OldGroups(), OldGroupCount, OldInputs(), OldInputCount) = 0 OrElse _
       IndexNativeDeclarations(Groups(), GroupCount, Inputs(), InputCount, WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then FailureText = "native declaration lists are incomplete or inconsistent"
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    ' The older typing groups independently enumerate every ordinary storage
    ' declaration. They must agree with the new action-aware list, so losing an
    ' entire list cannot silently turn a declaration into an unreviewed resize.
    Dim As UByte StorageSeen()
    ReDim StorageSeen(0 To Schema27RowCount)
    For Slot As LongInt = 1 To OldGroupCount
        OldGroupSlots(OldGroups(Slot).StatementRow) = CLng(Slot)
    Next Slot
    For Slot As LongInt = 1 To GroupCount
        With Groups(Slot)
            If .KindText <> "storage" Then Continue For
            Dim As LongInt OldSlot = OldGroupSlots(.StatementRow)
            If OldSlot = 0 OrElse StorageSeen(.StatementRow) <> 0 Then FailureText = "storage list ownership is incomplete": Exit For
            StorageSeen(.StatementRow) = 1
            If OldGroups(OldSlot).KindText = "const" OrElse OldGroups(OldSlot).KindText = "var" OrElse _
               OldGroups(OldSlot).Count <> .Count OrElse OldGroups(OldSlot).OwnerId <> Schema27Number(.OwnerRow, 1) Then
                FailureText = "storage and original declaration groups disagree": Exit For
            End If
            For Ordinal As LongInt = 1 To .Count
                WorkLeft -= 1
                Dim As LongInt NewInput = .Offset + Ordinal, OldInput = OldGroups(OldSlot).Offset + Ordinal
                If WorkLeft < 0 OrElse Inputs(NewInput).SymbolRow <> OldInputs(OldInput).SymbolRow OrElse _
                   Inputs(NewInput).WrittenType <> OldInputs(OldInput).WrittenType OrElse _
                   Inputs(NewInput).SourceId <> OldInputs(OldInput).SourceId Then
                    FailureText = "storage action input disagrees with accepted declaration typing": Exit For
                End If
            Next Ordinal
            If Len(FailureText) Then Exit For
        End With
    Next Slot
    For Slot As LongInt = 1 To OldGroupCount
        With OldGroups(Slot)
            If .KindText <> "const" AndAlso .KindText <> "var" AndAlso StorageSeen(.StatementRow) = 0 Then _
                FailureText = "accepted storage declaration has no action-aware list"
        End With
    Next Slot
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount, PendingCount
    Dim As OriginalNameFinding Pending()
    ReDim Pending(0 To 31)
    DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    For Slot As LongInt = 1 To OldGroupCount
        If Len(FailureText) Then Exit For
        With OldGroups(Slot)
            If .KindText <> "const" AndAlso .KindText <> "var" Then Continue For
            Dim As Integer MixedHit = .KindText = "dim" AndAlso .HasImplicit AndAlso .HasExplicit
            Dim As Integer InitializerHit = .KindText = "dim" AndAlso .Count > 1 AndAlso .HasInitializer
            Dim As Integer HasInferredMember = 0
            For Ordinal As LongInt = 1 To .Count
                WorkLeft -= 1
                If WorkLeft < 0 Then FailureText = "native declaration policy budget exceeded": Exit For
                If OldInputs(.Offset + Ordinal).WrittenType = "inferred" Then HasInferredMember = -1
            Next Ordinal
            If Len(FailureText) Then Exit For
            ' VAR declarations infer their members' types and stay outside this style policy.
            If CheckGroups AndAlso .Count > 1 AndAlso HasInferredMember = 0 AndAlso _
               (MixedHit = 0 OrElse RuleIsEnabled("FBL-DECL-001", "decl") = 0) AndAlso _
               (InitializerHit = 0 OrElse RuleIsEnabled("FBL104", "readability") = 0) Then
                Dim As String EmptyName, GroupMessage = "source statement declares multiple symbols, including '" + _
                    Schema27Value(OldInputs(.Offset + 1).SymbolRow, 2) + "'; review one declaration per statement if the project prefers that style."
                VariableDeclarationQueue .PropertyRow, 0, .StatementRow, -1, EmptyName, "FBL-DECL-016", _
                    GroupMessage, _
                    Pending(), PendingCount, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText
            End If
        End With
    Next Slot
    For Slot As LongInt = 1 To OldInputCount
        If Len(FailureText) Then Exit For
        With OldInputs(Slot)
            If CheckTypes = 0 OrElse OldGroups(.GroupSlot).KindText <> "var" OrElse _
               (.WrittenType <> "implicit" AndAlso .WrittenType <> "inferred") Then Continue For
            Dim As String NameText = Schema27Value(.SymbolRow, 2), MessageText
            If .WrittenType = "inferred" Then
                MessageText = "VAR '" + NameText + "' explicitly requests inferred typing; use a typed DIM declaration only when the project requires written types."
            Else
                MessageText = "source variable '" + NameText + "' relies on a legacy default type; state the intended AS type or supported suffix."
            End If
            VariableDeclarationQueue .PropertyRow, .SourceId, OldGroups(.GroupSlot).StatementRow, 0, NameText, _
                "FBL-DECL-021", MessageText, Pending(), PendingCount, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText
        End With
    Next Slot
    For Slot As LongInt = 1 To GroupCount
        If Len(FailureText) Then Exit For
        With Groups(Slot)
            Dim As LongInt DeclarationCount
            Dim As String FirstDeclaredName
            For Ordinal As LongInt = 1 To .Count
                WorkLeft -= 1
                If WorkLeft < 0 Then FailureText = "native declaration policy budget exceeded": Exit For
                Dim As LongInt InputSlot = .Offset + Ordinal
                With Inputs(InputSlot)
                    If .IsDeclaration Then
                        DeclarationCount += 1
                        If Len(FirstDeclaredName) = 0 Then FirstDeclaredName = Schema27Value(.SymbolRow, 2)
                    End If
                    If CheckTypes = 0 OrElse .IsDeclaration = 0 OrElse .WrittenType <> "implicit" Then Continue For
                    If Groups(Slot).KindText = "signature" Then
                        VariableFormalQueue Inputs(InputSlot), Groups(Slot), Ordinal, Pending(), PendingCount, _
                            SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText
                    Else
                        Dim As String NameText = Schema27Value(.SymbolRow, 2)
                        VariableDeclarationQueue .PropertyRow, .SourceId, Groups(Slot).StatementRow, 0, NameText, _
                            "FBL-DECL-021", "source declaration creates variable '" + NameText + "' with a legacy default type; state the intended type.", _
                            Pending(), PendingCount, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText
                    End If
                    If Len(FailureText) Then Exit For
                End With
            Next Ordinal
            If Len(FailureText) Then Exit For
            If .KindText = "storage" Then
                Dim As LongInt OldSlot = OldGroupSlots(.StatementRow)
                If OldSlot = 0 Then FailureText = "storage declaration has no original typing group": Exit For
                With OldGroups(OldSlot)
                    If .KindText = "dim" Then
                        If (.HasImplicit AndAlso .HasExplicit AndAlso RuleIsEnabled("FBL-DECL-001", "decl")) OrElse _
                           (.Count > 1 AndAlso .HasInitializer AndAlso RuleIsEnabled("FBL104", "readability")) Then Continue For
                    End If
                End With
            End If
            If CheckGroups AndAlso .KindText = "storage" AndAlso DeclarationCount > 1 Then
                Dim As String EmptyName, GroupMessage = "source statement declares multiple symbols, including '" + _
                    FirstDeclaredName + "'; review one declaration per statement if the project prefers that style."
                VariableDeclarationQueue .PropertyRow, .SourceId, .StatementRow, IIf(.KindText = "field", 0, -1), _
                    EmptyName, "FBL-DECL-016", GroupMessage, _
                    Pending(), PendingCount, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText
            End If
        End With
    Next Slot
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount > 0 Then
        BeginFindingPublicationPlan WorkLeft
        For Slot As Integer = 0 To PendingCount - 1
            With Pending(Slot)
                If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText) = 0 Then Exit For
            End With
        Next Slot
        If FinishFindingPublicationPlan() = 0 Then
            RecordAnalysisFailure "fb-linter: native declaration publication budget exceeded for " + RootPath: Exit Sub
        End If
    End If
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText, "decl"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_variable_declaration_rules.bi
