' Project: fb-linter
' File: fb_linter_construct_metrics.bi
' Purpose: Measure structured routine nesting from compiler parser boundaries.
' Responsibilities: Selected-build block ownership, depth and reporting sites.
' This file intentionally does NOT infer reachability, McCabe complexity or
' cognitive complexity, or parse a second approximation of FreeBASIC blocks.
'
' The accepted root owns the schema-27 index. BLK work fields below are
' derived scratch, rebuilt on each run; wire records and identities stay intact.
' Analysis and reset are single-threaded, like the other semantic consumers.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_CONSTRUCT_METRICS_BI
#Define FB_LINTER_CONSTRUCT_METRICS_BI

#Include Once "fb_linter_semantic_producer.bi"

Const CONSTRUCT_METRIC_BLOCK_LIMIT As LongInt = 250000
' Report coordinates use the portable signed 32-bit source-position domain.
Const CONSTRUCT_METRIC_POSITION_LIMIT As LongInt = &H7FFFFFFF

Type ConstructRoutineMetric
    RootRow As LongInt
    MaximumDepth As LongInt
    FirstExcessRow As LongInt
End Type

' -------------------------------------------------------------------------
' Accepted-model capability and physical reporting sites
' -------------------------------------------------------------------------

Function CompilerConstructMetricsAvailable() As Integer
    Return (FblintCompilerIsAuthoritative() <> 0 AndAlso Schema27FactsComplete <> 0 AndAlso _
        FblintSemanticSchemaVersion = FBLINT_SEMANTIC_SCHEMA_V27 AndAlso _
        FblintSemanticProducerSupported(FblintSemanticCompilerVersion) <> 0)
End Function

' Numeric presentation uses the accepted expression inventory, not a second
' scan of macro arguments or inactive text. Older/disabled semantic readers
' retain the documented physical-line compatibility checks.
Function CompilerNumericSpellingAvailable() As Integer
    Return (Options.SemanticAnalysis AndAlso CompilerConstructMetricsAvailable() AndAlso _
        ConstantExpressionFactsComplete)
End Function

Function NumericSpellingPhysicalCompatibility() As Integer
    If Options.SemanticAnalysis = 0 Then Return -1
    ' An explicitly requested compiler check must not publish approximations
    ' after unavailable or rejected evidence. Optional default style retains
    ' the historical physical reader when no compiler model was accepted.
    If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then Return 0
    Return (FblintCompilerIsAuthoritative() = 0)
End Function

Sub ConstructMetricSite(ByRef RootPath As String, ByVal BlockRow As LongInt, _
    ByRef SitePath As String, ByRef SiteLine As Integer, ByRef SiteColumn As Integer)

    Dim As LongInt SiteRow = BlockRow
    Dim As LongInt PathField = 9
    Dim As LongInt PhysicalField = 8
    Dim As LongInt StepsLeft = Schema27Count("MI")
    Dim As LongInt MacroRow, OriginRow
    SitePath = RootPath: SiteLine = 0: SiteColumn = 1
    If Schema27Number(BlockRow, PhysicalField) <> 1 Then
        OriginRow = Schema27Find("MR", "construct", Schema27Value(BlockRow, 1), "start")
        MacroRow = Schema27Find("MI", Schema27Value(OriginRow, 3))
        Do While MacroRow > 0 AndAlso StepsLeft > 0
            StepsLeft -= 1
            If Schema27Number(MacroRow, 9) = 1 Then
                SiteRow = MacroRow: PathField = 10: PhysicalField = 9
                Exit Do
            End If
            MacroRow = Schema27Find("MI", Schema27Value(MacroRow, 2))
        Loop
    End If
    If Schema27Number(SiteRow, PhysicalField) <> 1 Then Exit Sub
    Dim As LongInt LineValue = Schema27Number(SiteRow, PathField + 1)
    Dim As LongInt ColumnValue = Schema27Number(SiteRow, PathField + 2)
    If LineValue < 1 OrElse LineValue > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
       ColumnValue < 0 OrElse ColumnValue >= CONSTRUCT_METRIC_POSITION_LIMIT Then Exit Sub
    SitePath = Schema27Value(SiteRow, PathField)
    SiteLine = CInt(LineValue): SiteColumn = CInt(ColumnValue + 1)
