' Project: fb-linter String readability checks
' File: fb_linter_string_self_update.bi
' Purpose: Review the built-in String assignment shape x = x + y.
' Responsibilities: Original assignment shapes, exact types and atomic findings.
' This file intentionally does NOT infer growth cost or rewrite evaluation order.
#Ifndef FB_LINTER_STRING_SELF_UPDATE_BI
#Define FB_LINTER_STRING_SELF_UPDATE_BI

' A Unicode source literal is wide. The parser then retains a built-in
' binary EX observation but replaces the binary AST with fb_WstrConcatAW.
' The original ARG receipts still identify both descriptor addresses. Keep
' that bridge separate from source-forest equality: a bare symbol comparison
' would confuse different fields, elements or receivers.
Private Function StringSelfUpdateAddressKey(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String, ByVal Depth As Integer = 0) As String
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return ""
    If NodeId = 0 Then Return "zero"
    If NodeId < 0 OrElse NodeId > UBound(ContractNodes) Then Return ""
    Dim As String Identity = LTrim(Str(NodeId)), KeyText, LeftKey, RightKey
    With ContractNodes(NodeId)
        Select Case .ClassId
        Case 3, 4, 5, 6, 9, 16, 17, 18, 19, 20, 22, 23
        Case Else: Return ""
        End Select
        If .ClassId <> 22 AndAlso Schema27Find("NT", "node", Identity, "value") = 0 Then
            FailureText = "String self-update native address type is unavailable": Return ""
        End If
        If .ClassId = 17 OrElse .ClassId = 18 OrElse .ClassId = 20 OrElse .ClassId = 23 Then
            If Schema27Find("K", "node", Identity, "byte-offset") = 0 Then
                FailureText = "String self-update native address offset is unavailable": Return ""
            End If
        End If
        LeftKey = StringSelfUpdateAddressKey(.LeftId, WorkLeft, FailureText, Depth + 1)
        RightKey = StringSelfUpdateAddressKey(.RightId, WorkLeft, FailureText, Depth + 1)
        If Len(LeftKey) = 0 OrElse Len(RightKey) = 0 Then Return ""
        ' Runtime descriptor ABI casts change pointer qualification, not the
        ' address. No integer or floating conversion receives this exemption.
        If .ClassId = 5 AndAlso .LeftId > 0 AndAlso (.DataTypeId And &H1E0) <> 0 AndAlso _
           (ContractNodes(.LeftId).DataTypeId And &H1E0) <> 0 Then Return LeftKey
        Dim As String SymbolKey = "zero"
        If .SymbolId Then
            If .SymbolId > UBound(ContractSymbols) OrElse ContractSymbols(.SymbolId).CanonicalId < 1 Then
                FailureText = "String self-update native address symbol is unavailable": Return ""
            End If
            If (ContractSymbols(.SymbolId).Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP) Then Return ""
            SymbolKey = LTrim(Str(ContractSymbols(.SymbolId).CanonicalId))
        End If
        KeyText = LTrim(Str(.ClassId)) + ":" + LTrim(Str(.DataTypeId)) + ":" + LTrim(Str(.SubTypeId)) + ":" + _
            SymbolKey + ":" + LTrim(Str(.ByteOffset))
        Select Case .ClassId
        Case 16
            If Len(.ConstantKey) = 0 Then Return ""
            KeyText += SelfAssignmentPart(.ConstantKey)
        Case 3, 4
            If .OperatorOptionsKnown = 0 Then FailureText = "String self-update native address operation is unavailable": Return ""
            KeyText += SelfAssignmentPart(.OperatorText) + ":" + LTrim(Str(.OperatorOptions))
        Case 5
            For Ordinal As Integer = 0 To 2
                Dim As String PropertyName = IIf(Ordinal = 0, "conversion", IIf(Ordinal = 1, "float-narrowing", "const-conversion"))
                Dim As LongInt PropertyRow = Schema27Find("K", "node", Identity, PropertyName)
                If PropertyRow = 0 Then FailureText = "String self-update native address conversion is unavailable": Return ""
                KeyText += ":" + Schema27Value(PropertyRow, 4)
            Next Ordinal
        Case 18
            Dim As LongInt ScaleRow = Schema27Find("K", "node", Identity, "index-scale")
            If ScaleRow = 0 Then FailureText = "String self-update native address scale is unavailable": Return ""
            KeyText += ":" + Schema27Value(ScaleRow, 4)
        Case 9
            Dim As LongInt CopybackRow = Schema27Find("K", "node", Identity, "copyback-count")
            If Len(.CallKind) = 0 OrElse CopybackRow = 0 Then
                FailureText = "String self-update selected call shape is unavailable": Return ""
            End If
            KeyText += SelfAssignmentPart(.CallKind) + ":" + LTrim(Str(.StaticTargetId)) + ":" + Schema27Value(CopybackRow, 4)
        Case 22
            Dim As LongInt DefaultRow = Schema27Find("K", "node", Identity, "default-argument")
            If Len(.ArgumentMode) = 0 OrElse DefaultRow = 0 Then
                FailureText = "String self-update selected argument shape is unavailable": Return ""
            End If
            KeyText += SelfAssignmentPart(.ArgumentMode) + ":" + Schema27Value(DefaultRow, 4)
        End Select
    End With
    KeyText += SelfAssignmentPart(LeftKey) + SelfAssignmentPart(RightKey)
    WorkLeft -= Len(KeyText)
    If Len(KeyText) > POINTER_GUARD_KEY_LIMIT Then WorkLeft = -1: Return ""
    Return KeyText
