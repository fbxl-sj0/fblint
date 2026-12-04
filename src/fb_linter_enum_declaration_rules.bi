' Project: fb-linter
' File: fb_linter_enum_declaration_rules.bi
' Purpose: Review original enum initializer patterns and native duplicate values.
' Responsibilities: Compiler-owned member order, exact values and atomic advice.
' This file intentionally does NOT parse enum bodies or renumber API values.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_ENUM_DECLARATION_RULES_BI
#Define FB_LINTER_ENUM_DECLARATION_RULES_BI

' Declaration bindings identify written enumerator names, including separate
' comma-separated members on one line. Generated bindings instead use the
' parser's member statement and its recorded macro invocation, when present.
Private Function EnumDeclarationPhysicalLocation(ByVal LocationRow As LongInt, _
    ByRef Site As FormalSpanFinding, ByRef FailureText As String) As Integer
    If LocationRow = 0 OrElse Schema27Value(LocationRow, 11) <> "mapped" Then Return -1
    Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
    Dim As LongInt LineValue = Schema27Number(LocationRow, 5), ColumnValue = Schema27Number(LocationRow, 6)
    If FileRow = 0 OrElse LineValue < 1 OrElse LineValue > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
       ColumnValue < 0 OrElse ColumnValue >= CONSTRUCT_METRIC_POSITION_LIMIT Then
        FailureText = "enum declaration physical coordinates are invalid": Return 0
    End If
    Site.Path = Schema27Value(FileRow, 2): Site.LineNumber = CInt(LineValue): Site.ColumnNumber = CInt(ColumnValue + 1)
    Return -1
End Function

Private Function EnumDeclarationSite(ByRef RootPath As String, ByVal SymbolRow As LongInt, _
    ByVal StatementRow As LongInt, Bindings() As Long, ByRef Site As FormalSpanFinding, _
    ByRef FailureText As String) As Integer
    EmptyBodyReportSite RootPath, StatementRow, Site.Path, Site.LineNumber, Site.ColumnNumber
    Return EnumDeclarationPhysicalLocation(Bindings(SymbolRow), Site, FailureText)
End Function

