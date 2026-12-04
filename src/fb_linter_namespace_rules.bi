' Project: fb-linter namespace presentation policies
' File: fb_linter_namespace_rules.bi
' Purpose: Review a named namespace repeating its immediate parent's name.
' Responsibilities: Actual owners, physical declaration sites and bounded publication.
' This file intentionally does NOT infer scopes, flatten namespaces or rename APIs.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_NAMESPACE_RULES_BI
#Define FB_LINTER_NAMESPACE_RULES_BI

' Normalized schema namespace class, also used by the contract reader. This is
' not the datatype slot: namespace values have a different numeric type ID.
Const NAMESPACE_POLICY_SYMBOL_CLASS As Integer = 8

Function NamespaceRepeatsParent(ByVal SymbolId As LongInt) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        If .ClassId <> NAMESPACE_POLICY_SYMBOL_CLASS OrElse .OriginText <> "source" OrElse _
           Len(.NameText) = 0 Then Return 0
        Dim As LongInt ParentId = .OwnerId
        If ParentId < 1 OrElse ParentId > UBound(ContractSymbols) Then Return 0
        If ContractSymbols(ParentId).ClassId <> NAMESPACE_POLICY_SYMBOL_CLASS OrElse _
           ContractSymbols(ParentId).OriginText <> "source" Then Return 0
        Return .NameText = ContractSymbols(ParentId).NameText
    End With
End Function

Sub RunNamespaceInceptionChecks(ByRef RootPath As String)
    If (Options.Profile <> "style" AndAlso SelectedRuleCount = 0) OrElse _
       RuleIsEnabled("FBL-NAME-009", "naming") = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
            RecordAnalysisFailure "fb-linter: namespace policy requires complete compiler ownership for " + RootPath
        Exit Sub
    End If
    Dim As Integer Observed(), PendingCount, FileCount
    ReDim Observed(0 To UBound(ContractSymbols))
    Dim As FormalSpanFinding Pending()
    ReDim Pending(0 To 31)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt WorkLeft = FormalSpanWorkBudget(), ByteCount, BindingOrdinal
    Dim As String FailureText
    ' Declaration/reopening observations are distinct from references. Keep a
    ' single physical report per actual namespace, even across included blocks.
    Dim As LongInt RowIndex = Schema27First("B")
    Do While RowIndex > 0
        WorkLeft -= 1: BindingOrdinal += 1
        If WorkLeft < 0 Then FailureText = "namespace binding work budget exceeded": Exit Do
        Dim As LongInt SymbolId = Schema27Number(RowIndex, 1)
        If Schema27Value(RowIndex, 2) <> "declaration" OrElse NamespaceRepeatsParent(SymbolId) = 0 Then
            RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
        End If
        ' The legacy B flag also rejects #line remapping. LOC independently
        ' proves the physical spelling; only an actual expansion receipt
        ' establishes that this observation belongs to generated code.
        If Schema27Find("MR", "binding", LTrim(Str(BindingOrdinal)), "name") > 0 Then
            If Observed(SymbolId) = 0 Then Observed(SymbolId) = 1
            RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
        End If
        If Observed(SymbolId) = 2 Then RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
        Dim As LongInt LocationRow = Schema27Find("LOC", "binding", LTrim(Str(BindingOrdinal)), "range")
        If Schema27Value(LocationRow, 11) <> "mapped" Then
            FailureText = "namespace physical declaration coordinates are unavailable": Exit Do
        End If
        Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
        Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
        If VerifyFormalSpanFile(FileRow, VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then Exit Do
        Dim As LongInt FirstLine = Schema27Number(LocationRow, 5)
        Dim As LongInt FirstColumn = Schema27Number(LocationRow, 6)
        If FirstLine > CONSTRUCT_METRIC_POSITION_LIMIT OrElse FirstColumn >= CONSTRUCT_METRIC_POSITION_LIMIT Then
            FailureText = "namespace reporting coordinates exceed the supported range": Exit Do
        End If
        If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2)
        With Pending(PendingCount)
            .Path = Schema27Value(FileRow, 2)
            .LineNumber = CInt(FirstLine): .ColumnNumber = CInt(FirstColumn + 1)
            If AncestorQualifiedName(SymbolId, .NameText, WorkLeft) = 0 Then
                FailureText = "namespace ownership is cyclic or unsupported": Exit Do
            End If
        End With
        PendingCount += 1: Observed(SymbolId) = 2
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' A generated name may have only a symbol-level declaration origin rather
    ' than a B range. This is known nonphysical evidence, not a missing record.
    RowIndex = Schema27First("MR")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "namespace macro work budget exceeded": Exit Do
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso _
           Left(Schema27Value(RowIndex, 4), 12) = "declaration-" Then
            Dim As LongInt SymbolId = Schema27Number(RowIndex, 2)
            If NamespaceRepeatsParent(SymbolId) AndAlso Observed(SymbolId) = 0 Then Observed(SymbolId) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' Compiler identities are positive; slot zero is reserved for no symbol.
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "namespace completeness work budget exceeded": Exit For
        If NamespaceRepeatsParent(SymbolId) AndAlso Observed(SymbolId) = 0 Then
            FailureText = "a repeated source namespace lacks declaration evidence": Exit For
        End If
    Next SymbolId
    If Len(FailureText) > 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    If PendingCount > 0 Then
        If PendingCount > WorkLeft \ _
           (CLngInt(FindingHashMaximumBucketCount) + PendingCount) Then
            RecordAnalysisFailure "fb-linter: namespace finding publication budget exceeded for " + RootPath
            Exit Sub
        End If
    End If
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    Dim As String RuleId = "FBL-NAME-009", CategoryText = "naming", MessageText
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            MessageText = "Namespace " + .NameText + _
                " repeats its immediate parent's name; review whether the extra nesting is intentional."
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, MessageText, CategoryText
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_namespace_rules.bi
