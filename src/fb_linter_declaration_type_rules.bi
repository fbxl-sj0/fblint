' Project: fb-linter declaration policy
' File: fb_linter_declaration_type_rules.bi
' Purpose: Review accepted declaration typing and grouped storage statements.
' Responsibilities: Compiler grammar choices, existing policies and honest sites.
' This file intentionally does NOT reconstruct source headers or infer types.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_DECLARATION_TYPE_RULES_BI
#Define FB_LINTER_DECLARATION_TYPE_RULES_BI

Private Function DeclarationTypeCoordinates(ByVal RowIndex As LongInt, ByVal LineField As Integer, _
    ByVal ColumnField As Integer, ByRef SiteLine As Integer, ByRef SiteColumn As Integer) As Integer
    Dim As LongInt LineValue = Schema27Number(RowIndex, LineField), ColumnValue = Schema27Number(RowIndex, ColumnField)
    If LineValue < 1 OrElse LineValue > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
       ColumnValue < 0 OrElse ColumnValue >= CONSTRUCT_METRIC_POSITION_LIMIT Then
        SiteLine = 0: Return 0
    End If
    SiteLine = CInt(LineValue): SiteColumn = CInt(ColumnValue + 1)
    Return -1
End Function

Type DeclarationTypeFinding
    StatementRow As LongInt
    InputSlot As LongInt
    FormalRow As LongInt
    RuleId As String
    MessageText As String
End Type

Private Sub DeclarationTypeSite(ByVal PropertyRow As LongInt, ByVal SourceId As LongInt, _
    ByVal HeaderRow As LongInt, ByRef RootPath As String, ByRef SitePath As String, _
    ByRef SiteLine As Integer, ByRef SiteColumn As Integer, ByVal SymbolLocation As Integer = 0)
    Dim As String LocationRole = Schema27Value(PropertyRow, 3)
    If SymbolLocation Then LocationRole += ":" + Schema27Value(PropertyRow, 2)
    Dim As LongInt LocationRow = Schema27Find("LOC", "source-context", LTrim(Str(SourceId)), LocationRole)
    Dim As LongInt SourceRow = Schema27Find("SRC", LTrim(Str(SourceId)))
    EmptyBodyReportSite RootPath, HeaderRow, SitePath, SiteLine, SiteColumn
    If LocationRow > 0 AndAlso SourceRow > 0 Then
        Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
        If FileRow = 0 Then Exit Sub
        SitePath = Schema27Value(FileRow, 2)
        DeclarationTypeCoordinates LocationRow, 5, 6, SiteLine, SiteColumn
        Exit Sub
    End If
    Dim As LongInt MacroRow = Schema27Find("MI", Schema27Value(Schema27Find("MR", "symbol", _
        Schema27Value(PropertyRow, 2), Schema27Value(PropertyRow, 3)), 3))
    Dim As LongInt StepsLeft = Schema27Count("MI")
    Do While MacroRow > 0 AndAlso StepsLeft > 0
        StepsLeft -= 1
        If Schema27Number(MacroRow, 9) = 1 Then
            SitePath = Schema27Value(MacroRow, 10)
            DeclarationTypeCoordinates MacroRow, 11, 12, SiteLine, SiteColumn
            Exit Do
        End If
        MacroRow = Schema27Find("MI", Schema27Value(MacroRow, 2))
    Loop
End Sub

Private Sub AddDeclarationTypeFinding(Pending() As DeclarationTypeFinding, ByRef Count As LongInt, _
    ByVal StatementRow As LongInt, ByVal InputSlot As LongInt, ByVal FormalRow As LongInt, _
    ByRef RuleId As String, ByRef MessageText As String)
    If Count < 0 Then Exit Sub
    If Count >= UBound(Pending) Then
        RecordAnalysisFailure "fb-linter: declaration finding capacity exceeded"
        Count = -1: Exit Sub
    End If
    Count += 1
    With Pending(Count)
        .StatementRow = StatementRow: .InputSlot = InputSlot: .FormalRow = FormalRow
        .RuleId = RuleId: .MessageText = MessageText
    End With
End Sub

