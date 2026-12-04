' Project: fb-linter function result policy
' File: fb_linter_return_copy_rules.bi
' Purpose: Review a local value assigned immediately before its Return.
' Responsibilities: Compiler sequence, storage identity and observable copies.
' This file intentionally does NOT parse statements or automatically inline them.
#Ifndef FB_LINTER_RETURN_COPY_RULES_BI
#Define FB_LINTER_RETURN_COPY_RULES_BI

Const RETURN_COPY_SCRATCH_LIMIT As LongInt = 128 * 1024 * 1024
Const RETURN_COPY_HAS_RTTI As LongInt = &H00400000 ' FB_SYMBSTATS_HASRTTI.

Private Function ReturnCopyVariable(ByVal ExpressionRow As LongInt, OriginHeads() As LongInt, _
    NextOrigins() As LongInt, ByRef WorkLeft As LongInt) As LongInt
    ExpressionRow = ExpressionProvenanceOriginal(ExpressionRow, OriginHeads(), NextOrigins(), WorkLeft)
    If ExpressionRow = 0 Then Return 0
    Dim As String IdentityText = Schema27Value(ExpressionRow, 1)
    If Schema27Find("EX", IdentityText) OrElse _
       Schema27Find("K", "expression", IdentityText, "pointer-dereference-operand") OrElse _
       Schema27Find("K", "expression", IdentityText, "pointer-address-operand") OrElse _
       Schema27Find("K", "expression", IdentityText, "pointer-index-operand") Then Return 0
    Dim As LongInt SymbolId = Schema27Number(Schema27Find("K", "expression", IdentityText, "bound-value-symbol"), 4)
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    If ContractSymbols(SymbolId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR Then Return 0
    Return ContractSymbols(SymbolId).CanonicalId
End Function

Private Function ReturnCopyValueType(ByVal VariableId As LongInt, ByRef FailureText As String) As Integer
    With ContractSymbols(VariableId)
        If .ArrayRank <> 0 Then Return 0
        If (.DataTypeId And FBLINT_SEMANTIC_FBC_DATATYPE_POINTER_MASK) <> 0 Then Return -1
        Dim As String TypeName = NativeLifetimeTypeName(VariableId, FailureText)
        If Len(FailureText) Then Return 0
        If TypeName <> "type" Then Return -1
        Dim As LongInt TypeId = .SubTypeId
        If TypeId < 1 OrElse TypeId > UBound(ContractSymbols) Then Return 0
        ' Removing a UDT copy must not remove user copy/destruction behavior.
        ' This follows the compiler's trivial-copy predicate, with assignment
        ' operators excluded because they can have independent side effects.
        With ContractSymbols(TypeId)
            Return .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT AndAlso _
                .DefaultConstructorId = 0 AndAlso .CopyConstructorId = 0 AndAlso .ConstCopyConstructorId = 0 AndAlso .DestructorId = 0 AndAlso _
                .CopyAssignmentId = 0 AndAlso .ConstCopyAssignmentId = 0 AndAlso (.StatusFlags And RETURN_COPY_HAS_RTTI) = 0
        End With
    End With
End Function

' An explicit address or selected reference argument can expose the slot to
' later cleanup. Value reads and ByRef parameters belonging to another variable
' do not make this temporary escape. Complex address places are left opaque;
' no arbitrary pointee alias or storage-layout relation is invented here.
Private Sub ReturnCopyExpose(ByVal ExpressionRow As LongInt, Blocked() As UByte, OpaqueProcedures() As UByte, _
    OriginHeads() As LongInt, NextOrigins() As LongInt, ByRef WorkLeft As LongInt)
    If ExpressionRow = 0 Then WorkLeft = -1: Exit Sub
    ' A selected source argument may have reduced to a variable even when its
    ' written expression contained an identity cast or arithmetic operation.
    ' Its accepted VAR symbol is the storage actually passed to the callee.
    Dim As LongInt NativeSymbol = Schema27Number(ExpressionRow, 13)
    If NativeSymbol > 0 AndAlso NativeSymbol <= UBound(ContractSymbols) AndAlso _
       Schema27Number(ExpressionRow, 8) = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
        If ContractSymbols(NativeSymbol).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR Then
            Blocked(ContractSymbols(NativeSymbol).CanonicalId) = 1: Exit Sub
        End If
    End If
    Dim As LongInt VariableId = ReturnCopyVariable(ExpressionRow, OriginHeads(), NextOrigins(), WorkLeft)
    If VariableId > 0 Then
        Blocked(VariableId) = 1: Exit Sub
    End If
    Dim As LongInt OriginalRow = ExpressionProvenanceOriginal(ExpressionRow, OriginHeads(), NextOrigins(), WorkLeft)
    Dim As LongInt OperationRow = Schema27Find("EX", Schema27Value(OriginalRow, 1))
    ' Computed values create their own argument temporary. They expose no
    ' local slot merely because a Const ByRef formal accepts that value.
    If OperationRow > 0 OrElse Schema27Find("C", "expression", Schema27Value(OriginalRow, 1)) > 0 OrElse _
       Schema27Number(ExpressionRow, 8) = FBLINT_SEMANTIC_NODE_CLASS_CALL Then Exit Sub
    Dim As LongInt SymbolId = Schema27Number(ExpressionRow, 13)
    If SymbolId > 0 AndAlso SymbolId <= UBound(ContractSymbols) Then
        If ContractSymbols(SymbolId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then Exit Sub
    End If
    Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "expression", Schema27Value(ExpressionRow, 1)), 3))
    Dim As LongInt OwnerId = Schema27Number(StatementRow, 4)
    If OwnerId > 0 AndAlso OwnerId <= UBound(OpaqueProcedures) Then OpaqueProcedures(OwnerId) = 1
