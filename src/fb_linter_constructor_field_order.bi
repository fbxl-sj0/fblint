' Project: fb-linter constructor policy
' File: fb_linter_constructor_field_order.bi
' Purpose: Review independent constructor stores against native field order.
' Responsibilities: Exact receiver, declaration order, value inputs and source sites.
' This file intentionally does NOT parse constructors or automatically reorder stores.
#Ifndef FB_LINTER_CONSTRUCTOR_FIELD_ORDER_BI
#Define FB_LINTER_CONSTRUCTOR_FIELD_ORDER_BI

Const CONSTRUCTOR_ORDER_WORK_LIMIT As LongInt = 64000000
Const CONSTRUCTOR_ORDER_SCRATCH_LIMIT As LongInt = 128 * 1024 * 1024

' All scratch belongs to one synchronous root pass. Assignment forests and
' declaration order come from independent, counted compiler observations.
Private Function ConstructorOrderPayload(ByRef Store As AssignmentStorage, ByVal NodeId As LongInt, _
    Nodes() As Long, ByRef WorkLeft As LongInt) As String
    WorkLeft -= 1
    If WorkLeft < 0 OrElse NodeId < 1 OrElse NodeId > Store.NodeCount Then Return ""
    Dim As String Payload = Schema27Value(Nodes(Store.NodeBase + NodeId), 4)
    WorkLeft -= Len(Payload)
    Return Payload
End Function

Private Function ConstructorOrderScalar(ByVal TypeRow As LongInt) As Integer
    If TypeRow = 0 Then Return 0
    If Schema27Number(TypeRow, 6) > 0 Then Return -1
    Return Schema20Choice(Schema27Value(TypeRow, 4), _
        "|boolean|byte|ubyte|short|ushort|integer|uinteger|long|ulong|longint|ulongint|enum|single|double|")
End Function