Private Function EnumDeclarationStage(ByRef Site As FormalSpanFinding, ByRef RuleId As String, _
    ByRef MessageText As String, Pending() As FormalSpanFinding, Rules() As String, Messages() As String, _
    ByRef PendingCount As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    WorkLeft -= Len(MessageText) + Len(Site.Path) + 1
    If WorkLeft < 0 Then FailureText = "enum finding storage exceeds work budget": Return 0
    If PendingCount > UBound(Pending) Then
        Dim As LongInt Capacity = (UBound(Pending) + 1) * 2
        ReDim Preserve Pending(0 To Capacity - 1)
        ReDim Preserve Rules(0 To Capacity - 1): ReDim Preserve Messages(0 To Capacity - 1)
    End If
    Pending(PendingCount) = Site: Rules(PendingCount) = RuleId: Messages(PendingCount) = MessageText
    If Site.LineNumber = 0 Then Messages(PendingCount) += " Expanded declaration has no physical reporting range."
    PendingCount += 1
    Return -1
End Function

' -------------------------------------------------------------------------
' Configured initializer policy and native constant atom closure
' -------------------------------------------------------------------------

Private Function EnumPolicyConstantClosure(ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt ModuleCount = Schema27Count("M"), Expected(), Observed()
    Dim As UByte SeenKind(), SeenSymbol()
    ReDim Expected(0 To ModuleCount), Observed(0 To ModuleCount)
    ReDim SeenKind(0 To Schema27RowCount), SeenSymbol(0 To Schema27RowCount)
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        Expected(ModuleOrdinal) = -1
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "parsed-constant-atom-closure"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "parsed-constant-symbols"), 3) <> "available" Then
            FailureText = "enum reference policy requires complete parsed constant atoms": Return 0
        End If
    Next ModuleOrdinal
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "enum constant atom budget exceeded": Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
        If Left(KeyText, Len("parsed-constant-atom-count:")) = "parsed-constant-atom-count:" Then
            Dim As LongInt ModuleRow = Schema27Find("M", Mid(KeyText, Len("parsed-constant-atom-count:") + 1))
            Dim As LongInt SymbolRow = Schema27Find("S", Schema27Value(RowIndex, 2))
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse Schema27Number(SymbolRow, 3) <> 8 OrElse _
               ModuleRow = 0 OrElse Schema27Rows(ModuleRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Rows(SymbolRow).ModuleOrdinal <> ModuleOrdinal OrElse Expected(ModuleOrdinal) <> -1 OrElse _
               EnumInputInteger(Schema27Value(RowIndex, 4), Expected(ModuleOrdinal), 0) = 0 Then
                FailureText = "enum constant atom count is invalid or duplicated": Return 0
            End If
        ElseIf KeyText = "constant-atom-kind" OrElse KeyText = "constant-symbol" Then
            Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 2))
            If Schema27Value(RowIndex, 1) <> "expression" OrElse ExpressionRow = 0 OrElse _
               Schema27Rows(ExpressionRow).ModuleOrdinal <> ModuleOrdinal Then
                FailureText = "enum constant atom is foreign or dangling": Return 0
            End If
            If KeyText = "constant-atom-kind" Then
                If SeenKind(ExpressionRow) OrElse Schema20Choice(Schema27Value(RowIndex, 4), "|named-constant|boolean-literal|") = 0 Then
                    FailureText = "enum constant atom kind is invalid or duplicated": Return 0
                End If
                SeenKind(ExpressionRow) = 1: Observed(ModuleOrdinal) += 1
            Else
                Dim As LongInt SymbolRow = Schema27Find("S", Schema27Value(RowIndex, 4))
                If SeenSymbol(ExpressionRow) OrElse Schema27Number(SymbolRow, 3) <> 2 OrElse _
                   Schema27Rows(SymbolRow).ModuleOrdinal <> ModuleOrdinal Then
                    FailureText = "enum constant atom symbol is invalid or duplicated": Return 0
                End If
                SeenSymbol(ExpressionRow) = 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For RowIndex As LongInt = 1 To Schema27RowCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "enum constant atom closure budget exceeded": Return 0
        If SeenKind(RowIndex) <> SeenSymbol(RowIndex) Then FailureText = "enum constant atom pair is incomplete": Return 0
    Next RowIndex
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        If Expected(ModuleOrdinal) <> Observed(ModuleOrdinal) Then FailureText = "enum constant atom family is incomplete": Return 0
    Next ModuleOrdinal
    Return -1
End Function

Private Function EnumPolicyAtom(ByVal ExpressionRow As LongInt, OriginHeads() As LongInt, _
    NextOrigins() As LongInt, ByRef WorkLeft As LongInt) As LongInt
    ' Parser snapshots and grouping preserve an atom. A computed expression
    ' or cast does not become a direct reference merely because it folds.
    For Depth As Integer = 0 To 128
        WorkLeft -= 1: If WorkLeft < 0 OrElse ExpressionRow = 0 Then Return 0
        Dim As String IdentityText = Schema27Value(ExpressionRow, 1)
        If Schema27Find("K", "expression", IdentityText, "constant-atom-kind") OrElse _
           Schema27Find("K", "expression", IdentityText, "numeric-literal-kind") Then Return ExpressionRow
        If Schema27Find("K", "expression", IdentityText, "original-iif-inputs") OrElse _
           Schema27Find("K", "expression", IdentityText, "size-query-kind") Then Return 0
        Dim As LongInt OperandRow = Schema27Find("EX", IdentityText)
        If OperandRow > 0 Then
            If Schema27Value(OperandRow, 2) <> "group" Then Return 0
            ExpressionRow = Schema27Find("E", Schema27Value(OperandRow, 4))
        Else
            Dim As LongInt Identity = Schema27Number(ExpressionRow, 1), PreviousId
            If Identity < 1 OrElse Identity > UBound(OriginHeads) Then WorkLeft = -1: Return 0
            Dim As LongInt OriginRow = OriginHeads(Identity)
            Do While OriginRow > 0
                WorkLeft -= 1: If WorkLeft < 0 Then Return 0
                If Schema27Number(OriginRow, 4) > PreviousId Then PreviousId = Schema27Number(OriginRow, 4)
                OriginRow = NextOrigins(OriginRow)
            Loop
            If PreviousId = 0 Then Return 0
            ExpressionRow = Schema27Find("E", LTrim(Str(PreviousId)))
        End If
    Next Depth
    WorkLeft = -1: Return 0
