' Project: fb-linter shared optional default policy
' File: fb_linter_shared_defaults.bi
' Purpose: Review mutated defaults that alias persistent source storage.
' Responsibilities: Original defaults, accepted modes, effects and fresh sites.
' This file intentionally does NOT assume Python definition-time evaluation.
#Ifndef FB_LINTER_SHARED_DEFAULTS_BI
#Define FB_LINTER_SHARED_DEFAULTS_BI
#Include Once "fb_linter_shared_default_inputs.bi"

Sub RunSharedDefaultsChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-API-046"
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled(RuleId, "api") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: shared defaults require complete compiler facts for " + RootPath: Exit Sub
    End If
    Dim As String Capabilities(0 To 7) = {"formal-passing-modes", "formal-default-inputs", "direct-source-writes", _
        "source-assignment-inputs", "assignment-storage-trees", "lowered-ast", "macro-reference-origins", "selected-call-argument-inputs"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Slot As Integer = 0 To UBound(Capabilities)
            If ExpressionReceiptCapability(ModuleOrdinal, Capabilities(Slot)) = 0 Then
                RecordAnalysisFailure "fb-linter: shared default inputs are unavailable for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    Dim As LongInt Bound = UBound(ContractSymbols), WorkLeft = SHARED_DEFAULT_WORK_LIMIT
    Dim As LongInt MemoryLeft = SHARED_DEFAULT_MEMORY_LIMIT - CLngInt(Schema27RowCount) * 256 - Bound * 80
    If MemoryLeft < 0 Then RecordAnalysisFailure "fb-linter: shared default scratch memory limit exceeded for " + RootPath: Exit Sub
    Dim As String FailureText
    If UniqueFormalModeReceipts(WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As Long Variables(), Owners(), Roots()
    Dim As UByte SeenDefaults()
    Dim As UByte Modes()
    Dim As ULong Effects()
    ReDim Roots(0 To Bound): ReDim SeenDefaults(0 To Bound)
    If SharedDefaultEffects(Variables(), Modes(), Owners(), Effects(), WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT), Messages()
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If DeniedVerifySources(SourceBytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As FormalSpanFinding Pending()
    Dim As LongInt Count, RowIndex = Schema27First("K")
    ReDim Pending(0 To 31): ReDim Messages(0 To 31)
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Schema27Value(RowIndex, 3) = "formal-default-expression" Then
            Dim As LongInt ParameterId = EnumCanonicalSymbolId(Schema27Number(RowIndex, 2))
            If ParameterId < 1 Then FailureText = "shared default formal identity is missing": Exit Do
            SeenDefaults(ParameterId) = 1
            Dim As LongInt Dtype = ContractSymbols(ParameterId).DataTypeId
            If Modes(ParameterId) <> 2 AndAlso (Modes(ParameterId) <> 1 OrElse (Dtype And &H1E0) = 0) Then
                RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
            End If
            If (Effects(ParameterId) And &HFFFE) = 0 Then RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
            Dim As SemanticExpressionFact Fact
            If SemanticExpressionRead(Schema27Number(RowIndex, 4), Fact) = 0 Then FailureText = "shared default original value is missing": Exit Do
            If EnumCanonicalSymbolId(Schema27Number(Schema27Find("K", "expression", LTrim(Str(Fact.Identity)), _
                "source-assignment-symbol"), 4)) <> ParameterId Then
                FailureText = "shared default original input belongs to another formal": Exit Do
            End If
            Dim As LongInt ValueNode = SharedDefaultValueNode(ParameterId, FailureText)
            If Len(FailureText) Then Exit Do
            Dim As Integer AddressDepth
            Dim As LongInt RootId = SharedDefaultNativeRoot(ValueNode, AddressDepth, WorkLeft, FailureText)
            If Len(FailureText) Then Exit Do
            If SharedDefaultPersistent(RootId) = 0 OrElse _
               (Modes(ParameterId) = 2 AndAlso AddressDepth <> 0) OrElse _
               (Modes(ParameterId) = 1 AndAlso AddressDepth <> -1) Then
                RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
            End If
            Dim As LongInt ExpressionSymbol = EnumCanonicalSymbolId(Fact.SymbolId)
            If Fact.OperatorRow = 0 AndAlso ExpressionSymbol > 0 AndAlso _
               ContractSymbols(ExpressionSymbol).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso _
               (ContractSymbols(ExpressionSymbol).Attributes And SHARED_DEFAULT_REF_ATTRIBUTE) = 0 AndAlso _
               ExpressionSymbol <> RootId Then FailureText = "shared default native and original storage disagree": Exit Do
            If Modes(ParameterId) = 2 AndAlso (Fact.Dtype And &H200) AndAlso (Dtype And &H200) = 0 Then
                RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
            End If
            If Roots(ParameterId) > 0 AndAlso Roots(ParameterId) <> RootId Then
                FailureText = "shared default declarations select different persistent storage": Exit Do
            End If
            Roots(ParameterId) = CLng(RootId)
            If Count >= SHARED_DEFAULT_SITE_LIMIT Then FailureText = "shared default finding limit exceeded": Exit Do
            If Count > UBound(Pending) Then
                ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1): ReDim Preserve Messages(0 To UBound(Pending))
            End If
            Dim As SemanticExpressionOrigin Location
            If SemanticExpressionGetOrigin(Fact, Location, WorkLeft) = 0 Then FailureText = "shared default source origin is missing": Exit Do
            Dim As AssignmentStorage Origin
            Origin.LocationRow = Location.LocationRow
            If SelfAssignmentSite(Origin, Pending(Count), WorkLeft, FailureText) = 0 Then Exit Do
            Dim As LongInt PublicationBytes = Len(Pending(Count).Path) + Len(ContractSymbols(RootId).NameText) + 512 + _
                2 * (SizeOf(FormalSpanFinding) + SizeOf(String))
            If PublicationBytes > MemoryLeft Then FailureText = "shared default publication memory limit exceeded": Exit Do
            MemoryLeft -= PublicationBytes: WorkLeft -= PublicationBytes
            Messages(Count) = "Omitting this argument aliases persistent storage " + ContractSymbols(RootId).NameText + _
                " that is written through the parameter or a selected direct callee. Calls can share mutable state. " + _
                "FreeBASIC evaluates defaults per call; review whether each call needs fresh storage. No automatic API rewrite."
            Count += 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For ParameterId As LongInt = 1 To Bound
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        If Modes(ParameterId) > 0 AndAlso ContractSymbols(ParameterId).DefaultNodeId > 0 AndAlso SeenDefaults(ParameterId) = 0 Then
            FailureText = "shared default native initializer lacks its original default input": Exit For
        End If
    Next ParameterId
    ' Omitted arguments retain the selected formal and native address. Check
    ' each independent observation before publishing any declaration advice.
    RowIndex = Schema27First("N")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Schema27Number(RowIndex, 4) = 22 Then
            Dim As LongInt ParameterId = EnumCanonicalSymbolId(Schema27Number(RowIndex, 9))
            If ParameterId > 0 AndAlso Roots(ParameterId) > 0 AndAlso _
               Schema27Value(Schema27Find("K", "node", Schema27Value(RowIndex, 1), "default-argument"), 4) = "1" Then
                Dim As LongInt NodeId = Schema27Number(RowIndex, 1)
                Dim As Integer AddressDepth
                Dim As LongInt RootId = SharedDefaultNativeRoot(ContractNodes(NodeId).LeftId, AddressDepth, WorkLeft, FailureText)
                If RootId <> Roots(ParameterId) OrElse AddressDepth <> -1 Then
                    FailureText = "shared default omitted argument disagrees with its persistent address": Exit Do
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 Then FailureText = "shared default analysis budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To Count - 1
        With Pending(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, Messages(Slot)) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: shared default publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To Count - 1
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, Messages(Slot), "api"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_shared_defaults.bi
