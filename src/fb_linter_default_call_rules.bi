' Project: fb-linter
' File: fb_linter_default_call_rules.bi
' Purpose: Review actual compiler-selected default arguments at call sites.
' Responsibilities: Omission facts, original call ownership and atomic advice.
' This file intentionally does NOT infer omission from commas or rewrite calls.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_DEFAULT_CALL_RULES_BI
#Define FB_LINTER_DEFAULT_CALL_RULES_BI
#Include Once "fb_linter_semantic_native_calls.bi"

Const DEFAULT_CALL_FINDING_LIMIT As LongInt = 100000

Type DefaultCallFinding
    LocationRow As LongInt
    Generated As Integer
    Site As FormalSpanFinding
    MessageText As String
End Type

Function DefaultCallLocation(ByRef Snapshot As SemanticCallIndex, ByVal Slot As LongInt, _
    ByRef LocationRow As LongInt, ByRef Generated As Integer, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    LocationRow = 0: Generated = 0
    If Snapshot.Nodes(Slot).ExpressionId > 0 Then
        Dim As SemanticExpressionFact Fact
        Dim As SemanticExpressionOrigin Origin
        If SemanticExpressionRead(Snapshot.Nodes(Slot).ExpressionId, Fact) = 0 Then
            FailureText = "default argument call origin is unavailable": Return 0
        End If
        Dim As String ExpressionText = LTrim(Str(Fact.Identity))
        Dim As LongInt MacroOrigin = Schema27Find("MR", "expression", ExpressionText, "start")
        If MacroOrigin = 0 AndAlso Schema27Number(Fact.RowIndex, 2) = 0 Then _
            MacroOrigin = Schema27Find("MR", "expression", ExpressionText, "end")
        If MacroOrigin > 0 Then
            ' #LINE clears MI's legacy physical flag even when its independent
            ' LOC identifies a fresh physical invocation. Use that checked LOC,
            ' never a logical filename or the bytes of the expanded expression.
            Dim As String MacroName
            If DeniedApiMacroSite(Schema27Number(MacroOrigin, 3), LocationRow, MacroName, WorkLeft, FailureText, -1) = 0 Then Return 0
            Generated = -1
        Else
            If SemanticExpressionGetOrigin(Fact, Origin, WorkLeft) = 0 Then
                FailureText = "default argument call origin is unavailable": Return 0
            End If
            LocationRow = Origin.LocationRow: Generated = Origin.Generated
        End If
        Dim As LongInt TargetLocation
        If SemanticCallMappedTargetLocation(Snapshot, Slot, TargetLocation, WorkLeft, FailureText) = 0 Then Return 0
        If TargetLocation > 0 Then
            If Schema27Value(LocationRow, 4) <> Schema27Value(TargetLocation, 4) OrElse _
               Schema27Number(TargetLocation, 9) < Schema27Number(LocationRow, 9) OrElse _
               Schema27Number(TargetLocation, 10) > Schema27Number(LocationRow, 10) Then LocationRow = TargetLocation
        End If
        Return -1
    End If
    ' SUB calls and implicit construction need their own statement anchor;
    ' a lowered helper does not acquire a site merely by sharing a callee name.
    Dim As LongInt CallRow = Snapshot.Nodes(Slot).RowIndex
    Dim As String StatementText = Schema27Value(Schema27Find("OWN", "node", Schema27Value(CallRow, 1)), 3)
    Dim As LongInt StatementRow = Schema27Find("ST", StatementText)
    If StatementRow = 0 Then FailureText = "default argument call has no original owner": Return 0
    LocationRow = Schema27Find("LOC", "statement", StatementText, "opening-token")
    If LocationRow > 0 AndAlso Schema27Value(LocationRow, 11) = "mapped" Then Return -1
    Dim As LongInt MacroRow = Schema27Find("MR", "statement", StatementText, "start")
    Dim As String MacroText
    If DeniedApiMacroSite(Schema27Number(MacroRow, 3), LocationRow, MacroText, WorkLeft, FailureText, -1) = 0 Then Return 0
    Generated = -1
    Return -1
End Function

Sub RunDefaultArgumentCallChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled("FBL-API-025", "api") = 0 Then Exit Sub
    Dim As String FailureText
    Dim As LongInt WorkLeft = FormalSpanWorkBudget()
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse _
       CompilerConstructMetricsAvailable() = 0 Then
        FailureText = "default argument calls require complete compiler ownership"
    Else
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "argument-default-origin"), 3) <> "available" Then
                FailureText = "default argument call omission facts are unavailable"
                Exit For
            End If
        Next ModuleOrdinal
    End If
    If Len(FailureText) Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As SemanticCallIndex Snapshot
    If SemanticCallIndexBuild(Snapshot, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    ' ARG.symbol owns its formal even when CDECL reverses argument load order.
    ' Index ordinals by the observed T row, not by sparse symbol IDs. An ordinal
    ' also keeps separate unnamed defaults distinct at the same call site.
    Dim As LongInt FormalOrdinals()
    ReDim FormalOrdinals(0 To Schema27RowCount)
    Dim As LongInt FormalRow = Schema27First("G")
    Do While FormalRow > 0
        If SemanticValueSpendWork(WorkLeft, "default argument formal budget exceeded", FailureText) = 0 Then Exit Do
        Dim As LongInt SymbolRow = Schema27Find("T", Schema27Value(FormalRow, 2))
        If SymbolRow > 0 AndAlso Schema27Number(FormalRow, 3) >= 0 Then _
            FormalOrdinals(SymbolRow) = Schema27Number(FormalRow, 3) + 1
        FormalRow = Schema27Rows(FormalRow).NextTag
    Loop
    If Len(FailureText) Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As DefaultCallFinding Pending()
    ReDim Pending(0 To 31)
    Dim As LongInt PendingCount
    For Slot As LongInt = 1 To Snapshot.NodeCount
        If SemanticValueSpendWork(WorkLeft, "default argument call budget exceeded", FailureText) = 0 Then Exit For
        Dim As LongInt CallRow = Snapshot.Nodes(Slot).RowIndex
        If Schema27Number(CallRow, 4) <> 9 Then Continue For
        Dim As LongInt ArgumentSlot = Snapshot.Nodes(Slot).RightSlot
        Do While ArgumentSlot > 0
            If SemanticValueSpendWork(WorkLeft, "default argument chain budget exceeded", FailureText) = 0 Then Exit Do
            Dim As LongInt ArgumentRow = Snapshot.Nodes(ArgumentSlot).RowIndex
            Dim As String ArgumentText = Schema27Value(ArgumentRow, 1)
            Dim As LongInt OmissionRow = Schema27Find("K", "node", ArgumentText, "default-argument")
            If Schema27Number(ArgumentRow, 4) <> 22 OrElse OmissionRow = 0 Then
                FailureText = "default argument call has incomplete argument observations": Exit Do
            End If
            If Schema27Number(OmissionRow, 4) = 1 Then
                Dim As LongInt FormalId = Schema27Number(ArgumentRow, 9)
                Dim As LongInt SymbolRow = Schema27Find("T", LTrim(Str(FormalId)))
                If FormalId < 1 OrElse Schema27Value(SymbolRow, 3) <> "parameter" OrElse FormalOrdinals(SymbolRow) < 1 Then
                    FailureText = "default argument call has no selected formal identity": Exit Do
                End If
                If PendingCount >= DEFAULT_CALL_FINDING_LIMIT Then FailureText = "default argument finding limit exceeded": Exit Do
                If PendingCount > UBound(Pending) Then
                    Dim As LongInt NewCapacity = (UBound(Pending) + 1) * 2
                    If NewCapacity > DEFAULT_CALL_FINDING_LIMIT Then NewCapacity = DEFAULT_CALL_FINDING_LIMIT
                    ReDim Preserve Pending(0 To NewCapacity - 1)
                End If
                With Pending(PendingCount)
                    If DefaultCallLocation(Snapshot, Slot, .LocationRow, .Generated, WorkLeft, FailureText) = 0 Then Exit Do
                    Dim As String FormalName = Schema27Value(SymbolRow, 4)
                    If Len(FormalName) = 0 Then FormalName = "unnamed parameter"
                    .MessageText = "call uses the compiler-selected default for parameter " + LTrim(Str(FormalOrdinals(SymbolRow))) + _
                        " (`" + FormalName + "`); supply the argument explicitly when enforcing this API policy. No automatic rewrite is applied."
                End With
                PendingCount += 1
            End If
            ArgumentSlot = Snapshot.Nodes(ArgumentSlot).RightSlot
        Loop
        If Len(FailureText) Then Exit For
    Next Slot

    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If PendingCount > 0 AndAlso Len(FailureText) = 0 Then _
        DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    For Slot As LongInt = 0 To PendingCount - 1
        If Len(FailureText) Then Exit For
        Dim As String AnchorText
        If UnusedRoundingLocation(Pending(Slot).LocationRow, Pending(Slot).Site, AnchorText, _
            SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
    Next Slot
    If Len(FailureText) Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    If PendingCount > 0 Then
        BeginFindingPublicationPlan WorkLeft
        For Slot As LongInt = 0 To PendingCount - 1
            With Pending(Slot)
                If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, "FBL-API-025", .MessageText) = 0 Then Exit For
            End With
        Next Slot
        If FinishFindingPublicationPlan() = 0 Then
            RecordAnalysisFailure "fb-linter: default argument publication budget exceeded for " + RootPath
            Exit Sub
        End If
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, "FBL-API-025", .MessageText, "api"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_default_call_rules.bi
