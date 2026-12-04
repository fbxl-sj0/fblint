' Project: fb-linter declaration policy
' File: fb_linter_callback_rules.bi
' Purpose: Review anonymous callback conventions in native external prototypes.
' Responsibilities: Signature reachability, explicit grammar choices and sites.
' This file intentionally does NOT search declaration text or infer ABI types.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_CALLBACK_RULES_BI
#Define FB_LINTER_CALLBACK_RULES_BI

Sub RunCallbackConventionChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SemanticCallbackRulesEnabled() = 0 OrElse _
       CompilerConstructMetricsAvailable() = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If CallbackInputsAvailable(ModuleOrdinal) = 0 Then
            RecordAnalysisFailure "fb-linter: procedure callback inputs are unavailable for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As ProcedureAbiInput Headers()
    Dim As CallbackConventionInput Callbacks()
    Dim As LongInt HeaderCount, CallbackCount
    If IndexProcedureCallbacks(Headers(), HeaderCount, Callbacks(), CallbackCount) = 0 Then
        RecordAnalysisFailure "fb-linter: procedure callback inputs are incomplete for " + RootPath: Exit Sub
    End If
    If CallbackCount = 0 Then Exit Sub
    Dim As Long Seen(), Queue(), Pending()
    ReDim Seen(0 To Schema27RowCount): ReDim Queue(0 To Schema27Count("F") + 1)
    ReDim Pending(0 To CallbackCount)
    Dim As LongInt WorkLeft = DECLARATION_POLICY_WORK_LIMIT, PendingCount
    For Slot As LongInt = 1 To HeaderCount
        With Headers(Slot)
            If .RoleText <> "prototype" OrElse .CallbackCount = 0 Then Continue For
            Dim As String LinkageText = Schema27Value(Schema27Find("K", "symbol", _
                Schema27Value(.SymbolRow, 1), "procedure-linkage"), 4)
            If .HasLibrary = 0 AndAlso .HasAlias = 0 AndAlso (LinkageText = "basic" OrElse LinkageText = "rtlib") Then Continue For
            If MarkCallbackSignature(.SymbolRow, CLng(Slot), Seen(), Queue(), WorkLeft) = 0 Then
                RecordAnalysisFailure "fb-linter: callback signature work budget exceeded for " + RootPath: Exit Sub
            End If
            Dim As LongInt CallbackSlot = .FirstCallback
            Do While CallbackSlot > 0
                WorkLeft -= 1: If WorkLeft < 0 Then
                    RecordAnalysisFailure "fb-linter: callback input work budget exceeded for " + RootPath: Exit Sub
                End If
                If Callbacks(CallbackSlot).IsExplicit = 0 AndAlso Seen(Callbacks(CallbackSlot).SymbolRow) = Slot Then
                    PendingCount += 1: Pending(PendingCount) = CLng(CallbackSlot)
                End If
                CallbackSlot = Callbacks(CallbackSlot).NextStatement
            Loop
        End With
    Next Slot
    If PendingCount > 0 AndAlso PendingCount > WorkLeft \ _
       (CLngInt(FindingHashMaximumBucketCount) + PendingCount) Then
        RecordAnalysisFailure "fb-linter: callback publication work budget exceeded for " + RootPath: Exit Sub
    End If
    For Slot As LongInt = 1 To PendingCount
        With Callbacks(Pending(Slot))
            Dim As String SitePath = RootPath
            Dim As Integer SiteLine, SiteColumn = 1
            DeclarationTypeSite .PropertyRow, .SourceId, .StatementRow, RootPath, SitePath, SiteLine, SiteColumn
            If SiteLine > 0 Then ConstantReportAt SitePath, SiteLine, SiteColumn, "FBL-DECL-012", _
                "Anonymous callback type in this compiler-resolved external prototype relies on an implicit calling convention.", "decl"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_callback_rules.bi
