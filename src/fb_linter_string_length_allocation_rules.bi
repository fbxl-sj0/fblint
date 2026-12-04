' Project: fb-linter
' File: fb_linter_string_length_allocation_rules.bi
' Purpose: Review allocations sized from lengths of advanced character pointers.
' Responsibilities: Selected length APIs, original grouping and size contribution.
' This file intentionally does NOT identify APIs or pointer types from spelling.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_STRING_LENGTH_ALLOCATION_RULES_BI
#Define FB_LINTER_STRING_LENGTH_ALLOCATION_RULES_BI

' -------------------------------------------------------------------------
' Selected length contracts and original pointer inputs
' -------------------------------------------------------------------------

Private Function StringLengthAllocationApi(ByVal CallId As LongInt) As Integer
    If CallId < 1 OrElse CallId > UBound(ContractNodes) Then Return 0
    With ContractNodes(CallId)
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL OrElse .SymbolId < 1 Then Return 0
        Dim As LongInt ProcedureId = .SymbolId
        If ProcedureId > UBound(ContractSymbols) Then Return 0
        With ContractSymbols(ProcedureId)
            If ContractNodes(CallId).CallKind = "runtime" AndAlso .OriginText = "runtime" Then
                Select Case .AliasText
                Case "fb_StrLen", "fb_WstrLen": Return 1
                End Select
                Return 0
            End If
            If ContractNodes(CallId).CallKind <> "direct" OrElse .CallingConvention <> "cdecl" OrElse _
               .BodyStartLine > 0 OrElse .ReturnByRef OrElse (.DataTypeId And &H1FF) <> 9 Then Return 0
            Dim As LongInt CharacterType
            Select Case .AliasText
            Case "strlen": CharacterType = &H24
            Case "wcslen": CharacterType = &H27
            Case Else: Return 0
            End Select
            If Schema27Number(Schema27Find("F", LTrim(Str(ProcedureId))), 4) <> 1 Then Return 0
            Dim As LongInt ParameterIndex = ContractParameterAt(ProcedureId, 0)
            If ParameterIndex < 0 Then Return 0
            With ContractParameters(ParameterIndex)
                If .ModeText <> "byval" OrElse .SymbolId < 1 Then Return 0
                If (ContractSymbols(.SymbolId).DataTypeId And &H1FF) = CharacterType Then Return 1
            End With
        End With
    End With
    Return 0
End Function

Private Function StringLengthAllocationAdvanced(ByVal InputRow As LongInt, OriginHeads() As LongInt, _
    NextOrigins() As LongInt, ByRef WorkLeft As LongInt) As Integer
    InputRow = ExpressionParsedResult(InputRow, OriginHeads(), NextOrigins(), WorkLeft)
    If InputRow = 0 Then Return 0
    Dim As String IdentityText = Schema27Value(InputRow, 1)
    ' LEN of a dereferenced character buffer reads its contents. LEN of the
    ' pointer value itself is a storage-size query and supplies no such proof.
    Dim As LongInt DereferenceRow = Schema27Find("K", "expression", IdentityText, "pointer-dereference-operand")
    If DereferenceRow > 0 Then
        InputRow = ExpressionParsedResult(Schema27Find("E", Schema27Value(DereferenceRow, 4)), _
            OriginHeads(), NextOrigins(), WorkLeft)
        IdentityText = Schema27Value(InputRow, 1)
    End If
    Dim As LongInt OperandRow = Schema27Find("EX", IdentityText)
    ' The established opt-in policy treats explicit grouping of the whole
    ' pointer advance as an intent boundary. EX preserves that grammar fact.
    If Schema27Value(OperandRow, 2) <> "binary" OrElse Schema27Value(OperandRow, 3) <> "add" OrElse _
       Schema27Value(InputRow, 11) = "overloaded" Then Return 0
    Dim As LongInt LeftRow = Schema27Find("E", Schema27Value(OperandRow, 4))
    Dim As LongInt RightRow = Schema27Find("E", Schema27Value(OperandRow, 5))
    Dim As LongInt PointerRow, CountRow
    If (Schema27Number(LeftRow, 12) And &H1E0) <> 0 Then
        PointerRow = LeftRow: CountRow = RightRow
    ElseIf (Schema27Number(RightRow, 12) And &H1E0) <> 0 Then
        PointerRow = RightRow: CountRow = LeftRow
    End If
    Select Case Schema27Number(PointerRow, 12) And &H1FF
    Case &H24, &H27 ' Exactly one level of ZString or WString pointer.
        Return ForSemanticOne(CountRow)
    End Select
    Return 0
