' Project: fb-linter
' File: fb_linter_for_ownership_rules.bi
' Purpose: Review accepted FOR nesting and direct source writes by identity.
' Responsibilities: Counter reuse, counter writes and captured bound mutations.
' This file intentionally does NOT parse NEXT lists or infer indirect callee writes.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_FOR_OWNERSHIP_RULES_BI
#Define FB_LINTER_FOR_OWNERSHIP_RULES_BI

Const FOR_OWNERSHIP_DEPTH_LIMIT As Integer = 128

Function ForOwnershipCounter(ByVal StatementRow As LongInt) As LongInt
    Return Schema27Rows(StatementRow).WorkValue
End Function

' Only direct source variables in an original limit are tracked here. Compound
' inputs require a dependency walk; indirect writes and callee effects require
' separate alias/effect observations. None are approximated by a name search.
Function ForOwnershipLimitSymbol(ByVal StatementRow As LongInt, ByVal CounterId As LongInt, ByRef WorkLeft As LongInt, _
    ByVal BoundKind As String = "limit") As LongInt
    Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(Schema27Find("K", "symbol", _
        LTrim(Str(CounterId)), "for-" + BoundKind + "-expression:" + Schema27Value(StatementRow, 1)), 4))
    Dim As Integer Depth
    Do While ExpressionRow > 0
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > FOR_OWNERSHIP_DEPTH_LIMIT Then WorkLeft = -1: Return 0
        Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
        If Schema27Value(OperandRow, 2) <> "group" AndAlso Schema27Value(OperandRow, 2) <> "cast" Then Exit Do
        ExpressionRow = Schema27Find("E", Schema27Value(OperandRow, 4))
    Loop
    If Schema27Number(ExpressionRow, 8) = 17 Then Return Schema27Number(ExpressionRow, 13)
    If Schema27Number(ExpressionRow, 8) = 20 Then
        ' No-op conversions can preserve an implicit ByRef value while its
        ' reported range expands to the conversion. The parser's named-value
        ' receipt owns that identity independently of the spelling/range.
        Dim As LongInt NamedId = Schema27Number(Schema27Find("K", "expression", _
            Schema27Value(ExpressionRow, 1), "bound-value-symbol"), 4)
        If NamedId > 0 AndAlso NamedId <= UBound(ContractSymbols) Then
            With ContractSymbols(NamedId)
                If .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso .ArrayRank = 0 AndAlso _
                   (.Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF)) <> 0 Then Return NamedId
            End With
        End If
    End If
    If Schema27Number(ExpressionRow, 8) <> 20 OrElse Schema27Number(ExpressionRow, 2) <> 1 Then Return 0
    ' A scalar BYREF formal is read through an implicit DEREF. Its written
    ' binding covers the same compiler-observed expression range and has the
    ' same declared value type. Explicit pointer dereferences differ in range
    ' or declared pointer type, and therefore do not establish this identity.
    Dim As LongInt BindingRow = Schema27First("B"), BindingOrdinal = 1, FoundId
    Do While BindingRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema27Value(BindingRow, 2) = "reference" AndAlso Schema27Number(BindingRow, 3) = 1 AndAlso _
           Schema27Rows(BindingRow).ModuleOrdinal = Schema27Rows(ExpressionRow).ModuleOrdinal AndAlso _
           Schema27Value(Schema27Find("OWN", "binding", LTrim(Str(BindingOrdinal))), 3) = Schema27Value(StatementRow, 1) Then
            If ComparablePath(Schema27Value(BindingRow, 4)) = ComparablePath(Schema27Value(ExpressionRow, 3)) AndAlso _
               Schema27Value(BindingRow, 5) = Schema27Value(ExpressionRow, 4) AndAlso _
               Schema27Value(BindingRow, 6) = Schema27Value(ExpressionRow, 5) AndAlso _
               Schema27Value(BindingRow, 7) = Schema27Value(ExpressionRow, 6) AndAlso _
               Schema27Value(BindingRow, 8) = Schema27Value(ExpressionRow, 7) Then
                Dim As LongInt SymbolRow = Schema27Find("S", Schema27Value(BindingRow, 1))
                If Schema27Number(SymbolRow, 3) = 1 AndAlso _
                   (Schema27Number(SymbolRow, 4) And &H1FF) = (Schema27Number(ExpressionRow, 12) And &H1FF) AndAlso _
                   Schema27Value(SymbolRow, 5) = Schema27Value(ExpressionRow, 14) Then
                    If FoundId > 0 AndAlso FoundId <> Schema27Number(BindingRow, 1) Then Return 0
                    FoundId = Schema27Number(BindingRow, 1)
                End If
            End If
        End If
        BindingOrdinal += 1
        BindingRow = Schema27Rows(BindingRow).NextTag
    Loop
    Return FoundId
End Function