Private Function ConstructorOrderConstant(ByRef Store As AssignmentStorage, ByVal NodeId As LongInt, _
    Nodes() As Long, ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As Integer
    If Depth > 64 Then WorkLeft = -1: Return 0
    Dim As String Payload = ConstructorOrderPayload(Store, NodeId, Nodes(), WorkLeft)
    If FblintTsvField(Payload, 15) <> "complete" Then Return 0
    Select Case ValLng(FblintTsvField(Payload, 0))
    Case 16
        Return Schema20Choice(FblintTsvField(Payload, 11), "|signed|unsigned|float|")
    Case 5
        Return ConstructorOrderConstant(Store, ValLng(FblintTsvField(Payload, 13)), Nodes(), WorkLeft, Depth + 1)
    End Select
    Return 0
End Function

Private Function ConstructorOrderReceiver(ByRef Store As AssignmentStorage, ByVal FieldId As LongInt, _
    ByVal ReceiverId As LongInt, Nodes() As Long, ByRef WorkLeft As LongInt) As Integer
    Dim As String Payload = ConstructorOrderPayload(Store, Store.LeftRoot, Nodes(), WorkLeft)
    Dim As LongInt NodeId = ValLng(FblintTsvField(Payload, 13))
    Payload = ConstructorOrderPayload(Store, NodeId, Nodes(), WorkLeft)
    If ValLng(FblintTsvField(Payload, 0)) <> 20 OrElse FblintTsvField(Payload, 15) <> "complete" OrElse _
       ValLng(FblintTsvField(Payload, 6)) <> 0 OrElse ValLng(FblintTsvField(Payload, 14)) <> 0 Then Return 0
    NodeId = ValLng(FblintTsvField(Payload, 13))
    Payload = ConstructorOrderPayload(Store, NodeId, Nodes(), WorkLeft)
    Dim As LongInt OffsetBytes = Schema27Number(Schema27Find("T", LTrim(Str(FieldId))), 14)
    If ValLng(FblintTsvField(Payload, 0)) = 3 Then
        If FblintTsvField(Payload, 4) <> "add" OrElse FblintTsvField(Payload, 15) <> "complete" Then Return 0
        Dim As LongInt LeftId = ValLng(FblintTsvField(Payload, 13))
        Dim As String OffsetValue = ConstructorOrderPayload(Store, ValLng(FblintTsvField(Payload, 14)), Nodes(), WorkLeft)
        Dim As LongInt AcceptedOffset
        If ValLng(FblintTsvField(OffsetValue, 0)) <> 16 OrElse _
           Schema20Choice(FblintTsvField(OffsetValue, 11), "|signed|unsigned|") = 0 OrElse _
           FblintParseSemanticInteger(FblintTsvField(OffsetValue, 12), AcceptedOffset) = 0 OrElse _
           AcceptedOffset <> OffsetBytes Then Return 0
        Payload = ConstructorOrderPayload(Store, LeftId, Nodes(), WorkLeft)
    ElseIf OffsetBytes <> 0 Then
        Return 0
    End If
    ' THIS is the compiler-owned body variable, not an identifier spelling.
    Return ValLng(FblintTsvField(Payload, 0)) = 17 AndAlso _
        EnumCanonicalSymbolId(ValLng(FblintTsvField(Payload, 3))) = ReceiverId AndAlso _
        ValLng(FblintTsvField(Payload, 6)) = 0 AndAlso ValLng(FblintTsvField(Payload, 13)) = 0 AndAlso _
        ValLng(FblintTsvField(Payload, 14)) = 0 AndAlso FblintTsvField(Payload, 15) = "complete"
End Function

Private Function ConstructorOrderField(ByRef Store As AssignmentStorage, ByVal ProcedureId As LongInt, _
    ByVal TypeId As LongInt, ByVal ReceiverId As LongInt, Nodes() As Long, ByVal Owners As Long Ptr, _
    ByRef WorkLeft As LongInt) As LongInt
    Dim As String Assignment = Schema27Value(Store.Input.PropertyRow, 4)
    If FblintTsvField(Assignment, 2) <> "copy" OrElse FblintTsvField(Assignment, 4) <> "builtin" Then Return 0
    Dim As String Payload = ConstructorOrderPayload(Store, Store.LeftRoot, Nodes(), WorkLeft)
    If ValLng(FblintTsvField(Payload, 0)) <> 19 OrElse FblintTsvField(Payload, 15) <> "complete" Then Return 0
    Dim As LongInt FieldId = EnumCanonicalSymbolId(ValLng(FblintTsvField(Payload, 3)))
    If FieldId < 1 OrElse FieldId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(FieldId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD OrElse .OwnerId <> TypeId OrElse _
           .HasFieldArrayRank = 0 OrElse .FieldArrayRank <> 0 OrElse .ArrayIsRuntime Then Return 0
    End With
    If Schema27Value(Schema27Find("K", "symbol", LTrim(Str(FieldId)), "bit-width"), 4) <> "0" Then Return 0
    Dim As LongInt FieldType = Schema27Find("NT", "symbol", LTrim(Str(FieldId)), "value")
    If ConstructorOrderScalar(FieldType) = 0 OrElse _
       ConstructorOrderReceiver(Store, FieldId, ReceiverId, Nodes(), WorkLeft) = 0 Then Return 0
    If ConstructorOrderConstant(Store, Store.RightRoot, Nodes(), WorkLeft) Then Return FieldId
    Payload = ConstructorOrderPayload(Store, Store.RightRoot, Nodes(), WorkLeft)
    If ValLng(FblintTsvField(Payload, 0)) <> 17 OrElse FblintTsvField(Payload, 15) <> "complete" OrElse _
       ValLng(FblintTsvField(Payload, 6)) <> 0 OrElse ValLng(FblintTsvField(Payload, 13)) <> 0 OrElse _
       ValLng(FblintTsvField(Payload, 14)) <> 0 Then Return 0
    Dim As LongInt VariableId = EnumCanonicalSymbolId(ValLng(FblintTsvField(Payload, 3)))
    If VariableId < 1 OrElse VariableId > UBound(ContractSymbols) OrElse Owners[VariableId] <> ProcedureId Then Return 0
    Dim As LongInt ValueType = Schema27Find("NT", "expression", Schema27Value(Store.Input.RightRow, 1), "value")
    If ValueType = 0 Then Return 0
    ' Equal native value types avoid moving narrowing, floating conversions or
    ' overloaded work. BYREF inputs can alias a field, so only BYVAL is indexed.
    For FieldIndex As Integer = 4 To 10
        If Schema27Value(FieldType, FieldIndex) <> Schema27Value(ValueType, FieldIndex) Then Return 0
    Next FieldIndex
    Return FieldId
End Function

Sub RunConstructorFieldOrderChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-CTOR-007"
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled(RuleId, "ctor") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: constructor field order requires complete compiler facts for " + RootPath: Exit Sub
    End If
    Dim As String Features(0 To 5) = {"aggregate-field-order", "source-assignment-inputs", "assignment-storage-trees", _
        "formal-passing-modes", "typed-source-expressions", "macro-reference-origins"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Slot As Integer = 0 To UBound(Features)
            If ExpressionReceiptCapability(ModuleOrdinal, Features(Slot)) = 0 Then
                RecordAnalysisFailure "fb-linter: constructor field order requires " + Features(Slot) + " for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    Dim As LongInt Bound = UBound(ContractSymbols)
    If Schema27RowCount * 4 + (Bound + 1) * (17 + SizeOf(FormalSpanFinding)) > CONSTRUCTOR_ORDER_SCRATCH_LIMIT Then
        RecordAnalysisFailure "fb-linter: constructor field order scratch limit exceeded for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = CONSTRUCTOR_ORDER_WORK_LIMIT
    Dim As String FailureText
    Dim As AssignmentStorage Stores()
    Dim As Long Nodes(), StoreForStatement(), FirstStatement(), Ordinals(), Owners(), Seen()
    Dim As UByte ValidTypes()
    Dim As LongInt StoreCount, NodeCount
    If IndexAssignmentStorage(Stores(), StoreCount, Nodes(), NodeCount) = 0 Then
        RecordAnalysisFailure "fb-linter: constructor field order assignment inputs are incomplete for " + RootPath: Exit Sub
    End If
    ReDim StoreForStatement(0 To Schema27RowCount), FirstStatement(0 To Bound)
    ReDim Ordinals(0 To Bound), Owners(0 To Bound), Seen(0 To Bound), ValidTypes(0 To Bound)
    For Slot As LongInt = 1 To StoreCount
        Dim As LongInt RowIndex = Stores(Slot).Input.StatementRow
        If StoreForStatement(RowIndex) Then StoreForStatement(RowIndex) = -1 Else StoreForStatement(RowIndex) = CLng(Slot)
    Next Slot
    For TypeId As LongInt = 1 To Bound
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        With ContractSymbols(TypeId)
            If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT OrElse .IsUnion OrElse .OriginText <> "source" OrElse _
               .HasDeclaredFieldCount = 0 OrElse .DeclaredFieldCount < 2 OrElse .ElementBytes < 1 Then Continue For
            If Schema27Value(Schema27Find("K", "symbol", LTrim(Str(TypeId)), "layout-finalized"), 4) <> "1" Then Continue For
            Dim As LongInt PreviousEnd
            ValidTypes(TypeId) = 1
            For Ordinal As LongInt = 1 To .DeclaredFieldCount
                WorkLeft -= 1: If WorkLeft < 0 Then Exit For
                Dim As LongInt FieldId = AggregateDeclaredFieldId(TypeId, Ordinal)
                If FieldId < 1 OrElse FieldId > Bound Then FailureText = "constructor field order declaration membership is incomplete": Exit For
                Dim As LongInt OffsetBytes = Schema27Number(Schema27Find("T", LTrim(Str(FieldId))), 14)
                Dim As LongInt LengthBytes = ContractSymbols(FieldId).ElementBytes
                If OffsetBytes < PreviousEnd OrElse LengthBytes < 1 OrElse LengthBytes > .ElementBytes OrElse _
                   OffsetBytes > .ElementBytes - LengthBytes Then ValidTypes(TypeId) = 0: Exit For
                PreviousEnd = OffsetBytes + LengthBytes
                Ordinals(FieldId) = CLng(Ordinal)
            Next Ordinal
        End With
    Next TypeId
    For ProcedureId As LongInt = 1 To Bound
        If ContractSymbols(ProcedureId).ProcedureKind <> "constructor" Then Continue For
        Dim As LongInt ParameterSlot = ContractSymbols(ProcedureId).FirstParameter, ParameterVisits
        Do While ParameterSlot > 0
            WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
            ParameterVisits += 1
            If ParameterSlot > ContractParameterCount OrElse ParameterVisits > ContractSymbols(ProcedureId).ExplicitCount Then _
                FailureText = "constructor field order formal chain is invalid": Exit Do
            With ContractParameters(ParameterSlot - 1)
                If .VariableId > 0 AndAlso .VariableId <= Bound AndAlso .ModeText = "byval" AndAlso .DescriptorRank = 0 Then
                    Owners(.VariableId) = CLng(ProcedureId)
                End If
                ParameterSlot = .NextParameter
            End With
        Loop
    Next ProcedureId
    Dim As LongInt RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As LongInt ProcedureId = Schema27Number(RowIndex, 4)
        If ProcedureId > 0 AndAlso ProcedureId <= Bound AndAlso FirstStatement(ProcedureId) = 0 Then FirstStatement(ProcedureId) = CLng(RowIndex)
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As FormalSpanFinding Pending()
    ReDim Pending(0 To Bound)
    Dim As LongInt PendingCount
    Dim As String Bytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If DeniedVerifySources(Bytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    For ProcedureId As LongInt = 1 To Bound
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        With ContractSymbols(ProcedureId)
            If .ProcedureKind <> "constructor" OrElse .OriginText <> "source" OrElse .BodyHasOpaqueCode Then Continue For
            Dim As LongInt TypeId = .OwnerId, ReceiverId = .ReceiverVariableId
            If TypeId < 1 OrElse TypeId > Bound OrElse ReceiverId < 1 OrElse ReceiverId > Bound OrElse ValidTypes(TypeId) = 0 Then Continue For
            RowIndex = FirstStatement(ProcedureId)
            Dim As String BlockText = Schema27Value(RowIndex, 3)
            Dim As LongInt PreviousOrdinal, Count, Candidate, Stamp = ProcedureId
            Dim As Integer Repeated
            Do While RowIndex > 0 AndAlso Schema27Number(RowIndex, 4) = ProcedureId AndAlso Schema27Value(RowIndex, 3) = BlockText
                WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
                If Schema27Value(Schema27Find("STE", Schema27Value(RowIndex, 1)), 3) <> "parsed" Then Exit Do
                Dim As LongInt StoreSlot = StoreForStatement(RowIndex)
                If StoreSlot < 1 Then Exit Do
                With Stores(StoreSlot)
                    If .MacroOriginRow > 0 Then Exit Do
                    Dim As LongInt FieldId = ConstructorOrderField(Stores(StoreSlot), ProcedureId, TypeId, ReceiverId, Nodes(), @Owners(0), WorkLeft)
                    If FieldId = 0 Then Exit Do
                    If Seen(FieldId) = Stamp Then Repeated = -1: Exit Do
                    Seen(FieldId) = CLng(Stamp)
                    Dim As LongInt Ordinal = Ordinals(FieldId)
                    If Ordinal < 1 Then FailureText = "constructor field order ordinal is missing": Exit Do
                    If Ordinal < PreviousOrdinal AndAlso Candidate = 0 Then Candidate = StoreSlot
                    PreviousOrdinal = Ordinal: Count += 1
                End With
                RowIndex = Schema27Rows(RowIndex).NextTag
            Loop
            If Candidate > 0 AndAlso Count >= 2 AndAlso Repeated = 0 Then
                Dim As String AnchorText
                If UnusedRoundingLocation(Stores(Candidate).LocationRow, Pending(PendingCount), AnchorText, _
                    Bytes(), Files(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
                PendingCount += 1
            End If
        End With
    Next ProcedureId
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "constructor field order work limit exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim As String MessageText = "Constructor field initialization order differs from the native declaration order; review this independent scalar group for consistency. Preserve evaluation and conversion effects. No automatic reorder."
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: constructor field order publication limit exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, MessageText, "ctor"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_constructor_field_order.bi