End Function

Private Function StringSelfUpdateArgumentIndex(Heads() As Long, Links() As Long, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim Heads(0 To Schema27RowCount), Links(0 To UBound(ContractNodes))
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "call-argument-expression" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            Dim As SemanticExpressionFact Fact
            If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse ContractNodes(NodeId).ClassId <> 22 OrElse _
               SemanticCallArgumentInput(NodeId, Fact) = 0 Then
                FailureText = "String self-update original argument bridge is incomplete": Return 0
            End If
            Links(NodeId) = Heads(Fact.RowIndex): Heads(Fact.RowIndex) = CLng(NodeId)
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Private Function StringSelfUpdateRuntimeAddress(ByVal ExpressionRow As LongInt, ByRef AliasText As String, ByVal Ordinal As Integer, _
    Heads() As Long, Links() As Long, ByRef WorkLeft As LongInt, ByRef FailureText As String) As String
    Dim As LongInt ArgumentId = Heads(ExpressionRow)
    Dim As String Result
    Dim As Integer FoundArgument
    Do While ArgumentId > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return ""
        Dim As LongInt CallId = ContractNodes(ArgumentId).ParentId
        Dim As Integer Depth
        Do While CallId > 0 AndAlso ContractNodes(CallId).ClassId = 22
            WorkLeft -= 1: Depth += 1
            If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return ""
            CallId = ContractNodes(CallId).ParentId
        Loop
        If CallId > 0 AndAlso ContractNodes(CallId).ClassId = 9 AndAlso ContractNodes(CallId).CallKind = "runtime" Then
            Dim As LongInt ProcedureId = ContractNodes(CallId).SymbolId
            If ProcedureId > 0 AndAlso ContractSymbols(ProcedureId).OriginText = "runtime" AndAlso _
               ContractSymbols(ProcedureId).AliasText = AliasText AndAlso _
               MemorySizeArgument(CallId, Ordinal, WorkLeft) = ContractNodes(ArgumentId).LeftId Then
                Dim As String CurrentKey = StringSelfUpdateAddressKey(ContractNodes(ArgumentId).LeftId, WorkLeft, FailureText)
                If FoundArgument AndAlso Result <> CurrentKey Then
                    FailureText = "String self-update original address observations disagree": Return ""
                End If
                FoundArgument = -1: Result = CurrentKey
            End If
        End If
        ArgumentId = Links(ArgumentId)
    Loop
    If FoundArgument = 0 Then FailureText = "String self-update original descriptor address is unavailable"
    Return Result
End Function

' This independent readability policy is deliberately explicit-only. STR-008
' owns repeated allocation advice inside loops, including native append calls.
' This pass instead uses the original assignment forest, before the compiler
' can turn concatenation into a runtime append. It must not warn about +=.
Sub RunStringSelfUpdateChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled("FBL-STR-028", "string") = 0 Then Exit Sub
    Dim As String FailureText
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        FailureText = "String self-update checks require a complete current compiler model"
    Else
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "assignment-storage-trees"), 3) <> "available" Then
                FailureText = "String self-update storage observations are unavailable": Exit For
            End If
        Next ModuleOrdinal
    End If
    If Len(FailureText) Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As AssignmentStorage Stores()
    Dim As Long Nodes()
    Dim As LongInt StoreCount, NodeCount, WorkLeft = FormalSpanWorkBudget()
    If IndexAssignmentStorage(Stores(), StoreCount, Nodes(), NodeCount) = 0 Then
        RecordAnalysisFailure "fb-linter: String self-update storage coverage is incomplete for " + RootPath: Exit Sub
    End If
    Dim As FormalSpanFinding Pending()
    ReDim Pending(0 To 31)
    Dim As LongInt PendingCount
    Dim As Long ArgumentHeads(), ArgumentLinks()
    Dim As Integer ArgumentsReady
    For Slot As LongInt = 1 To StoreCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        With Stores(Slot)
            Dim As String Assignment = Schema27Value(.Input.PropertyRow, 4)
            If (FblintTsvField(Assignment, 2) <> "copy" AndAlso FblintTsvField(Assignment, 2) <> "let") OrElse _
               FblintTsvField(Assignment, 4) <> "builtin" Then Continue For
            Dim As String Destination = Schema27Value(Nodes(.NodeBase + .LeftRoot), 4)
            Dim As String Value = Schema27Value(Nodes(.NodeBase + .RightRoot), 4)
            WorkLeft -= Len(Destination) + Len(Value): If WorkLeft < 0 Then Exit For
            ' Dynamic String is a descriptor, not fixed, zero-terminated or
            ' wide storage. A UDT conversion/LET is not a built-in self-append.
            If (ValLng(FblintTsvField(Destination, 1)) And &H1FFll) <> 17 OrElse _
               FblintTsvField(Destination, 2) <> "0" Then Continue For
            Dim As SemanticExpressionFact ValueFact, OriginalValue
            Dim As SemanticExpressionOperation Operation
            If SemanticExpressionRead(Schema27Number(.Input.RightRow, 1), ValueFact) = 0 OrElse _
               SemanticExpressionUngroup(ValueFact, OriginalValue, WorkLeft) = 0 Then
                FailureText = "String self-update original value is unavailable": Exit For
            End If
            If SemanticExpressionGetOperation(OriginalValue, Operation) = 0 Then Continue For
            If Operation.Family <> "binary" OrElse (Operation.OperatorText <> "add" AndAlso _
               Operation.OperatorText <> "concatenate") OrElse Schema27Value(OriginalValue.RowIndex, 11) <> "builtin" Then Continue For
            Dim As String Keys()
            ' These shared keys preserve canonical symbols, field receivers,
            ' offsets, index expressions and target-selected types. Opaque
            ' calls, overloaded lvalues and compiler temporaries get no key.
            ' Only the immediate left operand matches the upstream shape;
            ' x = (x + a) + b is not flattened into a different expression.
            If SelfAssignmentKeys(Stores(Slot), Nodes(), Keys(), WorkLeft, FailureText) = 0 Then Exit For
            If FblintTsvField(Value, 0) = "3" AndAlso (ValLng(FblintTsvField(Value, 1)) And &H1FFll) = 17 AndAlso _
               FblintTsvField(Value, 2) = "0" AndAlso FblintTsvField(Value, 15) = "complete" AndAlso Len(Keys(.LeftRoot)) > 0 Then
                Dim As LongInt FirstOperand = ValLng(FblintTsvField(Value, 13))
                If Keys(.LeftRoot) <> Keys(FirstOperand) Then Continue For
            ElseIf (OriginalValue.Primitive = "string" OrElse OriginalValue.Primitive = "wstring") AndAlso _
                   Operation.OriginalLeft.Primitive = "string" AndAlso Operation.OriginalLeft.PointerDepth = 0 Then
                If ArgumentsReady = 0 Then
                    If StringSelfUpdateArgumentIndex(ArgumentHeads(), ArgumentLinks(), WorkLeft, FailureText) = 0 Then Exit For
                    ArgumentsReady = -1
                End If
                Dim As String DestinationAlias = "fb_WstrAssignToA", ReadAlias = "fb_WstrConcatAW"
                Dim As Integer ReadOrdinal
                If OriginalValue.Primitive = "string" Then
                    DestinationAlias = "fb_StrAssign": ReadAlias = "fb_StrConcat": ReadOrdinal = 1
                End If
                ' Like the upstream structural comparison, this can recognize
                ' two written calls with the same selected target and arguments.
                ' It does not promise equal results or permit removing either
                ' evaluation. The diagnostic explicitly requires effect review.
                Dim As String DestinationKey = StringSelfUpdateRuntimeAddress(.Input.LeftRow, DestinationAlias, 0, _
                    ArgumentHeads(), ArgumentLinks(), WorkLeft, FailureText)
                If Len(FailureText) Then Exit For
                Dim As String ReadKey = StringSelfUpdateRuntimeAddress(Operation.OriginalLeft.RowIndex, ReadAlias, ReadOrdinal, _
                    ArgumentHeads(), ArgumentLinks(), WorkLeft, FailureText)
                If Len(FailureText) Then Exit For
                If Len(DestinationKey) = 0 OrElse DestinationKey <> ReadKey Then Continue For
            Else
                Continue For
            End If
            Dim As FormalSpanFinding Site
            If SelfAssignmentSite(Stores(Slot), Site, WorkLeft, FailureText) = 0 Then Exit For
            WorkLeft -= Len(Site.Path) + SizeOf(FormalSpanFinding): If WorkLeft < 0 Then Exit For
            If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
            Pending(PendingCount) = Site: PendingCount += 1
        End With
    Next Slot
    If WorkLeft < 0 Then FailureText = "String self-update traversal work budget exceeded"
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), FileRow = Schema27First("FILE"), ByteCount
    Dim As Integer FileCount
    Do While FileRow > 0 AndAlso Len(FailureText) = 0 AndAlso PendingCount > 0
        If VerifyFormalSpanFile(FileRow, VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then Exit Do
        FileRow = Schema27Rows(FileRow).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String RuleId = "FBL-STR-028"
    Dim As String MessageText = "This built-in String assignment has the form x = x + y. Consider an explicit append form for readability after checking operand effects; no automatic rewrite."
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: String self-update publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, MessageText, "string", SEVERITY_INFO
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_string_self_update.bi