End Function

Private Function EnumPolicyIntegerInitializer(ByRef Item As EnumElementInput) As Integer
    If Item.ExplicitInitializer = 0 Then Return 0
    Dim As String IdentityText = Schema27Value(Item.InitializerRow, 1)
    Dim As LongInt ValueRow = Schema27Find("C", "expression", IdentityText)
    Return Schema20Choice(Schema27Value(ValueRow, 3), "|signed|unsigned|")
End Function

Private Function EnumPolicyExplicitZeroLiteral(ByRef Item As EnumElementInput) As Integer
    If EnumPolicyIntegerInitializer(Item) = 0 Then Return 0
    Dim As String IdentityText = Schema27Value(Item.InitializerRow, 1)
    Dim As LongInt SourceRow = Schema27First("H"), LiteralId
    Do While SourceRow > 0
        If Schema27Value(SourceRow, 1) = "expression" AndAlso _
           Schema27Value(SourceRow, 2) = IdentityText AndAlso _
           Schema27Value(SourceRow, 3) = "expression" AndAlso _
           Schema27Value(SourceRow, 5) = "parsed-expression-source" Then
            LiteralId = ValLng(Schema27Value(SourceRow, 4))
            Exit Do
        End If
        SourceRow = Schema27Rows(SourceRow).NextTag
    Loop
    If LiteralId <= 0 Then Return 0
    Dim As LongInt LiteralRow = Schema27Find("E", LTrim(Str(LiteralId)))
    If LiteralRow = 0 OrElse Schema27Rows(LiteralRow).ModuleOrdinal <> Schema27Rows(Item.InitializerRow).ModuleOrdinal Then Return 0
    Dim As String LiteralIdentity = Schema27Value(LiteralRow, 1)
    Dim As LongInt KindRow = Schema27Find("K", "expression", LiteralIdentity, "numeric-literal-kind")
    Dim As LongInt LiteralValueRow = Schema27Find("NT", "expression", LiteralIdentity, "value")
    If KindRow = 0 OrElse Schema27Value(KindRow, 4) <> "integer" OrElse _
       LiteralValueRow = 0 OrElse Schema27Value(LiteralValueRow, 5) <> "0" Then Return 0
    Return -1
End Function

