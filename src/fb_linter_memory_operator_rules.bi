' Project: fb-linter
' File: fb_linter_memory_operator_rules.bi
' Purpose: Review allocation overload pairs in compiler-defined UDT owners.
' Responsibilities: Ordinary signatures, accessible declarations and exact sites.
' This file intentionally does NOT infer signatures or ownership from source text.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_MEMORY_OPERATOR_RULES_BI
#Define FB_LINTER_MEMORY_OPERATOR_RULES_BI

Type MemoryOperatorPairs
    ScalarNew As LongInt
    ScalarDelete As LongInt
    ArrayNew As LongInt
    ArrayDelete As LongInt
End Type

' FBC requires these ordinary operators to take one ByVal argument. Check the
' accepted formal slot as well: placement overloads must not satisfy a pair.
Function MemoryOperatorKind(ByVal SymbolId As LongInt) As Integer
    With ContractSymbols(SymbolId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse .OriginText <> "source" OrElse _
           .ProcedureKind <> "operator" OrElse .ExplicitCount <> 1 OrElse .VisibilityText <> "public" Then Return 0
        Dim As LongInt OwnerId = .OwnerId
        If OwnerId < 1 OrElse OwnerId > UBound(ContractSymbols) Then Return 0
        If ContractSymbols(OwnerId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT Then Return 0
        Dim As LongInt ParameterIndex = ContractParameterAt(SymbolId, 0)
        If ParameterIndex < 0 OrElse ParameterIndex >= ContractParameterCount Then Return 0
        If ContractParameters(ParameterIndex).ModeText <> "byval" Then Return 0
        Dim As LongInt ParameterId = ContractParameters(ParameterIndex).SymbolId
        If ParameterId < 1 OrElse ParameterId > UBound(ContractSymbols) Then Return 0
        If ContractSymbols(ParameterId).SubTypeId <> 0 OrElse .SubTypeId <> 0 OrElse .ReturnByRef Then Return 0
        Select Case .OperatorText
        Case "allocate", "allocate-array"
            If (.DataTypeId And &H1FF) <> 32 OrElse (ContractSymbols(ParameterId).DataTypeId And &H1FF) <> 9 Then Return 0
            If .OperatorText = "allocate" Then Return 1 Else Return 3
        Case "deallocate", "deallocate-array"
            If .DataTypeId <> 0 OrElse (ContractSymbols(ParameterId).DataTypeId And &H1FF) <> 32 Then Return 0
            If .OperatorText = "deallocate" Then Return 2 Else Return 4
        End Select
    End With
    Return 0
End Function

Sub MemoryOperatorReport(ByRef RootPath As String, ByVal SymbolId As LongInt, _
    ByVal StatementId As LongInt, ByRef PresentText As String, ByRef MissingText As String)
    Dim As LongInt RowIndex = Schema27Find("DCL", LTrim(Str(ContractSymbols(SymbolId).ProcedurePrototypeRowId)))
    Dim As String SitePath = Schema27Value(RowIndex, 6)
    Dim As LongInt SiteLine = Schema27Number(RowIndex, 7)
    Dim As LongInt SiteColumn = Schema27Number(RowIndex, 8)
    If RowIndex = 0 OrElse Schema27Number(RowIndex, 5) <> 1 Then
        ' An expanded declaration has no physical prototype range. A real
        ' source statement still supplies an honest invocation site.
        Dim As Integer MappedLine, MappedColumn
        EmptyBodyReportSite RootPath, Schema27Find("ST", LTrim(Str(StatementId))), SitePath, MappedLine, MappedColumn
        SiteLine = MappedLine: SiteColumn = MappedColumn - 1
    End If
    If SiteLine < 1 OrElse SiteColumn < 0 Then Exit Sub
    Dim As String MessageText = "compiler-defined Operator " + PresentText + _
        " has no accessible ordinary Operator " + MissingText + " in this UDT."
    ContractReportAt RootPath, SitePath, SiteLine, SiteColumn, "FBL-PTR-033", "ptr", MessageText
End Sub

Sub RunMemoryOperatorChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse Schema27CurrentProducerAvailable() = 0 OrElse _
       ContractFactsComplete = 0 OrElse RuleIsEnabled("FBL-PTR-033", "ptr") = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "procedure-prototype-statements"), 3) <> "available" Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: procedure prototype statements are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    ' Owner IDs are canonical compiler identities. Nested UDTs and types with
    ' the same spelling in different namespaces retain independent pairs.
    Dim As MemoryOperatorPairs Owners()
    ReDim Owners(0 To UBound(ContractSymbols))
    Dim As LongInt Statements()
    ReDim Statements(0 To UBound(ContractSymbols))
    Dim As LongInt WorkLeft = MEMORY_SEMANTIC_WORK_LIMIT
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(Schema27Value(RowIndex, 3), 30) = "procedure-prototype-statement-" Then
            Dim As LongInt SymbolId = Schema27Number(RowIndex, 2)
            If SymbolId > 0 AndAlso SymbolId <= UBound(Statements) Then
                If Statements(SymbolId) = 0 Then Statements(SymbolId) = Schema27Number(RowIndex, 4)
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        Dim As Integer OperatorKind = MemoryOperatorKind(SymbolId)
        If OperatorKind = 0 Then Continue For
        With Owners(ContractSymbols(SymbolId).OwnerId)
            Select Case OperatorKind
            Case 1: .ScalarNew = SymbolId
            Case 2: .ScalarDelete = SymbolId
            Case 3: .ArrayNew = SymbolId
            Case 4: .ArrayDelete = SymbolId
            End Select
        End With
    Next SymbolId
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: allocation operator work budget exceeded for " + RootPath: Exit Sub
    ' Contract reporting owns a per-pass suppression cache. Earlier contract
    ' passes release it before this pass starts; initialize it for these sites.
    ContractSourceSuppressionCount = 0
    ReDim ContractSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1) As Integer
    ReDim ContractSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1) As ContractSourceSuppression
    For OwnerId As LongInt = 1 To UBound(Owners)
        With Owners(OwnerId)
            If .ScalarNew > 0 AndAlso .ScalarDelete = 0 Then MemoryOperatorReport RootPath, .ScalarNew, Statements(.ScalarNew), "New", "Delete"
            If .ScalarDelete > 0 AndAlso .ScalarNew = 0 Then MemoryOperatorReport RootPath, .ScalarDelete, Statements(.ScalarDelete), "Delete", "New"
            If .ArrayNew > 0 AndAlso .ArrayDelete = 0 Then MemoryOperatorReport RootPath, .ArrayNew, Statements(.ArrayNew), "New[]", "Delete[]"
            If .ArrayDelete > 0 AndAlso .ArrayNew = 0 Then MemoryOperatorReport RootPath, .ArrayDelete, Statements(.ArrayDelete), "Delete[]", "New[]"
        End With
    Next OwnerId
    ContractSourceSuppressionCount = 0
    Erase ContractSuppressionSources
    Erase ContractSourceSuppressions
End Sub

#EndIf
' end of fb_linter_memory_operator_rules.bi
