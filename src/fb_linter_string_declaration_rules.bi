' Project: fb-linter declaration policy
' File: fb_linter_string_declaration_rules.bi
' Purpose: Review redundant empty scalar dynamic String initializers.
' Responsibilities: Compiler-selected storage, exact constant values and sites.
' This file intentionally does NOT parse declaration syntax or evaluate calls.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_STRING_DECLARATION_RULES_BI
#Define FB_LINTER_STRING_DECLARATION_RULES_BI

Sub RunStringDeclarationChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SemanticStringDeclarationRulesEnabled() = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If StringDeclarationsAvailable(ModuleOrdinal) = 0 Then
            RecordAnalysisFailure "fb-linter: scalar String declarations are unavailable for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As StringDeclarationInput Inputs()
    Dim As LongInt InputCount
    If IndexStringDeclarations(Inputs(), InputCount) = 0 Then
        RecordAnalysisFailure "fb-linter: scalar String declarations are incomplete for " + RootPath: Exit Sub
    End If
    Dim As Long Pending()
    Dim As LongInt PendingCount
    ReDim Pending(0 To InputCount)
    For Slot As LongInt = 1 To InputCount
        With Inputs(Slot)
            If .ExpressionRow = 0 Then Continue For
            Dim As LongInt ValueRow = Schema27Find("C", "expression", Schema27Value(.ExpressionRow, 1))
            Dim As String ValueKind = Schema27Value(ValueRow, 3)
            ' Only a compiler-valued empty literal or folded constant is
            ' redundant. A call may return empty while still doing work.
            If ValueRow = 0 OrElse (ValueKind <> "bytes" AndAlso ValueKind <> "wide-units") OrElse _
               Len(Schema27Value(ValueRow, 4)) <> 0 OrElse Schema27Value(.ExpressionRow, 11) = "overloaded" OrElse _
               Schema27Number(.ExpressionRow, 8) = FBLINT_SEMANTIC_NODE_CLASS_CALL Then Continue For
            PendingCount += 1: Pending(PendingCount) = CLng(Slot)
        End With
    Next Slot
    If PendingCount > 0 AndAlso PendingCount > STRING_DECLARATION_WORK_LIMIT \ _
       (CLngInt(FindingHashMaximumBucketCount) + PendingCount) Then
        RecordAnalysisFailure "fb-linter: scalar String publication budget exceeded for " + RootPath: Exit Sub
    End If
    For Ordinal As LongInt = 1 To PendingCount
        Dim As String SitePath = RootPath
        Dim As Integer SiteLine, SiteColumn = 1
        With Inputs(Pending(Ordinal))
            DeclarationTypeSite .PropertyRow, .SourceId, .StatementRow, RootPath, SitePath, SiteLine, SiteColumn, -1
            If SiteLine > 0 Then
                ConstantReportAt SitePath, SiteLine, SiteColumn, "FBL-DECL-031", _
                    "Dynamic String '" + Schema27Value(.SymbolRow, 2) + _
                    "' already defaults to empty; review the redundant empty initializer.", "decl"
            End If
        End With
    Next Ordinal
End Sub

#EndIf
' end of fb_linter_string_declaration_rules.bi
