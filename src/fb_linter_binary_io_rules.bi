' Project: fb-linter
' File: fb_linter_binary_io_rules.bi
' Purpose: Review the typed values actually transferred through raw GET/PUT.
' Responsibilities: Pointer addresses, record state and external encodings.
' This file intentionally does NOT infer file use from names or OPEN spelling.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_BINARY_IO_RULES_BI
#Define FB_LINTER_BINARY_IO_RULES_BI

Function BinaryIoRulesEnabled() As Integer
    Return (RuleIsEnabled("FBL-IO-006", "io") OrElse RuleIsEnabled("FBL-IO-007", "io") OrElse _
        RuleIsEnabled("FBL-IO-008", "io") OrElse RuleIsEnabled("FBL-STR-009", "str") OrElse _
        RuleIsEnabled("FBL-STR-006", "str"))
End Function

Sub BinaryIoTransferIndex(Aliases() As LongInt, LiveCalls() As UByte, ByRef MaxExpressionId As LongInt, ByRef WorkLeft As LongInt)
    ReDim Aliases(0 To UBound(ContractSymbols))
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 5) = "canonical-symbol" Then Aliases(Schema27Number(RowIndex, 2)) = Schema27Number(RowIndex, 4)
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("E")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Number(RowIndex, 1) > MaxExpressionId Then MaxExpressionId = Schema27Number(RowIndex, 1)
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ReDim LiveCalls(0 To MaxExpressionId)
    BinaryLayoutLiveCallIndex Aliases(), LiveCalls(), WorkLeft
End Sub

Sub BinaryIoFixedField(ByRef RootPath As String, ByVal SymbolId As LongInt)
    Dim As LongInt DeclarationIndex = ContractSymbols(SymbolId).FirstDeclaration - 1
    If DeclarationIndex < 0 Then Exit Sub
    With ContractDeclarations(DeclarationIndex)
        ContractReportAt RootPath, .SourcePath, .LineNumber, .StartColumn, "FBL-STR-009", "str", _
            "fixed-length String field belongs to a record transferred raw; define its padding and external character representation explicitly."
    End With
End Sub

Sub RunBinaryIoChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse BinaryIoRulesEnabled() = 0 OrElse _
       Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "file-transfer-inputs"), 3) <> "available" Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: typed binary I/O inputs are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = MEMORY_SEMANTIC_WORK_LIMIT
    Dim As LongInt Aliases(), MaxExpressionId
    Dim As UByte LiveCalls(), Findings(), RawTypes()
    BinaryIoTransferIndex Aliases(), LiveCalls(), MaxExpressionId, WorkLeft
    ReDim Findings(0 To MaxExpressionId): ReDim RawTypes(0 To UBound(ContractSymbols))
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "expression" AndAlso Schema27Value(RowIndex, 3) = "file-transfer-kind" Then
            Dim As LongInt ExpressionId = Schema27Number(RowIndex, 2)
            If LiveCalls(ExpressionId) Then
                Dim As LongInt InputRow = Schema27Find("E", Schema27Value(Schema27Find("K", "expression", LTrim(Str(ExpressionId)), "file-transfer-operand"), 4))
                Dim As LongInt DataTypeId = Schema27Number(InputRow, 12)
                Dim As LongInt TypeId = ContractResolveSymbol(Schema27Number(InputRow, 14), Aliases(), WorkLeft)
                ' String scalar overloads transfer character contents. Inline
                ' record fields instead contribute descriptors and lifetime.
                Dim As Integer Traits = BinaryLayoutTraits(DataTypeId, TypeId, WorkLeft)
                If (DataTypeId And &H1E0) <> 0 Then Findings(ExpressionId) Or= 1
                If (DataTypeId And &H1FF) = 20 Then
                    BinaryLayoutMarkRaw TypeId, RawTypes(), WorkLeft
                    If Traits And (BINARY_LAYOUT_NATIVE Or BINARY_LAYOUT_MANAGED Or BINARY_LAYOUT_POINTER) Then Findings(ExpressionId) Or= 2
                End If
                If Traits And (BINARY_LAYOUT_NATIVE Or BINARY_LAYOUT_POINTER Or BINARY_LAYOUT_ENCODING) Then Findings(ExpressionId) Or= 4
                If Traits And BINARY_LAYOUT_WIDE Then Findings(ExpressionId) Or= 8
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: binary I/O work budget exceeded for " + RootPath: Exit Sub
    For ExpressionId As LongInt = 1 To UBound(Findings)
        If Findings(ExpressionId) = 0 Then Continue For
        Dim As LongInt InputRow = Schema27Find("E", Schema27Value(Schema27Find("K", "expression", LTrim(Str(ExpressionId)), "file-transfer-operand"), 4))
        If Findings(ExpressionId) And 1 Then NumericSemanticReport RootPath, InputRow, 0, "FBL-IO-006", _
            "raw GET/PUT transfers the pointer value, including its process address, rather than the referenced contents.", "io"
        If Findings(ExpressionId) And 2 Then NumericSemanticReport RootPath, InputRow, 0, "FBL-IO-007", _
            "raw GET/PUT transfers a record with managed state, pointer addresses or native integer widths; define a serialized record.", "io"
        If Findings(ExpressionId) And 4 Then NumericSemanticReport RootPath, InputRow, 0, "FBL-IO-008", _
            "raw GET/PUT exposes native integer widths, addresses or Boolean/wide-character representation; define the external encoding.", "io"
        If Findings(ExpressionId) And 8 Then NumericSemanticReport RootPath, InputRow, 0, "FBL-STR-006", _
            "raw GET/PUT transfers native wide-character storage; define its external character width and encoding.", "str"
    Next ExpressionId
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        With ContractSymbols(SymbolId)
            If .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD AndAlso .OriginText = "source" AndAlso _
               (.DataTypeId And &H1FF) = 18 AndAlso .OwnerId > 0 AndAlso .OwnerId <= UBound(RawTypes) Then
                If RawTypes(.OwnerId) Then BinaryIoFixedField RootPath, SymbolId
            End If
        End With
    Next SymbolId
End Sub

#EndIf
' end of fb_linter_binary_io_rules.bi
