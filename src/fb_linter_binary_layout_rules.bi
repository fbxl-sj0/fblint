' Project: fb-linter
' File: fb_linter_binary_layout_rules.bi
' Purpose: Review actual field layouts and typed raw file transfers.
' Responsibilities: Nested storage, native widths and bound flag declarations.
' This file intentionally does NOT infer disk or network use from type names.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_BINARY_LAYOUT_RULES_BI
#Define FB_LINTER_BINARY_LAYOUT_RULES_BI

Const BINARY_LAYOUT_NATIVE As Integer = 1
Const BINARY_LAYOUT_MANAGED As Integer = 2
Const BINARY_LAYOUT_POINTER As Integer = 4
Const BINARY_LAYOUT_FIXED_STRING As Integer = 8
Const BINARY_LAYOUT_ENCODING As Integer = 16
Const BINARY_LAYOUT_WIDE As Integer = 32

Function BinaryLayoutRulesEnabled() As Integer
    Return (RuleIsEnabled("FBL422", "binary-layout") OrElse RuleIsEnabled("FBL910", "binary-layout") OrElse _
        RuleIsEnabled("FBL911", "binary-layout") OrElse RuleIsEnabled("FBL912", "binary-layout") OrElse _
        RuleIsEnabled("FBL913", "binary-layout") OrElse RuleIsEnabled("FBL914", "binary-layout"))
End Function