Sub RunDeclarationTypeChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SemanticDeclarationTypeRulesEnabled() = 0 Then Exit Sub
    ' Constants, hints and variable groups have independent input contracts.
    ' This owner retains mixed-type, initialized-group and formal-type advice.
    If SelectedRuleCount > 0 Then
        If RuleIsEnabled("FBL104", "readability") = 0 AndAlso _
           RuleIsEnabled("FBL-DECL-001", "decl") = 0 Then Exit Sub
    End If
    If CompilerConstructMetricsAvailable() = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "declaration-typing-inputs"), 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: declaration typing inputs are unavailable for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As DeclarationInputGroup Groups()
    Dim As DeclarationTypeInput Inputs()
    Dim As LongInt GroupCount, InputCount
    If IndexDeclarationTypes(Groups(), GroupCount, Inputs(), InputCount) = 0 Then
        RecordAnalysisFailure "fb-linter: declaration typing inputs are incomplete for " + RootPath: Exit Sub
    End If
    Dim As DeclarationTypeFinding Pending()
    Dim As LongInt PendingCount
    ReDim Pending(0 To 3 * GroupCount + InputCount + Schema27Count("K"))
    For Slot As LongInt = 1 To GroupCount
        With Groups(Slot)
            Dim As Integer MixedHit = .KindText = "dim" AndAlso .HasImplicit AndAlso .HasExplicit
            Dim As Integer InitializerHit = .KindText = "dim" AndAlso .Count > 1 AndAlso .HasInitializer
            If MixedHit AndAlso RuleIsEnabled("FBL-DECL-001", "decl") Then
                AddDeclarationTypeFinding Pending(), PendingCount, .StatementRow, 0, 0, "FBL-DECL-001", _
                    "declaration mixes compiler-confirmed implicit and explicit types."
            End If
            If InitializerHit AndAlso RuleIsEnabled("FBL104", "readability") Then
                AddDeclarationTypeFinding Pending(), PendingCount, .StatementRow, 0, 0, "FBL104", _
                    "Multiple declarations with concrete initialization are harder to review."
            End If

        End With
    Next Slot
    ' Reporting deduplicates included roots. Bound its comparisons before
    ' publishing anything, so a pathological input cannot leave half a batch.
    If PendingCount < 0 Then Exit Sub
    If PendingCount > 0 AndAlso PendingCount > DECLARATION_INPUT_WORK_LIMIT \ _
       (CLngInt(FindingHashMaximumBucketCount) + PendingCount) Then
        RecordAnalysisFailure "fb-linter: declaration publication budget exceeded for " + RootPath: Exit Sub
    End If
    For Slot As LongInt = 1 To PendingCount
        Dim As String SitePath = RootPath
        Dim As Integer SiteLine, SiteColumn = 1
        With Pending(Slot)
            If .InputSlot > 0 Then
                With Inputs(.InputSlot)
                    DeclarationTypeSite .PropertyRow, .SourceId, Pending(Slot).StatementRow, RootPath, SitePath, SiteLine, SiteColumn
                End With
            ElseIf .FormalRow > 0 Then
                Dim As String SymbolId = Schema27Value(.FormalRow, 2)
                Dim As LongInt DeclarationRow = Schema27Find("DCL", Schema27Value(Schema27Find("K", "symbol", SymbolId, "formal-declaration"), 4))
                If Schema27Number(DeclarationRow, 5) = 1 Then
                    SitePath = Schema27Value(DeclarationRow, 6)
                    DeclarationTypeCoordinates DeclarationRow, 7, 8, SiteLine, SiteColumn
                Else
                    Dim As LongInt MacroRow = Schema27Find("MI", Schema27Value(Schema27Find("MR", "symbol", SymbolId, "formal-name"), 3))
                    If MacroRow = 0 Then MacroRow = Schema27Find("MI", Schema27Value(Schema27Find("MR", "symbol", SymbolId, "formal-start"), 3))
                    Dim As LongInt StepsLeft = Schema27Count("MI")
                    Do While MacroRow > 0 AndAlso StepsLeft > 0
                        StepsLeft -= 1
                        If Schema27Number(MacroRow, 9) = 1 Then
                            SitePath = Schema27Value(MacroRow, 10)
                            DeclarationTypeCoordinates MacroRow, 11, 12, SiteLine, SiteColumn
                            Exit Do
                        End If
                        MacroRow = Schema27Find("MI", Schema27Value(MacroRow, 2))
                    Loop
                End If
            Else
                EmptyBodyReportSite RootPath, .StatementRow, SitePath, SiteLine, SiteColumn
            End If
            If SiteLine < 1 Then Continue For
            Dim As String Category = IIf(.RuleId = "FBL104", "readability", "decl")
            ConstantReportAt SitePath, SiteLine, SiteColumn, .RuleId, .MessageText, Category
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_declaration_type_rules.bi
