' Project: fb-linter written type complexity
' File: fb_linter_type_complexity.bi
' Purpose: Review complex native declaration types without expanding aliases.
' Responsibilities: Syntax-weighted scores, exact source sites and atomic reporting.
' This file intentionally does NOT alter ABI, infer types or rewrite declarations.
#Ifndef FB_LINTER_TYPE_COMPLEXITY_BI
#Define FB_LINTER_TYPE_COMPLEXITY_BI
#Include Once "fb_linter_type_shape_inputs.bi"

' Clippy's syntax visitor assigns ten per normal type at its nesting level,
' fifty per native function type, and one per pointer without extra nesting.
' Explicit foreign callbacks do not add function overhead or a nesting level.
' FreeBASIC's native array containers add one normal level; a multidimensional
' descriptor is one container. Named aliases and TypeOf remain written leaves.
Const TYPE_COMPLEXITY_NORMAL_WEIGHT As LongInt = 10
Const TYPE_COMPLEXITY_CALLBACK_WEIGHT As LongInt = 50
' One million accepted nodes, at most 64 parser frames and one array per frame,
' stay below this checked 64-bit aggregation budget, including pointer levels.
Const TYPE_COMPLEXITY_SCORE_LIMIT As LongInt = 64000000000ll

Private Function TypeComplexityScores(Inputs() As TypeShapeInput, ByVal InputCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    For Slot As LongInt = 1 To InputCount
        If Inputs(Slot).ParentId = 0 AndAlso Inputs(Slot).ExtraArray Then Inputs(Slot).Score = TYPE_COMPLEXITY_NORMAL_WEIGHT
    Next Slot
    For Slot As LongInt = 1 To InputCount
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "type complexity scoring budget exceeded": Return 0
        With Inputs(Slot)
            Dim As LongInt Nesting = 1 + Inputs(.RootSlot).ExtraArray
            Dim As Long ParentSlot = .ParentSlot
            Dim As Integer Steps
            Do While ParentSlot > 0
                WorkLeft -= 1: Steps += 1
                If WorkLeft < 0 OrElse Steps >= TYPE_SHAPE_DEPTH_LIMIT Then
                    FailureText = "type complexity native nesting budget exceeded": Return 0
                End If
                With Inputs(ParentSlot)
                    Nesting += .ArrayType
                    If .KindCode = 3 AndAlso .ExplicitConvention = 0 AndAlso .ForeignLanguage = 0 Then Nesting += 1
                    ParentSlot = .ParentSlot
                End With
            Loop
            Dim As LongInt Contribution = .Pointers + TYPE_COMPLEXITY_NORMAL_WEIGHT * .ArrayType * Nesting
            Nesting += .ArrayType
            If .KindCode = 3 Then
                If .ExplicitConvention = 0 AndAlso .ForeignLanguage = 0 Then Contribution += TYPE_COMPLEXITY_CALLBACK_WEIGHT * Nesting
            Else
                Contribution += TYPE_COMPLEXITY_NORMAL_WEIGHT * Nesting
            End If
            If Contribution < 0 OrElse Contribution > TYPE_COMPLEXITY_SCORE_LIMIT OrElse _
               Inputs(.RootSlot).Score > TYPE_COMPLEXITY_SCORE_LIMIT - Contribution Then
                FailureText = "type complexity score exceeds its aggregation budget": Return 0
            End If
            Inputs(.RootSlot).Score += Contribution
        End With
    Next Slot
    Return -1
End Function

Sub RunTypeComplexityChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-DESIGN-024"
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled(RuleId, "design") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse Schema27FactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: type complexity requires complete compiler facts for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = TYPE_SHAPE_WORK_LIMIT, InputCount
    Dim As String FailureText
    Dim As TypeShapeInput Inputs()
    If IndexTypeShapes(Inputs(), InputCount, WorkLeft, FailureText) = 0 OrElse _
       TypeComplexityScores(Inputs(), InputCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As FormalSpanFinding Pending()
    Dim As String Messages()
    ReDim Pending(0 To InputCount), Messages(0 To InputCount)
    Dim As LongInt PendingCount
    For Slot As LongInt = 1 To InputCount
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "type complexity finding budget exceeded": Exit For
        With Inputs(Slot)
            If .ParentId > 0 Then Continue For
            ' The generated flag includes child types. Only a root supplied
            ' by a macro is excluded; a physical parent still counts the
            ' expanded child structure, as in Clippy's type visitor.
            Dim As LongInt MacroRow = Schema27Find("MR", "symbol", _
                Schema27Value(.PropertyRow, 2), Schema27Value(.PropertyRow, 3))
            If MacroRow > 0 Then
                If .Generated = 0 OrElse Schema27Rows(MacroRow).ModuleOrdinal <> .ModuleOrdinal Then
                    FailureText = "written type root macro origin disagrees": Exit For
                End If
                Continue For
            End If
            If .LocationRow = 0 OrElse Schema27Value(.LocationRow, 11) <> "mapped" Then
                FailureText = "written type root origin is unavailable": Exit For
            End If
            If .Score <= Options.MaxTypeComplexity Then Continue For
            Dim As AssignmentStorage Site
            Site.LocationRow = .LocationRow
            If SelfAssignmentSite(Site, Pending(PendingCount), WorkLeft, FailureText) = 0 Then Exit For
            Messages(PendingCount) = "Written type complexity " + LTrim(Str(.Score)) + " exceeds configured limit " + _
                LTrim(Str(Options.MaxTypeComplexity)) + ". Consider factoring reusable parts into named type aliases while preserving the signature and calling conventions. No automatic rewrite."
            PendingCount += 1
        End With
    Next Slot
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        If PlanFindingPublication(Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, RuleId, Messages(Slot)) = 0 Then Exit For
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: type complexity publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, RuleId, Messages(Slot), "design", SEVERITY_INFO
    Next Slot
End Sub

#EndIf
' end of fb_linter_type_complexity.bi