Sub ForOwnershipObserve(ByVal StatementRow As LongInt, ByVal SymbolId As LongInt, ByVal IsNested As Integer, _
    ByRef WorkLeft As LongInt, Pending() As UByte)
    Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(StatementRow, 3))
    Dim As Integer Depth
    Do While BlockRow > 0
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > FOR_OWNERSHIP_DEPTH_LIMIT Then WorkLeft = -1: Exit Sub
        If Schema27Value(BlockRow, 5) = "for" Then
            Dim As LongInt HeaderRow = Schema27Find("ST", Schema27Value(BlockRow, 3))
            Dim As LongInt CounterId = ForOwnershipCounter(HeaderRow)
            If CounterId = SymbolId Then
                If IsNested Then
                    Pending(StatementRow) Or= 2
                Else
                    Pending(StatementRow) Or= 1
                End If
            End If
            If IsNested = 0 AndAlso CounterId > 0 AndAlso Schema27Rows(HeaderRow).WorkOrdinal = SymbolId Then Pending(StatementRow) Or= 4
        End If
        BlockRow = Schema27Find("BLK", Schema27Value(BlockRow, 2))
    Loop
End Sub

#Include Once "fb_linter_captured_bounds.bi"

Sub RunForOwnershipChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse _
       (RuleIsEnabled("FBL-LOOP-004", "loop") = 0 AndAlso RuleIsEnabled("FBL-LOOP-008", "loop") = 0 AndAlso _
        RuleIsEnabled("FBL-LOOP-018", "loop") = 0) Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "for-counter-identities"), 3) <> "available" OrElse _
           (RuleIsEnabled("FBL-LOOP-018", "loop") AndAlso _
            Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "scalar-for-bound-inputs"), 3) <> "available") Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: accepted FOR ownership facts are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    If RuleIsEnabled("FBL-LOOP-018", "loop") Then RunCapturedBoundChecks RootPath
    If RuleIsEnabled("FBL-LOOP-004", "loop") = 0 AndAlso RuleIsEnabled("FBL-LOOP-008", "loop") = 0 Then Exit Sub
    Dim As LongInt WorkLeft = NUMERIC_SEMANTIC_WORK_LIMIT
    Dim As UByte Pending()
    ReDim Pending(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        Schema27Rows(RowIndex).WorkValue = 0
        Schema27Rows(RowIndex).WorkOrdinal = 0
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(Schema27Value(RowIndex, 3), 12) = "for-counter:" Then
            Dim As LongInt StatementRow = Schema27Find("ST", Mid(Schema27Value(RowIndex, 3), 13))
            Dim As LongInt CounterId = Schema27Number(RowIndex, 2)
            Schema27Rows(StatementRow).WorkValue = CounterId
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Rows(RowIndex).WorkValue > 0 Then _
            ForOwnershipObserve RowIndex, Schema27Rows(RowIndex).WorkValue, -1, WorkLeft, Pending()
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("ACC")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 2) = "write" OrElse Schema27Value(RowIndex, 2) = "read-write" Then
            Dim As LongInt BindingRow = Schema27Find("B", Schema27Value(RowIndex, 1))
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "binding", Schema27Value(RowIndex, 1)), 3))
            ' A nested FOR initialization has its own counter-reuse policy.
            ' Declarations and ordinary assignments belong to their observed
            ' enclosing blocks; generated NEXT increments have no source binding.
            If StatementRow > 0 AndAlso Schema27Number(StatementRow, 9) <> 281 Then _
                ForOwnershipObserve StatementRow, Schema27Number(BindingRow, 1), 0, WorkLeft, Pending()
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' Macro replacement names can have logical points rather than B ranges.
    ' Surviving assignment nodes retain their source statement and selected
    ' storage identity, so these writes remain observable without invented
    ' bindings at the macro invocation. NEXT lowering belongs to NEXT itself.
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
        If PhaseRow = 0 OrElse Schema27Number(PhaseRow, 4) <> 1 Then Continue For
        Dim As LongInt TargetId
        With ContractNodes(NodeId)
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
                TargetId = .LeftId
            ElseIf .ClassId = FBLINT_SEMANTIC_NODE_CLASS_BOP AndAlso .OperatorOptionsKnown AndAlso _
                   (.OperatorOptions And 1) = 0 AndAlso .BranchTargetId = 0 Then
                TargetId = .LeftId
            End If
        End With
        If TargetId < 1 OrElse TargetId > UBound(ContractNodes) Then Continue For
        If ContractNodes(TargetId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR Then Continue For
        Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", LTrim(Str(NodeId))), 3))
        Dim As LongInt TokenId = Schema27Number(StatementRow, 9)
        If StatementRow > 0 AndAlso TokenId <> 281 AndAlso TokenId <> 283 Then _
            ForOwnershipObserve StatementRow, ContractNodes(TargetId).SymbolId, 0, WorkLeft, Pending()
    Next NodeId
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: FOR ownership work budget exceeded for " + RootPath: Exit Sub
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        If Pending(RowIndex) And 1 Then ForSemanticReport RootPath, RowIndex, 0, "FBL-LOOP-004", _
            "compiler-bound FOR counter is directly assigned inside its accepted loop body."
        If Pending(RowIndex) And 2 Then ForSemanticReport RootPath, RowIndex, 0, "FBL-LOOP-008", _
            "nested FOR reuses the compiler identity of an enclosing loop counter."
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
End Sub

#EndIf
' end of fb_linter_for_ownership_rules.bi
