' Project: fb-linter translation lookup ordering
' File: fb_linter_translation_rules.bi
' Purpose: Review message construction performed before a native gettext lookup.
' Responsibilities: Selected message ordinals, typed construction and atomic findings.
' This file intentionally does NOT reorder evaluation or guess application wrappers.
#Ifndef FB_LINTER_TRANSLATION_RULES_BI
#Define FB_LINTER_TRANSLATION_RULES_BI
#Include Once "fb_linter_translation_inputs.bi"

Sub RunTranslationOrderingChecks(ByRef RootPath As String)
    Dim As Integer CheckConcat = RuleIsEnabled("FBL-STR-040", "string"), CheckFormat = RuleIsEnabled("FBL-STR-041", "string")
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse (CheckConcat = 0 AndAlso CheckFormat = 0) Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: translation ordering requires complete compiler ownership for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For FeatureIndex As Integer = 0 To 4
            Dim As String Feature
            Select Case FeatureIndex
            Case 0: Feature = "procedure-linkage"
            Case 1: Feature = "selected-call-argument-inputs"
            Case 2: Feature = "parsed-expression-origins"
            Case 3: Feature = "string-literal-inputs"
            Case 4: Feature = "parsed-expression-input-coverage"
            End Select
            If ExpressionReceiptCapability(ModuleOrdinal, Feature) = 0 Then
                RecordAnalysisFailure "fb-linter: translation ordering requires " + Feature + " for " + RootPath: Exit Sub
            End If
        Next FeatureIndex
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = TRANSLATION_WORK_LIMIT, ByteCount
    Dim As String FailureText
    If ProcessPathAddressClosure(WorkLeft, FailureText) = 0 Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As SemanticCallIndex Calls
    If SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    ' Use accepted row identities for this query's format-call projection.
    ' A negative entry records an unselected or ambiguous call, never a target
    ' inferred from an expression's display name.
    Dim As Long FormatSlots()
    ReDim FormatSlots(0 To Schema27RowCount)
    If CheckFormat Then
        For Slot As LongInt = 1 To Calls.NodeCount
            WorkLeft -= 1: If WorkLeft < 0 Then Exit For
            Dim As LongInt CallRow = Calls.Nodes(Slot).RowIndex, ProcedureId = Schema27Number(CallRow, 9)
            If Schema27Number(CallRow, 4) <> 9 OrElse Calls.Nodes(Slot).ExpressionId = 0 OrElse _
               Schema27Number(MemorySemanticPhase(Schema27Number(CallRow, 1)), 4) <> 1 Then Continue For
            Dim As String AliasText = Schema27Value(Schema27Find("T", LTrim(Str(ProcedureId))), 15)
            If AliasText <> "fb_StrFormat" AndAlso AliasText <> "fb_TextFormat_w" AndAlso AliasText <> "fb_UStrFormat" Then Continue For
            Dim As LongInt ExpressionRow = Schema27Find("E", LTrim(Str(Calls.Nodes(Slot).ExpressionId)))
            If ExpressionRow = 0 Then FailureText = "translation formatter expression is missing": Exit For
            If Calls.Nodes(Slot).SourceAmbiguous Then FormatSlots(ExpressionRow) = -1: Continue For
            If TranslationFormatContract(ProcedureId) = 0 Then FormatSlots(ExpressionRow) = -2: Continue For
            Dim As String SelectedAlias = TranslationFormatterAlias(Calls, Slot, WorkLeft, FailureText)
            If Len(FailureText) Then Exit For
            If SelectedAlias <> AliasText OrElse TranslationAliasHasBody(AliasText, Schema27Rows(CallRow).ModuleOrdinal, WorkLeft, FailureText) Then
                FormatSlots(ExpressionRow) = -2: Continue For
            End If
            If FormatSlots(ExpressionRow) > 0 AndAlso FormatSlots(ExpressionRow) <> Slot Then
                FormatSlots(ExpressionRow) = -1
            ElseIf FormatSlots(ExpressionRow) <> -1 Then
                FormatSlots(ExpressionRow) = CLng(Slot)
            End If
        Next Slot
    End If
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), PendingCount
    Dim As Integer FileCount
    Dim As PrivateUseFinding Pending()
    ReDim Pending(0 To 31)
    For Slot As LongInt = 1 To Calls.NodeCount
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        Dim As LongInt CallRow = Calls.Nodes(Slot).RowIndex, CallId = Schema27Number(CallRow, 1), ProcedureId = Schema27Number(CallRow, 9)
        If Schema27Number(CallRow, 4) <> 9 OrElse Schema27Number(MemorySemanticPhase(CallId), 4) <> 1 Then Continue For
        Dim As String AliasText = Schema27Value(Schema27Find("T", LTrim(Str(ProcedureId))), 15)
        Dim As Integer FirstMessage, MessageCount
        If TranslationGettextContract(ProcedureId, AliasText, FirstMessage, MessageCount) = 0 Then Continue For
        Dim As String SelectedAlias = SemanticCallExternalAlias(Calls, Slot, WorkLeft, FailureText)
        If Len(FailureText) Then Exit For
        If SelectedAlias <> AliasText OrElse TranslationAliasHasBody(AliasText, Schema27Rows(CallRow).ModuleOrdinal, WorkLeft, FailureText) Then Continue For
        If Calls.Nodes(Slot).SourceAmbiguous Then FailureText = "translation lookup source is ambiguous": Exit For
        For Offset As Integer = 0 To MessageCount - 1
            Dim As SemanticExpressionFact Argument, Value, MessageValue
            If ProcessPathArgument(Calls, Slot, FirstMessage + Offset, Argument, WorkLeft, FailureText) = 0 Then Exit For
            Dim As LongInt ArgumentSlot
            If SemanticCallSelectedArgument(Calls, Slot, FirstMessage + Offset, ArgumentSlot, WorkLeft, FailureText) = 0 Then Exit For
            Dim As LongInt ValueSlot = Calls.Nodes(ArgumentSlot).LeftSlot
            If ValueSlot = 0 Then FailureText = "translation native argument value is missing": Exit For
            Dim As String ValueNode = Schema27Value(Calls.Nodes(ValueSlot).RowIndex, 1)
            Dim As LongInt CarrierType = Schema27Find("NT", "node", ValueNode, "value")
            If CarrierType = 0 Then FailureText = "translation native argument type is missing": Exit For
            Dim As Integer NarrowCarrier = Schema27Number(CarrierType, 5) = 0 AndAlso Schema27Number(CarrierType, 6) = 1 AndAlso _
                Schema20Choice(Schema27Value(CarrierType, 4), "|byte|ubyte|zstring|")
            If TranslationMessage(Argument, Value, NarrowCarrier, WorkLeft, FailureText) = 0 Then
                If Len(FailureText) Then Exit For
                Continue For
            End If
            If SemanticExpressionUngroup(Value, MessageValue, WorkLeft) = 0 Then FailureText = "translation message grouping is incomplete": Exit For
            Dim As String RuleId, MessageText
            Dim As SemanticExpressionOperation Operation
            If Len(Schema27Value(MessageValue.RowIndex, 10)) AndAlso MessageValue.OperatorRow = 0 Then
                FailureText = "translation message original operation is missing": Exit For
            End If
            If CheckConcat AndAlso SemanticExpressionGetOperation(MessageValue, Operation) AndAlso _
               Operation.Family = "binary" AndAlso Operation.OperatorText = "concatenate" AndAlso _
               Schema27Value(MessageValue.RowIndex, 11) = "builtin" Then
                Dim As Integer Stopped
                If TranslationConstantPrefix(MessageValue, Stopped, WorkLeft, FailureText) = 0 Then
                    If Len(FailureText) Then Exit For
                    RuleId = "FBL-STR-040"
                    MessageText = "Runtime text is concatenated into this message before the GNU translation lookup. " + _
                        "Translate a stable template before substituting values; review placeholders and encoding before changing evaluation."
                End If
            ElseIf CheckFormat AndAlso MessageValue.ClassId = 9 Then
                Dim As LongInt FormatSlot = FormatSlots(MessageValue.RowIndex)
                If FormatSlot = -1 Then FailureText = "translation formatter source is ambiguous": Exit For
                If FormatSlot = 0 AndAlso TranslationFormatContract(MessageValue.SymbolId) Then
                    Dim As String FormatAlias = Schema27Value(Schema27Find("T", LTrim(Str(MessageValue.SymbolId))), 15)
                    If (FormatAlias = "fb_StrFormat" OrElse FormatAlias = "fb_TextFormat_w" OrElse FormatAlias = "fb_UStrFormat") AndAlso _
                       TranslationAliasHasBody(FormatAlias, MessageValue.ModuleOrdinal, WorkLeft, FailureText) = 0 Then
                        FailureText = "translation formatter call occurrence is missing": Exit For
                    End If
                End If
                If FormatSlot > 0 Then
                    RuleId = "FBL-STR-041"
                    MessageText = "This message is formatted before the GNU translation lookup, so the catalog sees formatting output. " + _
                        "Translate the intended template before formatting; no automatic reorder is offered."
                End If
            End If
            If Len(RuleId) = 0 Then Continue For
            If MessageCount = 2 AndAlso Offset = 1 Then MessageText = "Plural message: " + MessageText
            If FileCount = 0 Then
                If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then Exit For
            End If
            Dim As SemanticExpressionOrigin Origin
            If SemanticExpressionGetOrigin(MessageValue, Origin, WorkLeft) = 0 Then FailureText = "translation message origin is unavailable": Exit For
            Dim As FormalSpanFinding Site
            Dim As String AnchorText
            If Origin.LocationRow = 0 Then FailureText = "translation message coordinate is unavailable": Exit For
            If UnusedRoundingLocation(Origin.LocationRow, Site, AnchorText, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
            If PendingCount >= TRANSLATION_SITE_LIMIT Then FailureText = "translation ordering site limit exceeded": Exit For
            PrivateUseAppend Pending(), PendingCount, Site, RuleId, MessageText, WorkLeft
        Next Offset
    Next Slot
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "translation ordering work budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: translation ordering publication budget exceeded for " + RootPath: Exit Sub
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText, "string"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_translation_rules.bi