End Sub

Sub RunSemanticReturnCopyChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled("FBL-RET-010", "ret") = 0 Then Exit Sub
    Dim As String FailureText
    If Schema27CurrentProducerAvailable() = 0 OrElse CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then _
        FailureText = "return copy requires complete compiler observations"
    Dim As String Capabilities(0 To 12) = {"function-result-inputs", "source-assignment-inputs", "assignment-initializers", _
        "value-initializer-copies", "typed-source-expressions", "parsed-expression-origins", "bound-expression-symbols", _
        "parsed-pointer-addresses", "parsed-pointer-dereferences", "parsed-pointer-indexes", _
        "selected-call-argument-inputs", "macro-reference-origins", "declaration-typing-inputs"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Slot As Integer = 0 To UBound(Capabilities)
            If ExpressionReceiptCapability(ModuleOrdinal, Capabilities(Slot)) = 0 Then FailureText = "return copy capability is unavailable: " + Capabilities(Slot)
        Next Slot
    Next ModuleOrdinal
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If (CLngInt(Schema27RowCount) + 1) * (SizeOf(FunctionResultInput) + SizeOf(AssignmentInput) + SizeOf(FormalSpanFinding) + 48) + _
       (CLngInt(UBound(ContractSymbols)) + 1) * 16 > RETURN_COPY_SCRATCH_LIMIT Then
        RecordAnalysisFailure "fb-linter: return copy scratch limit exceeded for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = FormalSpanWorkBudget(), MaxExpressionId, OriginHeads(), NextOrigins()
    Dim As UByte Unevaluated()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    Dim As FunctionResultInput Results()
    Dim As AssignmentInput Assignments()
    Dim As LongInt AssignmentCount
    If IndexFunctionResultInputs(Results()) = 0 OrElse IndexAssignmentInputs(Assignments(), AssignmentCount) = 0 Then
        RecordAnalysisFailure "fb-linter: return copy inputs are incomplete for " + RootPath: Exit Sub
    End If
    Dim As Long AssignmentSlots(), Previous(), Pending(), DeclarationCounts()
    Dim As UByte Blocked(), OpaqueProcedures(), ReferenceFormals()
    ReDim AssignmentSlots(0 To Schema27RowCount), Previous(0 To Schema27RowCount)
    ReDim Pending(0 To Schema27RowCount), DeclarationCounts(0 To Schema27RowCount)
    ReDim Blocked(0 To UBound(ContractSymbols)), OpaqueProcedures(0 To UBound(ContractSymbols)), ReferenceFormals(0 To UBound(ContractSymbols))
    For Slot As LongInt = 1 To AssignmentCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        Dim As LongInt StatementRow = Assignments(Slot).StatementRow
        AssignmentSlots(StatementRow) = IIf(AssignmentSlots(StatementRow) = 0, CLng(Slot), -1)
    Next Slot
    Dim As LongInt RowIndex = Schema27First("G")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As LongInt ParameterId = Schema27Number(RowIndex, 2)
        If ParameterId > 0 AndAlso ParameterId <= UBound(ReferenceFormals) AndAlso _
           Schema20Choice(Schema27Value(RowIndex, 4), "|byref|bydesc|") Then ReferenceFormals(ParameterId) = 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As String KindText = Schema27Value(RowIndex, 3)
        If Schema27Value(RowIndex, 1) = "expression" AndAlso KindText = "pointer-address-operand" Then
            ReturnCopyExpose Schema27Find("E", Schema27Value(RowIndex, 4)), Blocked(), OpaqueProcedures(), OriginHeads(), NextOrigins(), WorkLeft
        ElseIf Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(KindText, Len("declaration-type-group:")) = "declaration-type-group:" Then
            Dim As LongInt StatementRow = Schema27Find("ST", FblintTsvField(Schema27Value(RowIndex, 4), 0))
            Dim As LongInt EndRow = Schema27Find("K", "symbol", Schema27Value(RowIndex, 2), "declaration-type-end:" + Mid(KindText, Len("declaration-type-group:") + 1))
            If StatementRow = 0 OrElse EndRow = 0 Then FailureText = "return copy declaration group is incomplete": Exit Do
            DeclarationCounts(StatementRow) = CLng(Schema27Number(EndRow, 4))
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("N")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Schema27Number(RowIndex, 4) = 22 Then ' AST_NODECLASS_ARG.
            Dim As LongInt InputRow = Schema27Find("K", "node", Schema27Value(RowIndex, 1), "call-argument-expression")
            Dim As LongInt ParameterId = Schema27Number(RowIndex, 9)
            If InputRow > 0 AndAlso ParameterId > 0 AndAlso ParameterId <= UBound(ReferenceFormals) Then
                Dim As LongInt CalleeId = ContractSymbols(ParameterId).OwnerId
                ' Compiler-owned string/value helpers borrow storage only to
                ' implement this expression. They are not source escape sites.
                If CalleeId > 0 AndAlso CalleeId <= UBound(ContractSymbols) Then
                    If ContractSymbols(CalleeId).OriginText = "runtime" Then
                        RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
                    End If
                End If
                Dim As LongInt ParameterType = Schema27Number(Schema27Find("T", LTrim(Str(ParameterId))), 6)
                If ReferenceFormals(ParameterId) OrElse (ParameterType And 31) = 17 Then _
                    ReturnCopyExpose Schema27Find("E", Schema27Value(InputRow, 4)), Blocked(), OpaqueProcedures(), OriginHeads(), NextOrigins(), WorkLeft
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' Inline assembly and legacy nonlocal exits have no complete ordinary
    ' statement-flow contract. Their opaque procedure flag is semantic policy.
    RowIndex = Schema27First("BLK")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Schema27Value(RowIndex, 5) = "assembly" Then OpaqueProcedures(Schema27Number(RowIndex, 4)) = 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As String Keywords()
    If EmptyBodyKeywordNames(Keywords()) = 0 Then FailureText = "return copy keyword vocabulary is unavailable"
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Schema20Choice(EmptyBodyKeyword(RowIndex, Keywords()), "|ON|RESUME|GOSUB|") Then OpaqueProcedures(Schema27Number(RowIndex, 4)) = 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As LongInt Excluded = FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        ' Parent statements and lexical blocks own sibling order. Nested source
        ' declarations cannot turn a different execution domain into adjacency.
        Dim As LongInt SequenceRow = Schema27Find("ST", Schema27Value(RowIndex, 2))
        If SequenceRow = 0 Then SequenceRow = Schema27Find("BLK", Schema27Value(RowIndex, 3))
        Dim As LongInt PreviousStatement, AssignmentSlot
        If SequenceRow > 0 Then PreviousStatement = Previous(SequenceRow)
        If PreviousStatement > 0 Then AssignmentSlot = AssignmentSlots(PreviousStatement)
        With Results(RowIndex)
            If .PropertyRow > 0 AndAlso .StyleText = "return" AndAlso .ReferenceForm = "value" AndAlso AssignmentSlot > 0 AndAlso OpaqueProcedures(.ProcedureId) = 0 Then
                Dim As LongInt VariableId = ReturnCopyVariable(Schema27Find("E", LTrim(Str(.ExpressionId))), OriginHeads(), NextOrigins(), WorkLeft)
                If VariableId > 0 Then
                    Dim As String Payload = Schema27Value(Assignments(AssignmentSlot).PropertyRow, 4)
                    Dim As String KindText = FblintTsvField(Payload, 2)
                    With ContractSymbols(VariableId)
                        If .OwnerId = Results(RowIndex).ProcedureId AndAlso (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) <> 0 AndAlso _
                           (.Attributes And Excluded) = 0 AndAlso Blocked(VariableId) = 0 AndAlso ReturnCopyValueType(VariableId, FailureText) AndAlso _
                           Schema20Choice(KindText, "|copy|initializer|") AndAlso FblintTsvField(Payload, 4) = "builtin" AndAlso _
                           (KindText <> "initializer" OrElse DeclarationCounts(PreviousStatement) = 1) AndAlso _
                           ReturnCopyVariable(Assignments(AssignmentSlot).LeftRow, OriginHeads(), NextOrigins(), WorkLeft) = VariableId AndAlso _
                           AssignmentSequenceDomain(PreviousStatement) = AssignmentSequenceDomain(RowIndex) Then Pending(RowIndex) = CLng(AssignmentSlot)
                    End With
                End If
            End If
        End With
        If SequenceRow > 0 Then Previous(SequenceRow) = CLng(RowIndex)
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If WorkLeft < 0 Then FailureText = "return copy traversal budget exceeded"
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    Dim As FormalSpanFinding Sites()
    If Len(FailureText) = 0 Then ReDim Sites(0 To Schema27RowCount)
    For Slot As LongInt = 1 To Schema27RowCount
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "return copy publication budget exceeded"
        If Len(FailureText) Then Exit For
        If Pending(Slot) = 0 Then Continue For
        Dim As LongInt ExpressionRow = ExpressionProvenanceOriginal(Schema27Find("E", LTrim(Str(Results(Slot).ExpressionId))), OriginHeads(), NextOrigins(), WorkLeft)
        Dim As String IdentityText = Schema27Value(ExpressionRow, 1), Text
        Dim As LongInt LocationRow = Schema27Find("LOC", "expression", IdentityText, "range")
        Dim As LongInt ExpansionId = Schema27Number(Schema27Find("MR", "expression", IdentityText, "start"), 3)
        If ExpansionId > 0 Then
            Dim As String MacroName
            If DeniedApiMacroSite(ExpansionId, LocationRow, MacroName, WorkLeft, FailureText) = 0 Then Exit For
        End If
        If UnusedRoundingLocation(LocationRow, Sites(Slot), Text, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
    Next Slot
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String MessageText = "This local value is assigned immediately before its Return; consider returning the assigned expression directly while preserving the local's conversions and storage semantics."
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 1 To Schema27RowCount
        If Pending(Slot) = 0 Then Continue For
        With Sites(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, "FBL-RET-010", MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: return copy finding budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 1 To Schema27RowCount
        If Pending(Slot) = 0 Then Continue For
        With Sites(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, "FBL-RET-010", MessageText, "ret"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_return_copy_rules.bi