End Sub

Function ConstructMetricRoutineName(ByVal RootRow As LongInt) As String
    Dim As String IdentityText = Schema27Value(RootRow, 4)
    Dim As LongInt TypeRow = Schema27Find("T", IdentityText)
    Dim As String NameText = Schema27Value(TypeRow, 2)
    If Len(NameText) = 0 Then NameText = Schema27Value(Schema27Find("F", IdentityText), 2)
    If Len(NameText) = 0 Then Return "<unnamed>"
    Dim As String OwnerName = Schema27Value(Schema27Find("T", Schema27Value(TypeRow, 9)), 2)
    If Len(OwnerName) > 0 Then NameText = OwnerName + "." + NameText
    Return NameText
End Function

' -------------------------------------------------------------------------
' One pass over compiler-owned control-block relationships
' -------------------------------------------------------------------------

Sub RunConstructMetricChecks(ByRef RootPath As String)
    If Options.MaxRoutineNesting <= 0 OrElse RuleIsEnabled("FBL114", "design") = 0 OrElse _
       CompilerConstructMetricsAvailable() = 0 Then Exit Sub
    Dim As LongInt BlockCount = Schema27Count("BLK")
    If BlockCount > CONSTRUCT_METRIC_BLOCK_LIMIT Then
        RecordAnalysisFailure "fb-linter: compiler nesting block budget exceeded for " + RootPath
        Exit Sub
    End If
    ReDim As ConstructRoutineMetric Metrics(0 To BlockCount)
    Dim As LongInt RowIndex = Schema27First("BLK")
    Dim As LongInt ParentRow, Slot, RoutineCount, Depth
    Dim As String KindText
    Do While RowIndex > 0
        Schema27Rows(RowIndex).WorkValue = 0
        Schema27Rows(RowIndex).WorkOrdinal = 0
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("BLK")
    Do While RowIndex > 0
        KindText = Schema27Value(RowIndex, 5)
        ParentRow = Schema27Find("BLK", Schema27Value(RowIndex, 2))
        If KindText = "procedure" Then
            RoutineCount += 1
            Schema27Rows(RowIndex).WorkOrdinal = RoutineCount
            Metrics(RoutineCount).RootRow = RowIndex
        ElseIf ParentRow > 0 Then
            Slot = Schema27Rows(ParentRow).WorkOrdinal
            Depth = Schema27Rows(ParentRow).WorkValue
            ' Else/ElseIf and Case are siblings in an existing construct.
            ' Explicit Scope/With do introduce a new lexical control level.
            If Slot > 0 AndAlso Schema20Choice(KindText, "|if|for|do|while|select|with|scope|") Then Depth += 1
            Schema27Rows(RowIndex).WorkOrdinal = Slot
            Schema27Rows(RowIndex).WorkValue = Depth
            If Slot > 0 Then
                If Depth > Metrics(Slot).MaximumDepth Then Metrics(Slot).MaximumDepth = Depth
                If Depth > Options.MaxRoutineNesting AndAlso Metrics(Slot).FirstExcessRow = 0 Then _
                    Metrics(Slot).FirstExcessRow = RowIndex
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    Dim As String SitePath, ProcedureName, MessageText
    Dim As Integer SiteLine, SiteColumn
    For I As LongInt = 1 To RoutineCount
        If Metrics(I).FirstExcessRow = 0 Then Continue For
        RowIndex = Metrics(I).RootRow
        ProcedureName = ConstructMetricRoutineName(RowIndex)
        ConstructMetricSite RootPath, Metrics(I).FirstExcessRow, SitePath, SiteLine, SiteColumn
        MessageText = "Routine '" + ProcedureName + "' reaches nested control-block depth " + _
            LTrim(Str(Metrics(I).MaximumDepth)) + "; configured limit is " + LTrim(Str(Options.MaxRoutineNesting)) + "."
        If SiteLine = 0 Then MessageText += " Expanded structure has no physical reporting range."
        AddFinding SitePath, SiteLine, SiteColumn, "FBL114", SEVERITY_WARNING, "design", MessageText
    Next I
End Sub

#EndIf
' end of fb_linter_construct_metrics.bi
