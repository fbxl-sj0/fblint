' Project: fb-linter
' File: fb_linter_compiler_diagnostic_rules.bi
' Purpose: Review compiler-rejected buffers, counters and declaration bindings.
' Responsibilities: Typed parser context and compiler-owned diagnostic points.
' This file intentionally does NOT accept a failed module as an AST model.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_COMPILER_DIAGNOSTIC_RULES_BI
#Define FB_LINTER_COMPILER_DIAGNOSTIC_RULES_BI

Const COMPILER_DIAGNOSTIC_IDENTIFIER_MAX_BYTES As LongInt = 128

' The compiler owns both the failed lookup spelling and its physical point.
' Validate every matching record before any rule in this pass can publish so a
' damaged or older diagnostic bundle cannot produce a partial result set.
Private Function CompilerUndefinedNameDiagnosticsReady(ByRef RootPath As String) As Integer
    For Index As LongInt = 0 To CompilerDiagnosticCount - 1
        With CompilerDiagnostics(Index)
            If .SeverityText <> "error" OrElse .Code <> 42 Then Continue For
            If .PhysicalPoint = 0 OrElse .PhysicalLine < 1 OrElse _
               .PhysicalLine > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
               .PhysicalColumn < 0 OrElse _
               .PhysicalColumn >= CONSTRUCT_METRIC_POSITION_LIMIT Then
                RecordAnalysisFailure "fb-linter: compiler unresolved-name diagnostic point is unavailable for " + RootPath
                Return 0
            End If
            If Len(.DetailText) < 1 OrElse _
               Len(.DetailText) > COMPILER_DIAGNOSTIC_IDENTIFIER_MAX_BYTES Then
                RecordAnalysisFailure "fb-linter: compiler unresolved-name diagnostic spelling is unavailable for " + RootPath
                Return 0
            End If
            For Position As LongInt = 1 To Len(.DetailText)
                Dim As Integer CharacterCode = Asc(.DetailText, Position)
                If CharacterCode < 32 OrElse CharacterCode = 127 Then
                    RecordAnalysisFailure "fb-linter: compiler unresolved-name diagnostic spelling is unsafe for " + RootPath
                    Return 0
                End If
            Next Position
        End With
    Next Index
    Return -1
End Function

Sub RunCompilerDiagnosticChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse _
       (RuleIsEnabled("FBL-STR-003", "str") = 0 AndAlso RuleIsEnabled("FBL-LOOP-005", "loop") = 0 AndAlso _
        RuleIsEnabled("FBL-DECL-014", "decl") = 0 AndAlso RuleIsEnabled("FBL-DECL-003", "decl") = 0 AndAlso _
        RuleIsEnabled("FBL112", "correctness") = 0 AndAlso RuleIsEnabled("FBL601", "control-flow") = 0 AndAlso _
        RuleIsEnabled("FBL-ERR-011", "err") = 0 AndAlso RuleIsEnabled("FBL310", "symbols") = 0 AndAlso _
        RuleIsEnabled("FBL314", "bindings") = 0 AndAlso RuleIsEnabled("FBL321", "type-safety") = 0) Then Exit Sub
    If CompilerDiagnosticsComplete = 0 Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
            RecordAnalysisFailure "fb-linter: complete structured compiler diagnostics are unavailable for " + RootPath
        Exit Sub
    End If
    If ComparablePath(SourceReadPath(RootPath)) <> ComparablePath(CompilerDiagnosticsRoot) Then Exit Sub
    If (RuleIsEnabled("FBL-DECL-014", "decl") OrElse RuleIsEnabled("FBL314", "bindings")) AndAlso _
       CompilerDiagnosticsSignatureMismatchesComplete = 0 Then
        RecordAnalysisFailure "fb-linter: compiler procedure-signature-mismatches diagnostics are unavailable for " + RootPath
    End If
    If RuleIsEnabled("FBL-DECL-003", "decl") AndAlso CompilerDiagnosticsVariableCaseCollisionsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: compiler variable-case-collisions diagnostics are unavailable for " + RootPath
    End If
    If RuleIsEnabled("FBL112", "correctness") AndAlso CompilerDiagnosticsUnclosedProceduresComplete = 0 Then
        RecordAnalysisFailure "fb-linter: compiler unclosed-procedures diagnostics are unavailable for " + RootPath
    End If
    If (RuleIsEnabled("FBL601", "control-flow") OrElse RuleIsEnabled("FBL-ERR-011", "err")) AndAlso _
       CompilerDiagnosticsErrorResumeSyntaxComplete = 0 Then
        RecordAnalysisFailure "fb-linter: compiler error-resume-next-syntax diagnostics are unavailable for " + RootPath
    End If
    If RuleIsEnabled("FBL321", "type-safety") AndAlso CompilerDiagnosticsSuffixAsConflictsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: compiler declaration-suffix-as-conflicts diagnostics are unavailable for " + RootPath
    End If
    If RuleIsEnabled("FBL310", "symbols") AndAlso _
       CompilerUndefinedNameDiagnosticsReady(RootPath) = 0 Then Exit Sub
    For Index As LongInt = 0 To CompilerDiagnosticCount - 1
        With CompilerDiagnostics(Index)
            If .SeverityText <> "error" OrElse .PhysicalPoint = 0 OrElse _
               .PhysicalLine > CONSTRUCT_METRIC_POSITION_LIMIT OrElse .PhysicalColumn >= CONSTRUCT_METRIC_POSITION_LIMIT Then Continue For
            Dim As String RuleId, CategoryText, MessageText
            Select Case .KindText
            Case "line-input-unknown-buffer-capacity"
                RuleId = "FBL-STR-003": CategoryText = "str"
                MessageText = "compiler requires a maximum length for this Line Input character buffer."
            Case "for-next-variable-mismatch", "for-next-counter-binding"
                RuleId = "FBL-LOOP-005": CategoryText = "loop"
                MessageText = "compiler rejected this Next counter binding for its associated For."
            Case "procedure-signature-mismatch"
                RuleId = "FBL-DECL-014": CategoryText = "decl"
                MessageText = "compiler rejected a declaration whose signature conflicts with its native procedure binding."
                ' Native FB_ERRMSG_CALLINGCONVMISMATCH is code 41. Its typed
                ' signature context excludes errors from unrelated declarations.
                If .Code = 41 AndAlso RuleIsEnabled(RuleId, CategoryText) = 0 Then
                    RuleId = "FBL314": CategoryText = "bindings"
                    MessageText = "compiler rejected the definition's calling convention because it differs from its selected declaration."
                End If
            Case "variable-case-collision"
                RuleId = "FBL-DECL-003": CategoryText = "decl"
                MessageText = "compiler rejected a variable whose spelling differs only in case from its conflicting native binding."
            Case "unclosed-procedure"
                RuleId = "FBL112": CategoryText = "correctness"
                MessageText = "compiler reached end of source with an open procedure in its parser stack; review a missing or misplaced routine end statement."
            Case "error-resume-next-syntax"
                RuleId = "FBL-ERR-011": CategoryText = "err"
                If RuleIsEnabled(RuleId, CategoryText) = 0 Then RuleId = "FBL601": CategoryText = "control-flow"
                MessageText = "compiler rejected ON ERROR RESUME NEXT; FreeBASIC uses ON ERROR GOTO and RESUME NEXT inside a handler."
            Case "declaration-suffix-as-conflict"
                RuleId = "FBL321": CategoryText = "type-safety"
                MessageText = "compiler rejected combining a variable's type suffix with an AS declaration; specify its type once."
            Case Else
                ' Native FB_ERRMSG_VARIABLENOTDECLARED is code 42. This is a
                ' completed failed lookup, independent of console wording.
                If .Code <> 42 Then Continue For
                RuleId = "FBL310": CategoryText = "symbols"
                MessageText = "compiler could not resolve '" + UCase(.DetailText) + _
                    "' in its active declaration scope."
            End Select
            Dim As String SitePath = .SourcePath
            If ComparablePath(SitePath) = ComparablePath(CompilerDiagnosticsRoot) Then SitePath = RootPath
            If RuleIsEnabled(RuleId, CategoryText) Then ConstantReportAt SitePath, .PhysicalLine, _
                .PhysicalColumn + 1, RuleId, MessageText, CategoryText
        End With
    Next Index
End Sub

#EndIf
' end of fb_linter_compiler_diagnostic_rules.bi