End Function

' -------------------------------------------------------------------------
' Bounded allocation-size contribution
' -------------------------------------------------------------------------

Private Function StringLengthAllocationSize(ByVal NodeId As LongInt, OriginHeads() As LongInt, _
    NextOrigins() As LongInt, ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        Select Case .ClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_CONV
            Return StringLengthAllocationSize(.LeftId, OriginHeads(), NextOrigins(), WorkLeft, Depth + 1)
        Case FBLINT_SEMANTIC_NODE_CLASS_CALL
            If StringLengthAllocationApi(NodeId) Then _
                Return StringLengthAllocationAdvanced(MemorySemanticArgumentExpression(NodeId, 0, WorkLeft), _
                    OriginHeads(), NextOrigins(), WorkLeft)
        Case FBLINT_SEMANTIC_NODE_CLASS_BOP
            ' FBC preserves the length call's effects when reducing x * 0 to
            ' integer x AND 0. Both selected operations erase its size value.
            If .OperatorText = "multiply" OrElse .OperatorText = "and" Then
                Dim As ULongInt Magnitude
                Dim As Integer NegativeValue
                If MemorySizeInteger(MemorySemanticUnwrap(.LeftId, WorkLeft), Magnitude, NegativeValue) AndAlso Magnitude = 0 Then Return 0
                If MemorySizeInteger(MemorySemanticUnwrap(.RightId, WorkLeft), Magnitude, NegativeValue) AndAlso Magnitude = 0 Then Return 0
            End If
            If StringLengthAllocationSize(.LeftId, OriginHeads(), NextOrigins(), WorkLeft, Depth + 1) Then Return -1
            Return StringLengthAllocationSize(.RightId, OriginHeads(), NextOrigins(), WorkLeft, Depth + 1)
        End Select
    End With
    Return 0
End Function

Sub RunStringLengthAllocationChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled("FBL-STR-014", "str") = 0 OrElse Schema27CurrentProducerAvailable() = 0 OrElse _
       ContractFactsComplete = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "selected-call-argument-inputs"), 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: original string length arguments are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = MEMORY_SEMANTIC_WORK_LIMIT
    Dim As LongInt MaxExpressionId, OriginHeads(), NextOrigins()
    Dim As UByte Unevaluated(), Pending()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    Erase Unevaluated
    ReDim Pending(0 To UBound(ContractNodes))
    For CallId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        Dim As Integer IsReallocation = MemorySizeReallocation(CallId)
        If MemorySemanticCall(CallId) <> 1 AndAlso IsReallocation = 0 Then Continue For
        Dim As LongInt PhaseRow = MemorySemanticPhase(CallId)
        If PhaseRow = 0 OrElse Schema27Number(PhaseRow, 4) <> 1 Then Continue For
        Dim As LongInt FirstOrdinal = IIf(IsReallocation, 1, 0), LastOrdinal = FirstOrdinal
        If ContractSymbols(ContractNodes(CallId).SymbolId).NameText = "CALLOCATE" Then LastOrdinal = 1
        For Ordinal As LongInt = FirstOrdinal To LastOrdinal
            If StringLengthAllocationSize(MemorySizeArgument(CallId, Ordinal, WorkLeft), _
                OriginHeads(), NextOrigins(), WorkLeft) Then Pending(CallId) = 1
        Next Ordinal
    Next CallId
    If WorkLeft < 0 Then
        RecordAnalysisFailure "fb-linter: string length allocation traversal budget exhausted for " + RootPath
        Exit Sub
    End If
    For CallId As LongInt = 1 To UBound(Pending)
        If Pending(CallId) Then MemorySemanticReport RootPath, CallId, "FBL-STR-014", _
            "allocation size uses a selected character-buffer length after advancing its pointer by one character; verify the intended starting address and capacity.", "str"
    Next CallId
End Sub

#EndIf
' end of fb_linter_string_length_allocation_rules.bi