' Inline records and bases contribute their storage. A pointer contributes
' only its address, never the pointee's fields. Fixed strings remain bytes;
' dynamic strings, arrays and constructed objects carry managed state.
Function BinaryLayoutTraits(ByVal DataTypeId As LongInt, ByVal TypeId As LongInt, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    If (DataTypeId And &H1E0) <> 0 Then Return BINARY_LAYOUT_POINTER
    Select Case DataTypeId And 31
    Case 1: Return BINARY_LAYOUT_ENCODING
    Case 7: Return BINARY_LAYOUT_ENCODING Or BINARY_LAYOUT_WIDE
    Case 8, 9: Return BINARY_LAYOUT_NATIVE
    Case 17, 26: Return BINARY_LAYOUT_MANAGED
    Case 18: Return BINARY_LAYOUT_FIXED_STRING
    Case 20
    Case Else: Return 0
    End Select
    If TypeId < 1 OrElse TypeId > UBound(ContractSymbols) Then Return 0
    Dim As Integer Traits
    With ContractSymbols(TypeId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT Then Return 0
        If .DefaultConstructorId > 0 OrElse .DestructorId > 0 OrElse .VirtualTableElements > 0 Then Traits Or= BINARY_LAYOUT_MANAGED
        If .BaseTypeId > 0 Then Traits Or= BinaryLayoutTraits(20, .BaseTypeId, WorkLeft, Depth + 1)
        Dim As LongInt FieldId = .FirstField, VisitedCount
        Do While FieldId > 0 AndAlso WorkLeft >= 0
            WorkLeft -= 1: VisitedCount += 1
            If FieldId > UBound(ContractSymbols) OrElse VisitedCount > UBound(ContractSymbols) Then WorkLeft = -1: Return 0
            With ContractSymbols(FieldId)
                If .ArrayIsRuntime Then Traits Or= BINARY_LAYOUT_MANAGED
                Dim As Integer FieldTraits = BinaryLayoutTraits(.DataTypeId, .SubTypeId, WorkLeft, Depth + 1)
                ' A dynamic field contributes its descriptor. The heap's wide
                ' characters are not inline bytes in a transferred record.
                If .ArrayIsRuntime Then FieldTraits And= Not(BINARY_LAYOUT_WIDE)
                Traits Or= FieldTraits
                FieldId = .NextField
            End With
        Loop
    End With
    Return Traits
End Function

Sub BinaryLayoutMarkRaw(ByVal TypeId As LongInt, RawTypes() As UByte, ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0)
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Exit Sub
    If TypeId < 1 OrElse TypeId > UBound(RawTypes) OrElse RawTypes(TypeId) Then Exit Sub
    With ContractSymbols(TypeId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT Then Exit Sub
        RawTypes(TypeId) = 1
        If .BaseTypeId > 0 Then BinaryLayoutMarkRaw .BaseTypeId, RawTypes(), WorkLeft, Depth + 1
        Dim As LongInt FieldId = .FirstField, VisitedCount
        Do While FieldId > 0 AndAlso WorkLeft >= 0
            WorkLeft -= 1: VisitedCount += 1
            If FieldId > UBound(ContractSymbols) OrElse VisitedCount > UBound(ContractSymbols) Then WorkLeft = -1: Exit Sub
            With ContractSymbols(FieldId)
                If (.DataTypeId And &H1FF) = 20 Then BinaryLayoutMarkRaw .SubTypeId, RawTypes(), WorkLeft, Depth + 1
                FieldId = .NextField
            End With
        Loop
    End With
End Sub

Sub BinaryLayoutDeclaration(ByRef RootPath As String, ByVal SymbolId As LongInt, ByRef RuleId As String, ByRef MessageText As String)
    Dim As LongInt DeclarationIndex = ContractSymbols(SymbolId).FirstDeclaration - 1
    If DeclarationIndex < 0 Then Exit Sub
    With ContractDeclarations(DeclarationIndex)
        ContractReportAt RootPath, .SourcePath, .LineNumber, .StartColumn, RuleId, "binary-layout", MessageText
    End With
End Sub

Sub BinaryLayoutSymbolFindings(RawTypes() As UByte, SymbolFindings() As UByte, ByRef WorkLeft As LongInt)
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        With ContractSymbols(SymbolId)
            If .OriginText <> "source" Then Continue For
            If .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT Then
                If PortableRulesEnabled() AndAlso (BinaryLayoutTraits(20, SymbolId, WorkLeft) And BINARY_LAYOUT_NATIVE) Then SymbolFindings(SymbolId) = 1
            ElseIf .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD AndAlso .OwnerId > 0 AndAlso .OwnerId <= UBound(RawTypes) Then
                If RawTypes(.OwnerId) = 0 OrElse (.DataTypeId And &H1E0) <> 0 Then Continue For
                If (.DataTypeId And 31) = 8 OrElse (.DataTypeId And 31) = 9 Then SymbolFindings(SymbolId) Or= 2
                ' This is a declaration naming policy. The name selects the
                ' policy; the compiler establishes the field's signed type.
                Dim As ConversionNumericType FieldType
                If (InStr(.NameText, "FLAG") > 0 OrElse InStr(.NameText, "MASK") > 0) AndAlso _
                   NumericSemanticType(.DataTypeId, .SubTypeId, FieldType, Schema27Rows(Schema27Find("S", LTrim(Str(SymbolId)))).ModuleOrdinal) Then
                    If FieldType.IsSigned AndAlso FieldType.IsFloating = 0 Then SymbolFindings(SymbolId) Or= 4
                End If
            End If
        End With
    Next SymbolId
End Sub

Sub BinaryLayoutLiveCallIndex(Aliases() As LongInt, LiveCalls() As UByte, ByRef WorkLeft As LongInt)
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            Dim As LongInt ExpressionId = Schema27Number(RowIndex, 4)
            If NodeId > 0 AndAlso NodeId <= UBound(ContractNodes) AndAlso ExpressionId > 0 AndAlso ExpressionId <= UBound(LiveCalls) Then
                If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL AndAlso _
                   Schema27Find("K", "expression", LTrim(Str(ExpressionId)), "file-transfer-kind") > 0 AndAlso _
                   Schema27Number(MemorySemanticPhase(NodeId), 4) = 1 Then
                    Dim As LongInt CallRow = Schema27Find("E", LTrim(Str(ExpressionId)))
                    If ContractResolveSymbol(Schema27Number(CallRow, 13), Aliases(), WorkLeft) = ContractNodes(NodeId).SymbolId Then LiveCalls(ExpressionId) = 1
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
End Sub

Sub RunBinaryLayoutChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse BinaryLayoutRulesEnabled() = 0 OrElse _
       Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then Exit Sub
    Dim As Integer NeedsTransfers = (RuleIsEnabled("FBL422", "binary-layout") OrElse RuleIsEnabled("FBL911", "binary-layout") OrElse _
        RuleIsEnabled("FBL912", "binary-layout") OrElse RuleIsEnabled("FBL913", "binary-layout") OrElse RuleIsEnabled("FBL914", "binary-layout"))
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If NeedsTransfers AndAlso Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "file-transfer-inputs"), 3) <> "available" Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: typed file transfer inputs are unavailable for " + RootPath
            Exit Sub
        End If
        If RuleIsEnabled("FBL913", "binary-layout") AndAlso _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "size-query-inputs"), 3) <> "available" Then
            If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                RecordAnalysisFailure "fb-linter: original layout size queries are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = MEMORY_SEMANTIC_WORK_LIMIT, Aliases(), MaxExpressionId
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
    Dim As UByte ExpressionFindings(), SymbolFindings(), RawTypes(), LiveCalls()
    ReDim ExpressionFindings(0 To MaxExpressionId)
    ReDim LiveCalls(0 To MaxExpressionId)
    ReDim SymbolFindings(0 To UBound(ContractSymbols))
    ReDim RawTypes(0 To UBound(ContractSymbols))
    BinaryLayoutLiveCallIndex Aliases(), LiveCalls(), WorkLeft
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "expression" AndAlso Schema27Value(RowIndex, 3) = "file-transfer-kind" Then
            Dim As LongInt ExpressionId = Schema27Number(RowIndex, 2)
            If LiveCalls(ExpressionId) = 0 Then RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
            Dim As LongInt InputRow = Schema27Find("E", Schema27Value(Schema27Find("K", "expression", LTrim(Str(ExpressionId)), "file-transfer-operand"), 4))
            Dim As LongInt DataTypeId = Schema27Number(InputRow, 12)
            Dim As LongInt TypeId = ContractResolveSymbol(Schema27Number(InputRow, 14), Aliases(), WorkLeft)
            ' Scalar String PUT/GET transfers characters through the string
            ' overload. Only inline UDT storage transfers its descriptors.
            If (DataTypeId And &H1FF) = 20 Then
                ExpressionFindings(ExpressionId) = BinaryLayoutTraits(DataTypeId, TypeId, WorkLeft) And _
                    (BINARY_LAYOUT_NATIVE Or BINARY_LAYOUT_MANAGED Or BINARY_LAYOUT_POINTER)
                BinaryLayoutMarkRaw TypeId, RawTypes(), WorkLeft
            ElseIf (DataTypeId And &H1E0) <> 0 Then
                ExpressionFindings(ExpressionId) = BINARY_LAYOUT_POINTER
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    BinaryLayoutSymbolFindings RawTypes(), SymbolFindings(), WorkLeft
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "expression" AndAlso Schema27Value(RowIndex, 3) = "size-query-kind" AndAlso Schema27Value(RowIndex, 4) = "len" Then
            Dim As String IdentityText = Schema27Value(RowIndex, 2)
            Dim As LongInt QueryType = Schema27Number(Schema27Find("K", "expression", IdentityText, "size-query-dtype"), 4)
            Dim As LongInt TypeId = ContractResolveSymbol(Schema27Number(Schema27Find("K", "expression", IdentityText, "size-query-subtype"), 4), Aliases(), WorkLeft)
            If TypeId > 0 AndAlso TypeId <= UBound(RawTypes) AndAlso (QueryType And &H1FF) = 20 AndAlso _
               Schema27Value(Schema27Find("K", "expression", IdentityText, "size-query-input"), 4) = "type" AndAlso RawTypes(TypeId) Then
                If (BinaryLayoutTraits(20, TypeId, WorkLeft) And (BINARY_LAYOUT_NATIVE Or BINARY_LAYOUT_MANAGED Or BINARY_LAYOUT_POINTER)) <> 0 Then _
                    ExpressionFindings(Schema27Number(RowIndex, 2)) Or= 8
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: binary layout work budget exceeded for " + RootPath: Exit Sub
    For ExpressionId As LongInt = 1 To UBound(ExpressionFindings)
        Dim As LongInt InputRow = Schema27Find("E", Schema27Value(Schema27Find("K", "expression", LTrim(Str(ExpressionId)), "file-transfer-operand"), 4))
        If (ExpressionFindings(ExpressionId) And BINARY_LAYOUT_MANAGED) Then NumericSemanticReport RootPath, InputRow, 0, "FBL911", _
            "compiler-selected raw file transfer stores a record with managed fields or lifetime operations; serialize its values explicitly.", "binary-layout"
        If (ExpressionFindings(ExpressionId) And BINARY_LAYOUT_POINTER) Then NumericSemanticReport RootPath, InputRow, 0, "FBL912", _
            "compiler-selected raw file transfer contains pointer addresses; serialize referenced values explicitly.", "binary-layout"
        If (ExpressionFindings(ExpressionId) And 8) Then NumericSemanticReport RootPath, Schema27Find("E", LTrim(Str(ExpressionId))), 0, "FBL913", _
            "LEN(Type) exposes target-dependent or managed storage for a type transferred raw; define the external record size explicitly.", "binary-layout"
    Next ExpressionId
    For SymbolId As LongInt = 1 To UBound(SymbolFindings)
        If (SymbolFindings(SymbolId) And 1) Then BinaryLayoutDeclaration RootPath, SymbolId, "FBL910", _
            "compiler layout contains native Integer or UInteger fields; use explicit widths for a portable record layout."
        If (SymbolFindings(SymbolId) And 2) Then BinaryLayoutDeclaration RootPath, SymbolId, "FBL422", _
            "compiler binds this native-width field to a type transferred raw by GET/PUT; define its external width explicitly."
        If (SymbolFindings(SymbolId) And 4) Then BinaryLayoutDeclaration RootPath, SymbolId, "FBL914", _
            "compiler selects signed integer storage for a flag or mask field in a raw file record; review an unsigned explicit-width type."
    Next SymbolId
End Sub

#EndIf
' end of fb_linter_binary_layout_rules.bi
