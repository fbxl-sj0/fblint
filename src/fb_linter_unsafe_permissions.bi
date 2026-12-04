' Project: fb-linter Unix permission security policy
' File: fb_linter_unsafe_permissions.bi
' Purpose: Review proven unsafe bits passed to bound chmod-family C APIs.
' Responsibilities: Effective typed masks, original sites and atomic advice.
' This file intentionally does NOT infer file ownership or intended access.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_UNSAFE_PERMISSIONS_BI
#Define FB_LINTER_UNSAFE_PERMISSIONS_BI
#Include Once "fb_linter_permission_modes.bi"
#Include Once "fb_linter_semantic_known_bits.bi"
#Include Once "fb_linter_default_call_rules.bi"

' Ruff S103's stable policy is world-write plus group-execute. Group execute
' is often intentional for directories, so this is an explicitly selected
' review policy, not a claim that every flagged access is a vulnerability.
' Keep the preview/Bandit &O33 policy separate rather than silently widening it.
Const UNSAFE_PERMISSION_DANGEROUS_BITS As ULongInt = &O12
Const UNSAFE_PERMISSION_VALID_BITS As ULongInt = &O7777

' -------------------------------------------------------------------------
' Effective native masks and caller-owned source locations
' -------------------------------------------------------------------------

Sub RunUnsafePermissionChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled("FBL-SEC-027", "sec") = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: unsafe permissions require complete native ownership for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = PERMISSION_MODE_WORK_LIMIT, ModuleRow = Schema27First("M"), ByteCount
    Dim As String FailureText
    Do While ModuleRow > 0
        Dim As LongInt ModuleOrdinal = Schema27Rows(ModuleRow).ModuleOrdinal
        If ExpressionReceiptCapability(ModuleOrdinal, "procedure-linkage") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "selected-call-argument-inputs") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "argument-default-origin") = 0 Then
            RecordAnalysisFailure "fb-linter: unsafe permissions require linkage and original/default arguments for " + RootPath: Exit Sub
        End If
        ModuleRow = Schema27Rows(ModuleRow).NextTag
    Loop
    Dim As SemanticCallIndex Calls
    If SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount, PendingCount
    Dim As PermissionModeFinding Pending()
    ReDim Pending(0 To 31)
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    For Slot As LongInt = 1 To Calls.NodeCount
        If SemanticValueSpendWork(WorkLeft, "unsafe permission call budget exceeded", FailureText) = 0 Then Exit For
        Dim As LongInt CallRow = Calls.Nodes(Slot).RowIndex
        Dim As Integer ModeBytes = PermissionModeBytes(Schema27Rows(CallRow).ModuleOrdinal)
        If ModeBytes = 0 Then Continue For
        Dim As String AliasText = SemanticCallExternalAlias(Calls, Slot, WorkLeft, FailureText)
        If Len(FailureText) Then Exit For
        ' Creation APIs apply umask, while umask itself removes access bits.
        ' Neither establishes chmod's direct permission-setting contract.
        If Schema20Choice(AliasText, "|chmod|lchmod|fchmod|fchmodat|fchmodat2|") = 0 Then Continue For
        Dim As Integer ModeOrdinal, Variadic
        If PermissionModeSignature(Schema27Number(CallRow, 9), AliasText, ModeBytes, ModeOrdinal, Variadic) = 0 Then Continue For
        Dim As LongInt ArgumentSlot
        If SemanticCallSelectedArgument(Calls, Slot, ModeOrdinal, ArgumentSlot, WorkLeft, FailureText) = 0 Then Exit For
        Dim As SemanticKnownBits Bits
        ' Inspect the selected ARG value, after actual ABI conversion. Reading
        ' the source literal instead would mistake discarded high bits for an
        ' invalid mask, and would miss constants, casts and omitted defaults.
        If SemanticNativeKnownBits(Calls, Calls.Nodes(ArgumentSlot).LeftSlot, Bits, WorkLeft, FailureText) = 0 Then Exit For
        If Bits.Bits <> ModeBytes * 8 Then FailureText = "unsafe permission selected mode width disagrees with its formal": Exit For
        Dim As ULongInt InvalidBits = Bits.OneBits And Not UNSAFE_PERMISSION_VALID_BITS
        Dim As ULongInt DangerousBits = Bits.OneBits And UNSAFE_PERMISSION_DANGEROUS_BITS
        If InvalidBits = 0 AndAlso DangerousBits = 0 Then Continue For
        Dim As LongInt LocationRow
        Dim As Integer Generated
        Dim As String DefaultText = Schema27Property(Schema27Value(Calls.Nodes(ArgumentSlot).RowIndex, 1), "default-argument")
        If DefaultText = "1" Then
            If DefaultCallLocation(Calls, Slot, LocationRow, Generated, WorkLeft, FailureText) = 0 Then Exit For
        ElseIf DefaultText = "0" Then
            Dim As SemanticExpressionFact InputFact
            Dim As SemanticExpressionOrigin Origin
            If SemanticCallArgumentInput(Schema27Number(Calls.Nodes(ArgumentSlot).RowIndex, 1), InputFact) = 0 OrElse _
               SemanticExpressionGetOrigin(InputFact, Origin, WorkLeft) = 0 Then
                FailureText = "unsafe permission original argument location is unavailable": Exit For
            End If
            LocationRow = Origin.LocationRow: Generated = Origin.Generated
        Else
            FailureText = "unsafe permission argument origin is unavailable": Exit For
        End If
        If PendingCount >= PERMISSION_MODE_SITE_LIMIT Then FailureText = "unsafe permission site limit exceeded": Exit For
        If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
        Dim As String AnchorText
        If UnusedRoundingLocation(LocationRow, Pending(PendingCount).Site, AnchorText, SourceBytes(), VerifiedFiles(), _
           FileCount, WorkLeft, FailureText) = 0 Then Exit For
        With Pending(PendingCount)
            .MessageText = "C API " + AliasText + ": "
            If InvalidBits Then
                .MessageText += "selected mode has proven bits outside the valid Unix &O7777 permission mask."
            Else
                .MessageText += "selected mode proves "
                If DangerousBits And &O2 Then .MessageText += "world-write (&O2)"
                If DangerousBits = UNSAFE_PERMISSION_DANGEROUS_BITS Then .MessageText += " and "
                If DangerousBits And &O10 Then .MessageText += "group-execute (&O10)"
                .MessageText += "; review whether this access is intentional."
            End If
            If Generated Then .MessageText = "Macro expansion at this invocation: " + .MessageText
            If DefaultText = "1" Then .MessageText += " The mode comes from the selected optional default."
            .MessageText += " No automatic rewrite is applied."
        End With
        PendingCount += 1
    Next Slot
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, "FBL-SEC-027", .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: unsafe permission publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, "FBL-SEC-027", .MessageText, "sec"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_unsafe_permissions.bi
