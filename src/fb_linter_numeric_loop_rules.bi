' Project: fb-linter
' File: fb_linter_numeric_loop_rules.bi
' Purpose: Review compiler-selected loop steps and numeric declaration policies.
' Responsibilities: Original step values, counter types and bound Single names.
' This file intentionally does NOT parse FOR headers or declaration type text.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_NUMERIC_LOOP_RULES_BI
#Define FB_LINTER_NUMERIC_LOOP_RULES_BI

' The names below describe this project's declaration policy. They never
' establish a type: the compiler must independently select scalar Single.
Function NumericLoopSingleName(ByRef NameText As String) As Integer
    Dim As String UpperName = UCase(NameText)
    Return (InStr(UpperName, "COUNT") > 0 OrElse InStr(UpperName, "OFFSET") > 0 OrElse _
        InStr(UpperName, "SIZE") > 0 OrElse InStr(UpperName, "BYTE") > 0 OrElse InStr(UpperName, "PIXEL") > 0)
End Function

Sub RunNumericLoopChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse _
       (RuleIsEnabled("FBL425", "type-safety") = 0 AndAlso RuleIsEnabled("FBL434", "numeric") = 0) Then Exit Sub
    Dim As LongInt WorkLeft = NUMERIC_SEMANTIC_WORK_LIMIT
    Dim As LongInt Aliases()
    ReDim Aliases(0 To UBound(ContractSymbols))
    Dim As LongInt AliasRow = Schema27First("H")
    Do While AliasRow > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(AliasRow, 5) = "canonical-symbol" Then Aliases(Schema27Number(AliasRow, 2)) = Schema27Number(AliasRow, 4)
        AliasRow = Schema27Rows(AliasRow).NextTag
    Loop
    Dim As UByte SingleFindings()
    ReDim SingleFindings(0 To UBound(ContractSymbols))
    If RuleIsEnabled("FBL434", "numeric") Then
        For SymbolId As LongInt = 1 To UBound(ContractSymbols)
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit For
            With ContractSymbols(SymbolId)
                If (.ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse .ClassId = 12) AndAlso _
                   .OriginText = "source" AndAlso (.DataTypeId And &H1FF) = 15 AndAlso .SubTypeId = 0 AndAlso _
                   NumericLoopSingleName(.NameText) Then SingleFindings(SymbolId) = 1
            End With
        Next SymbolId
    End If
    Dim As LongInt RowIndex = Schema27First("K")
    Dim As LongInt Pending(), PendingCount
    ReDim Pending(0 To Schema27Count("ST"))
    If RuleIsEnabled("FBL425", "type-safety") Then
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "scalar-for-step-inputs"), 3) <> "available" Then
                If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                    RecordAnalysisFailure "fb-linter: original scalar FOR steps are unavailable for " + RootPath
                Exit Sub
            End If
        Next ModuleOrdinal
        Do While RowIndex > 0 AndAlso WorkLeft >= 0
            WorkLeft -= 1
            If Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(Schema27Value(RowIndex, 3), 20) = "for-step-expression:" Then
                Dim As LongInt CounterId = ContractResolveSymbol(Schema27Number(RowIndex, 2), Aliases(), WorkLeft)
                Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 4))
                Dim As ConversionNumericType CounterType
                If CounterId > 0 AndAlso CounterId <= UBound(ContractSymbols) AndAlso ExpressionRow > 0 Then
                    With ContractSymbols(CounterId)
                        If NumericSemanticType(.DataTypeId, .SubTypeId, CounterType, Schema27Rows(RowIndex).ModuleOrdinal) AndAlso _
                           CounterType.IsFloating = 0 AndAlso CounterType.IsSigned = 0 AndAlso NumericSemanticNegative(ExpressionRow) Then
                            If PendingCount >= UBound(Pending) Then WorkLeft = -1: Exit Do
                            Pending(PendingCount) = ExpressionRow: PendingCount += 1
                        End If
                    End With
                End If
            End If
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
    End If
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: numeric loop work budget exceeded for " + RootPath: Exit Sub
    For Index As LongInt = 0 To PendingCount - 1
        NumericSemanticReport RootPath, Pending(Index), 0, "FBL425", _
            "compiler-selected unsigned FOR counter uses a negative original STEP; review termination at the unsigned boundary.", "type-safety"
    Next Index
    For SymbolId As LongInt = 1 To UBound(SingleFindings)
        If SingleFindings(SymbolId) = 0 Then Continue For
        Dim As LongInt DeclarationIndex = ContractSymbols(SymbolId).FirstDeclaration - 1
        If DeclarationIndex < 0 Then Continue For
        With ContractDeclarations(DeclarationIndex)
            ContractReportAt RootPath, .SourcePath, .LineNumber, .StartColumn, "FBL434", "numeric", _
                "compiler selects Single for a declaration named as a counter, offset, size, byte count or pixel coordinate; review its integer precision."
        End With
    Next SymbolId
End Sub

#EndIf
' end of fb_linter_numeric_loop_rules.bi
