' Project: fb-linter physical source budgets
' File: fb_linter_source_budgets.bi
' Purpose: Apply file-level presentation budgets to actual physical source views.
' Responsibilities: Native line counts, bounded cache ranges and real suppressions.
' This file intentionally does NOT count expanded program or runtime AST size.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SOURCE_BUDGETS_BI
#Define FB_LINTER_SOURCE_BUDGETS_BI

Function SourceBudgetRulesEnabled() As Integer
    Return (Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso _
        Options.MaxModuleLines > 0 AndAlso RuleIsEnabled("FBL-DESIGN-003", "design")
End Function

Function SourceBudgetReadView(ByRef FilePath As String, ByVal CacheIndex As Integer, _
    ByRef FirstLineIndex As Integer, ByRef LineCount As Integer, ByRef WideSource As Integer) As Integer

    If CacheIndex < 0 OrElse CacheIndex >= SourceCacheFileCount Then
        RecordAnalysisFailure "fb-linter: physical source-budget view unavailable for " + FilePath: Return 0
    End If
    With SourceCacheFiles(CacheIndex)
        If Len(.UnicodeError) > 0 OrElse .RawByteLength > SOURCE_UNICODE_MAX_BYTES Then
            RecordAnalysisFailure "fb-linter: invalid or oversized source-budget view for " + FilePath: Return 0
        End If
        WideSource = .HasWideEncoding
        If WideSource Then
            FirstLineIndex = .FirstUnicodeLineIndex: LineCount = .UnicodeLineCount
            If FirstLineIndex < 0 OrElse LineCount < 0 OrElse FirstLineIndex > SourceCacheUnicodeLineCount OrElse _
               LineCount > SourceCacheUnicodeLineCount - FirstLineIndex Then
                RecordAnalysisFailure "fb-linter: invalid decoded source-budget range for " + FilePath: Return 0
            End If
        Else
            FirstLineIndex = .FirstLineIndex: LineCount = .LineCount
            If FirstLineIndex < 0 OrElse LineCount < 0 OrElse FirstLineIndex > SourceCacheLineCount OrElse _
               LineCount > SourceCacheLineCount - FirstLineIndex Then
                RecordAnalysisFailure "fb-linter: invalid byte source-budget range for " + FilePath: Return 0
            End If
            If .EndingStyleFactsValid = 0 Then LineCount = 0
        End If
    End With
    If LineCount > SOURCE_UNICODE_MAX_LINES Then
        RecordAnalysisFailure "fb-linter: source-budget view exceeds the line limit for " + FilePath: Return 0
    End If
    Return -1
End Function

Sub RunSourceBudgetChecks(ByRef FilePath As String, ByVal CacheIndex As Integer)
    If SourceBudgetRulesEnabled() = 0 Then Exit Sub
    Dim As String ExtensionText = FileExtensionLower(FilePath)
    If ExtensionText <> ".bas" AndAlso ExtensionText <> ".bi" Then Exit Sub
    ' Default style review leaves imported bindings alone. Explicit selection
    ' owns every supplied native source file, including external-looking paths.
    If SelectedRuleCount = 0 AndAlso PathLooksExternalIncludeBinding(FilePath) Then Exit Sub
    Dim As Integer FirstLineIndex, LineCount, WideSource
    If SourceBudgetReadView(FilePath, CacheIndex, FirstLineIndex, LineCount, WideSource) = 0 Then Exit Sub
    If LineCount > Options.MaxModuleLines Then
        ' A module budget has no single offending statement. Use its real
        ' first line so file policy and suppression consumption stay located.
        AddFinding FilePath, 1, 1, "FBL-DESIGN-003", SEVERITY_WARNING, "design", _
            "Module contains " + LTrim(Str(LineCount)) + " physical source lines; configured limit " + _
            LTrim(Str(Options.MaxModuleLines)) + "."
    End If
End Sub

#EndIf
' end of fb_linter_source_budgets.bi