Private Function EnumPolicyValue(ByRef Item As EnumElementInput, ByRef Value As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As LongInt ValueRow = Schema27Find("C", "symbol", Schema27Value(Item.SymbolRow, 1))
    ' FBC stores accepted enumerator values in a signed LongInt before target
    ' expression lowering. Parse that exact payload without host-sized casts.
    Dim As String TextValue = Schema27Value(ValueRow, 4), Magnitude = TextValue
    Dim As String MaximumText = "9223372036854775807"
    If Left(Magnitude, 1) = "-" Then
        Magnitude = Mid(Magnitude, 2): MaximumText = "9223372036854775808"
    End If
    If Schema27Value(ValueRow, 3) <> "signed" OrElse Schema20Decimal(TextValue, -1) = 0 OrElse _
       Len(Magnitude) > Len(MaximumText) OrElse _
       (Len(Magnitude) = Len(MaximumText) AndAlso Magnitude > MaximumText) Then
        FailureText = "enum initializer policy value is unavailable": Return 0
    End If
    Value = ValLng(TextValue)
    Return -1
End Function

Private Function EnumPolicyMessage(ByRef Group As EnumDeclarationInput, Inputs() As EnumElementInput, _
    ByVal GroupSlot As LongInt, MemberGroups() As LongInt, MemberOrdinals() As LongInt, _
    OriginHeads() As LongInt, NextOrigins() As LongInt, ByRef ZeroFirst As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As String
    Dim As LongInt EffectiveCount, ExplicitCount, PreviousValue, CurrentValue
    Dim As Integer AllExplicit = -1, Sequential = -1, AllLaterPowers = -1
    ZeroFirst = 0
    For Ordinal As LongInt = 1 To Group.Count
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "enum initializer policy budget exceeded": Return ""
        Dim As LongInt Slot = Group.Offset + Ordinal
        If Options.EnumAllowReferences AndAlso Inputs(Slot).ExplicitInitializer Then
            Dim As LongInt AtomRow = EnumPolicyAtom(Inputs(Slot).InitializerRow, OriginHeads(), NextOrigins(), WorkLeft)
            Dim As LongInt ReferenceRow = Schema27Find("S", Schema27Value( _
                Schema27Find("K", "expression", Schema27Value(AtomRow, 1), "constant-symbol"), 4))
            If ReferenceRow > 0 AndAlso MemberGroups(ReferenceRow) = GroupSlot AndAlso _
               MemberOrdinals(ReferenceRow) < Ordinal Then Continue For
        End If
        EffectiveCount += 1
        If Inputs(Slot).ExplicitInitializer Then ExplicitCount += 1 Else AllExplicit = 0
        If Options.EnumAllowSequential = 0 Then
            If EnumPolicyIntegerInitializer(Inputs(Slot)) = 0 Then Sequential = 0
            If EnumPolicyValue(Inputs(Slot), CurrentValue, FailureText) = 0 Then Return ""
            If EffectiveCount > 1 Then
                If PreviousValue = &H7FFFFFFFFFFFFFFFLL Then
                    Sequential = 0
                ElseIf CurrentValue <> PreviousValue + 1 Then
                    Sequential = 0
                End If
                ' Preserve the upstream possible-flag exclusion for subsequent
                ' powers of two. Zero and negative values are not powers here.
                If CurrentValue <= 0 Then
                    AllLaterPowers = 0
                Else
                    Dim As ULongInt Bits = CULngInt(CurrentValue)
                    If (Bits And (Bits - 1)) <> 0 Then AllLaterPowers = 0
                End If
            End If
            PreviousValue = CurrentValue
        End If
    Next Ordinal
    If WorkLeft < 0 Then FailureText = "enum initializer provenance budget exceeded": Return ""
    Dim As Integer OnlyFirst = (ExplicitCount = 1 AndAlso Inputs(Group.Offset + 1).ExplicitInitializer)
    If ExplicitCount <> 0 AndAlso AllExplicit = 0 AndAlso OnlyFirst = 0 Then
        Return "Enum mixes explicit and implicit member values; initialize all, only the first, or none."
    End If
    If Options.EnumAllowZeroFirst = 0 AndAlso OnlyFirst AndAlso _
       EnumPolicyExplicitZeroLiteral(Inputs(Group.Offset + 1)) Then
        If EnumPolicyValue(Inputs(Group.Offset + 1), CurrentValue, FailureText) = 0 Then Return ""
        If CurrentValue = 0 Then
            ZeroFirst = -1
            Return "Enum explicitly initializes only its first member to zero; the configured policy prefers implicit zero."
        End If
    End If
    If Options.EnumAllowSequential = 0 AndAlso EffectiveCount > 1 AndAlso Sequential AndAlso AllLaterPowers = 0 Then
        Return "Enum explicitly repeats sequential integer values; the configured policy prefers implicit continuation."
    End If
    Return ""
End Function

' Both policies share the accepted member receipts, but initialization style
' uses original explicitness and duplicate values use target-width constants.
' An ordinary CONST alias cannot become an enumerator through its subtype.
Sub RunEnumDeclarationChecks(ByRef RootPath As String)
    ' Rejected or unsupported models already have a semantic availability
    ' outcome. Ownership checks apply only to an accepted native model.
    If FblintCompilerIsAuthoritative() = 0 OrElse Schema27FactsComplete = 0 Then Exit Sub
    Dim As Integer CheckStyle = RuleIsEnabled("FBL-ENUM-001", "style")
    Dim As Integer CheckDuplicates = (Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso _
        RuleIsEnabled("FBL-ENUM-003", "enum")
    If Options.SemanticAnalysis = 0 OrElse (CheckStyle = 0 AndAlso CheckDuplicates = 0) Then Exit Sub
    Dim As String FailureText
    If CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        FailureText = "enum declaration policies require complete compiler ownership"
    Else
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            If EnumDeclarationInputsAvailable(ModuleOrdinal) = 0 Then
                FailureText = "enum declaration inputs are unavailable in this compiler export": Exit For
            End If
        Next ModuleOrdinal
    End If
    If Len(FailureText) Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
            RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As EnumDeclarationInput Groups()
    Dim As EnumElementInput Inputs()
    Dim As LongInt GroupCount, InputCount, WorkLeft = FormalSpanWorkBudget(), PendingCount
    If IndexEnumDeclarations(Groups(), GroupCount, Inputs(), InputCount) = 0 Then
        RecordAnalysisFailure "fb-linter: enum declaration groups are incomplete for " + RootPath: Exit Sub
    End If
    Dim As Long Bindings()
    ReDim Bindings(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("B"), BindingOrdinal
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "enum declaration lookup exceeds work budget": Exit Do
        BindingOrdinal += 1
        If Schema27Value(RowIndex, 2) = "declaration" Then
            Dim As LongInt SymbolRow = Schema27Subject("symbol", Schema27Value(RowIndex, 1))
            If SymbolRow > 0 AndAlso Bindings(SymbolRow) = 0 Then Bindings(SymbolRow) = CLng(Schema27Find("LOC", "binding", LTrim(Str(BindingOrdinal)), "range"))
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As FormalSpanFinding Pending(), Site
    Dim As String Rules(), Messages()
    ReDim Pending(0 To 31): ReDim Rules(0 To 31): ReDim Messages(0 To 31)
    If CheckStyle AndAlso Len(FailureText) = 0 Then
        Dim As LongInt MemberGroups(), MemberOrdinals(), OriginHeads(), NextOrigins(), MaxExpressionId
        Dim As UByte Unevaluated()
        ReDim MemberGroups(0 To Schema27RowCount), MemberOrdinals(0 To Schema27RowCount)
        If Options.EnumAllowReferences Then
            If EnumPolicyConstantClosure(WorkLeft, FailureText) = 0 Then
                RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
            End If
            ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
        End If
        For GroupSlot As LongInt = 1 To GroupCount
            With Groups(GroupSlot)
                For Ordinal As LongInt = 1 To .Count
                    WorkLeft -= 1
                    If WorkLeft < 0 Then FailureText = "enum reference indexing budget exceeded": Exit For
                    Dim As LongInt MemberRow = Inputs(.Offset + Ordinal).SymbolRow
                    MemberGroups(MemberRow) = GroupSlot: MemberOrdinals(MemberRow) = Ordinal
                Next Ordinal
            End With
        Next GroupSlot
        For GroupSlot As LongInt = 1 To GroupCount
            If Len(FailureText) Then Exit For
            Dim As Integer ZeroFirst
            Dim As String MessageText = EnumPolicyMessage(Groups(GroupSlot), Inputs(), GroupSlot, _
                MemberGroups(), MemberOrdinals(), OriginHeads(), NextOrigins(), ZeroFirst, WorkLeft, FailureText)
            If Len(FailureText) Then Exit For
            If Len(MessageText) = 0 Then Continue For
            With Groups(GroupSlot)
                If ZeroFirst Then
                    Dim As LongInt FirstSlot = .Offset + 1
                    If EnumDeclarationSite(RootPath, Inputs(FirstSlot).SymbolRow, Inputs(FirstSlot).StatementRow, _
                        Bindings(), Site, FailureText) = 0 Then Exit For
                Else
                    EmptyBodyReportSite RootPath, .StatementRow, Site.Path, Site.LineNumber, Site.ColumnNumber
                    Dim As LongInt HeaderLocation = Schema27Find("LOC", "statement", _
                        Schema27Value(.StatementRow, 1), "opening-token")
                    If EnumDeclarationPhysicalLocation(HeaderLocation, Site, FailureText) = 0 Then Exit For
                End If
            End With
            If EnumDeclarationStage(Site, "FBL-ENUM-001", MessageText, Pending(), Rules(), Messages(), _
                PendingCount, WorkLeft, FailureText) = 0 Then Exit For
        Next GroupSlot
    End If
    If CheckDuplicates AndAlso Len(FailureText) = 0 Then
        If EnumBuildValueIndex(Groups(), GroupCount, Inputs(), InputCount, WorkLeft) = 0 Then
            FailureText = "enum member values are incomplete or exceed work budget"
        Else
            Dim As LongInt FirstIndex
            For Index As LongInt = 0 To EnumValueCount - 1
                WorkLeft -= 1
                If WorkLeft < 0 Then FailureText = "enum duplicate review exceeds work budget": Exit For
                Dim As LongInt CurrentIndex = EnumValueOrder(Index)
                If Index = 0 Then FirstIndex = CurrentIndex: Continue For
                With EnumValues(CurrentIndex)
                    If .EnumId <> EnumValues(FirstIndex).EnumId OrElse .ValueText <> EnumValues(FirstIndex).ValueText Then
                        FirstIndex = CurrentIndex: Continue For
                    End If
                    If EnumDeclarationSite(RootPath, .SymbolRow, .StatementRow, Bindings(), Site, FailureText) = 0 Then Exit For
                    Dim As String MessageText = "Enumerator " + ContractSymbols(.SymbolId).NameText + _
                        " has the same compiler-defined value " + .ValueText + " as " + _
                        ContractSymbols(EnumValues(FirstIndex).SymbolId).NameText + _
                        "; confirm that this API alias is intentional before changing any values."
                    If EnumDeclarationStage(Site, "FBL-ENUM-003", MessageText, Pending(), Rules(), Messages(), _
                        PendingCount, WorkLeft, FailureText) = 0 Then Exit For
                End With
            Next Index
        End If
    End If
    EnumValueCount = 0: Erase EnumValues: Erase EnumSummaries: Erase EnumValueOrder
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If PendingCount > 0 AndAlso Len(FailureText) = 0 Then _
        DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount > 0 Then
        BeginFindingPublicationPlan WorkLeft
        For Slot As LongInt = 0 To PendingCount - 1
            If PlanFindingPublication(Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
                Rules(Slot), Messages(Slot)) = 0 Then Exit For
        Next Slot
        If FinishFindingPublicationPlan() = 0 Then
            RecordAnalysisFailure "fb-linter: enum finding publication budget exceeded for " + RootPath: Exit Sub
        End If
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        Dim As String CategoryText = "enum"
        If Rules(Slot) = "FBL-ENUM-001" Then CategoryText = "style"
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            Rules(Slot), Messages(Slot), CategoryText
    Next Slot
End Sub

#EndIf
' end of fb_linter_enum_declaration_rules.bi
