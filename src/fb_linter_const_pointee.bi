' Project: fb-linter pointer parameter constness
' File: fb_linter_const_pointee.bi
' Purpose: Review primitive pointer parameters whose data can be read-only.
' Responsibilities: Original writes/escapes, formal identities and overloads.
' This file intentionally does NOT rewrite signatures or infer callee purity.
#Ifndef FB_LINTER_CONST_POINTEE_BI
#Define FB_LINTER_CONST_POINTEE_BI

Const CONST_POINTEE_WORK_LIMIT As LongInt = 64000000
Const CONST_POINTEE_SITE_LIMIT As LongInt = 100000
' AST_NODECLASS_ARG from the compiler's ast.bi; the common reader has no alias.
Const CONST_POINTEE_ARGUMENT_NODE As LongInt = 22
' FBC qualifier bits follow the base type and pointer-depth fields. Bit9 is
' the pointer value's Const; bit10 protects its immediate pointee instead.
Const CONST_POINTEE_VALUE_CONST As LongInt = &H200
Const CONST_POINTEE_DATA_CONST As LongInt = &H400

Type ConstPointeeFinding
    Site As FormalSpanFinding
    MessageText As String
End Type

Private Function ConstPointeeData(ByVal Dtype As LongInt) As Integer
    Return (Dtype And &H1E0) = &H20 AndAlso (Dtype And CONST_POINTEE_DATA_CONST) <> 0
End Function

Private Function ConstPointeeOriginal(ByVal ExpressionRow As LongInt, OriginHeads() As LongInt, _
    NextOrigins() As LongInt, ByRef WorkLeft As LongInt) As LongInt
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1: If WorkLeft < 0 OrElse ExpressionRow = 0 Then Return 0
        Dim As String IdentityText = Schema27Value(ExpressionRow, 1)
        If Schema27Find("EX", IdentityText) OrElse _
           Schema27Find("K", "expression", IdentityText, "bound-value-symbol") OrElse _
           Schema27Find("K", "expression", IdentityText, "pointer-dereference-operand") OrElse _
           Schema27Find("K", "expression", IdentityText, "pointer-index-operand") OrElse _
           Schema27Find("K", "expression", IdentityText, "pointer-address-operand") OrElse _
           Schema27Find("K", "expression", IdentityText, "original-iif-inputs") Then Return ExpressionRow
        Dim As LongInt Identity = Schema27Number(ExpressionRow, 1), PreviousId, OriginRow
        If Identity < 1 OrElse Identity > UBound(OriginHeads) Then Return 0
        OriginRow = OriginHeads(Identity)
        Do While OriginRow > 0
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            If Schema27Number(OriginRow, 4) > PreviousId Then PreviousId = Schema27Number(OriginRow, 4)
            OriginRow = NextOrigins(OriginRow)
        Loop
        If PreviousId = 0 Then Return ExpressionRow
        ExpressionRow = Schema27Find("E", LTrim(Str(PreviousId)))
    Next Depth
    WorkLeft = -1: Return 0
End Function

' -------------------------------------------------------------------------
' Original source expressions distinguish data values from escaping addresses
' -------------------------------------------------------------------------

' BlockData means the expression is being exposed as a mutable address.
' A dereference used as a scalar value is harmless; the same dereference on
' an assignment destination or non-Const ByRef actual requires mutable data.
' Address-of is checked as an exposure too, including cancellation through
' @*p, which must not hide a mutable pointer passed to another interface.
Private Sub ConstPointeeMark(ByVal ExpressionRow As LongInt, ByVal BlockData As Integer, _
    Variables() As Long, Blocked() As UByte, OriginHeads() As LongInt, NextOrigins() As LongInt, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0, ByVal AddressExposure As Integer = 0)
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Exit Sub
    ExpressionRow = ConstPointeeOriginal(ExpressionRow, OriginHeads(), NextOrigins(), WorkLeft)
    If ExpressionRow = 0 Then Exit Sub
    Dim As String IdentityText = Schema27Value(ExpressionRow, 1)
    Dim As LongInt OperationRow = Schema27Find("EX", IdentityText), InputRow
    Dim As LongInt SymbolId = Schema27Number(Schema27Find("K", "expression", IdentityText, "bound-value-symbol"), 4)
    If Schema27Number(ExpressionRow, 8) = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
        Dim As LongInt NativeSymbol = EnumCanonicalSymbolId(Schema27Number(ExpressionRow, 13))
        If NativeSymbol > 0 AndAlso Variables(NativeSymbol) > 0 AndAlso SymbolId > 0 AndAlso _
           EnumCanonicalSymbolId(SymbolId) <> NativeSymbol Then WorkLeft = -1: Exit Sub
    End If
    If SymbolId = 0 AndAlso Schema27Number(ExpressionRow, 8) = FBLINT_SEMANTIC_NODE_CLASS_VAR Then SymbolId = Schema27Number(ExpressionRow, 13)
    If SymbolId > 0 AndAlso SymbolId <= UBound(Variables) Then
        SymbolId = EnumCanonicalSymbolId(SymbolId)
        If SymbolId > 0 AndAlso Variables(SymbolId) > 0 Then
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "expression", IdentityText), 3))
            If StatementRow = 0 OrElse EnumCanonicalSymbolId(Schema27Number(StatementRow, 4)) <> _
               EnumCanonicalSymbolId(ContractSymbols(SymbolId).OwnerId) Then WorkLeft = -1: Exit Sub
        End If
        If SymbolId > 0 AndAlso Variables(SymbolId) > 0 AndAlso (BlockData OrElse AddressExposure) Then _
            Blocked(Variables(SymbolId)) = 1
        Exit Sub
    End If
    InputRow = Schema27Find("K", "expression", IdentityText, "pointer-address-operand")
    If InputRow Then
        ConstPointeeMark Schema27Find("E", Schema27Value(InputRow, 4)), BlockData, Variables(), Blocked(), _
            OriginHeads(), NextOrigins(), WorkLeft, Depth + 1, -1
        Exit Sub
    End If
    InputRow = Schema27Find("K", "expression", IdentityText, "pointer-dereference-operand")
    If InputRow Then
        If BlockData = 0 OrElse AddressExposure Then ConstPointeeMark Schema27Find("E", Schema27Value(InputRow, 4)), -1, _
            Variables(), Blocked(), OriginHeads(), NextOrigins(), WorkLeft, Depth + 1, AddressExposure
        Exit Sub
    End If
    InputRow = Schema27Find("K", "expression", IdentityText, "pointer-index-operand")
    If InputRow Then
        ConstPointeeMark Schema27Find("E", Schema27Value(InputRow, 4)), -1, Variables(), Blocked(), _
            OriginHeads(), NextOrigins(), WorkLeft, Depth + 1, AddressExposure
        Exit Sub
    End If
    InputRow = Schema27Find("K", "expression", IdentityText, "original-iif-inputs")
    If InputRow Then
        Dim As String Payload = Schema27Value(InputRow, 4)
        For Arm As Integer = 1 To 2
            ConstPointeeMark Schema27Find("E", FblintTsvField(Payload, Arm)), BlockData, Variables(), Blocked(), _
                OriginHeads(), NextOrigins(), WorkLeft, Depth + 1, AddressExposure
        Next Arm
        Exit Sub
    End If
    If OperationRow Then
        Dim As String FamilyText = Schema27Value(OperationRow, 2), OperatorText = Schema27Value(OperationRow, 3)
        If FamilyText = "group" OrElse FamilyText = "cast" OrElse FamilyText = "unary" OrElse _
           (FamilyText = "binary" AndAlso Schema20Choice(OperatorText, "|add|subtract|")) Then
            ConstPointeeMark Schema27Find("E", Schema27Value(OperationRow, 4)), BlockData, Variables(), Blocked(), _
                OriginHeads(), NextOrigins(), WorkLeft, Depth + 1, AddressExposure
            ConstPointeeMark Schema27Find("E", Schema27Value(OperationRow, 5)), BlockData, Variables(), Blocked(), _
                OriginHeads(), NextOrigins(), WorkLeft, Depth + 1, AddressExposure
        End If
    End If
End Sub

' Generated runtime arguments can lack source expressions. Their immutable
' native input tree still distinguishes a scalar read from a raw address.
Private Sub ConstPointeeNative(ByVal NodeId As LongInt, ByVal BlockData As Integer, Variables() As Long, _
    Blocked() As UByte, ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0)
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Exit Sub
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Exit Sub
    With ContractNodes(NodeId)
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR AndAlso .SymbolId > 0 AndAlso .SymbolId <= UBound(Variables) Then
            Dim As LongInt SymbolId = EnumCanonicalSymbolId(.SymbolId)
            If SymbolId > 0 AndAlso Variables(SymbolId) > 0 AndAlso BlockData Then Blocked(Variables(SymbolId)) = 1
            Exit Sub
        End If
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_DEREF Then
            If BlockData = 0 Then ConstPointeeNative .LeftId, -1, Variables(), Blocked(), WorkLeft, Depth + 1
            Exit Sub
        End If
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then
            ' Exposing a slot or the address of its data must retain both
            ' levels, even when a later optimizer cancels ADDROF/DEREF.
            Dim As LongInt ChildId = .LeftId
            If ChildId > 0 AndAlso ContractNodes(ChildId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_DEREF Then ChildId = ContractNodes(ChildId).LeftId
            ConstPointeeNative ChildId, -1, Variables(), Blocked(), WorkLeft, Depth + 1
            Exit Sub
        End If
        ConstPointeeNative .LeftId, BlockData, Variables(), Blocked(), WorkLeft, Depth + 1
        ConstPointeeNative .RightId, BlockData, Variables(), Blocked(), WorkLeft, Depth + 1
    End With
End Sub

' -------------------------------------------------------------------------
' The native namespace and accepted signatures establish overload conflicts
' -------------------------------------------------------------------------

Private Function ConstPointeeConflict(ByVal ProcedureId As LongInt, ByVal ParameterId As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    If (ContractSymbols(ProcedureId).ProcedureAttributes And FBLINT_SEMANTIC_PROC_ATTRIB_OVERLOADED) = 0 Then Return 0
    For OtherId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1: If WorkLeft < 0 Then Return -1
        With ContractSymbols(OtherId)
            If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse OtherId = ProcedureId OrElse _
               EnumCanonicalSymbolId(OtherId) = EnumCanonicalSymbolId(ProcedureId) OrElse _
               EnumCanonicalSymbolId(.OwnerId) <> EnumCanonicalSymbolId(ContractSymbols(ProcedureId).OwnerId) OrElse _
               UCase(.NameText) <> UCase(ContractSymbols(ProcedureId).NameText) OrElse _
               .ProcedureKind <> ContractSymbols(ProcedureId).ProcedureKind OrElse _
               .OperatorText <> ContractSymbols(ProcedureId).OperatorText OrElse _
               .CallingConvention <> ContractSymbols(ProcedureId).CallingConvention OrElse _
               .ExplicitCount <> ContractSymbols(ProcedureId).ExplicitCount Then Continue For
        End With
        Dim As LongInt LeftSlot = ContractSymbols(ProcedureId).FirstParameter, RightSlot = ContractSymbols(OtherId).FirstParameter
        Dim As Integer SameSignature = -1
        Do While LeftSlot > 0 AndAlso RightSlot > 0
            WorkLeft -= 1: If WorkLeft < 0 Then Return -1
            Dim As LongInt LeftId = ContractParameters(LeftSlot - 1).SymbolId, RightId = ContractParameters(RightSlot - 1).SymbolId
            Dim As LongInt LeftType = ContractSymbols(LeftId).DataTypeId, RightType = ContractSymbols(RightId).DataTypeId
            If LeftId = ParameterId Then LeftType Or= CONST_POINTEE_DATA_CONST
            If ContractParameters(LeftSlot - 1).ModeText = "byval" Then LeftType And= Not CONST_POINTEE_VALUE_CONST
            If ContractParameters(RightSlot - 1).ModeText = "byval" Then RightType And= Not CONST_POINTEE_VALUE_CONST
            If LeftType <> RightType OrElse _
               EnumCanonicalSymbolId(ContractSymbols(LeftId).SubTypeId) <> EnumCanonicalSymbolId(ContractSymbols(RightId).SubTypeId) OrElse _
               ContractParameters(LeftSlot - 1).ModeText <> ContractParameters(RightSlot - 1).ModeText OrElse _
               ContractParameters(LeftSlot - 1).DescriptorRank <> ContractParameters(RightSlot - 1).DescriptorRank Then
                SameSignature = 0: Exit Do
            End If
            LeftSlot = ContractParameters(LeftSlot - 1).NextParameter
            RightSlot = ContractParameters(RightSlot - 1).NextParameter
        Loop
        If SameSignature AndAlso LeftSlot = 0 AndAlso RightSlot = 0 Then Return -1
    Next OtherId
    Return 0
End Function

Sub RunConstPointeeChecks(ByRef RootPath As String)
    Const RuleId As String = "FBL-API-033"
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled(RuleId, "api") = 0 OrElse _
       Schema27CurrentProducerAvailable() = 0 Then Exit Sub
    Dim As String Capabilities(0 To 13) = {"lowered-ast", "parsed-expression-origins", "bound-expression-symbols", _
        "source-assignment-inputs", "function-result-inputs", "selected-call-argument-inputs", "parsed-pointer-dereferences", "parsed-pointer-indexes", _
        "parsed-pointer-addresses", "original-iif-inputs", "macro-reference-origins", _
        "pointer-access-origins", "parsed-expression-input-coverage", "parsed-iif-input-counts"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Slot As Integer = 0 To UBound(Capabilities)
            If ExpressionReceiptCapability(ModuleOrdinal, Capabilities(Slot)) = 0 Then
                RecordAnalysisFailure "fb-linter: complete pointer-parameter const inputs are unavailable for " + RootPath: Exit Sub
            End If
        Next Slot
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = CONST_POINTEE_WORK_LIMIT, MaxExpressionId
    Dim As LongInt OriginHeads(), NextOrigins()
    Dim As UByte Unevaluated()
    ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    Dim As ParameterApiIndex Context
    Dim As String FailureText
    If IndexParameterApis(Context, 0, WorkLeft, FailureText, -1) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As Long Variables()
    Dim As UByte Blocked(), Referenced()
    ReDim Variables(0 To UBound(ContractSymbols)): ReDim Blocked(0 To UBound(ContractSymbols)): ReDim Referenced(0 To UBound(ContractSymbols))
    For ParameterId As LongInt = 1 To UBound(Context.Slots)
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        Dim As LongInt Slot = Context.Slots(ParameterId), ProcedureId = Context.Owners(ParameterId)
        If Slot = 0 OrElse ProcedureId < 1 Then Continue For
        With ContractSymbols(ProcedureId)
            If .OriginText <> "source" OrElse .BodyStartLine < 1 OrElse .BodyEndLine < .BodyStartLine OrElse .BodyHasOpaqueCode OrElse _
               (.ProcedureAttributes And (FBLINT_SEMANTIC_PROC_ATTRIB_VIRTUAL Or FBLINT_SEMANTIC_PROC_ATTRIB_ABSTRACT Or CONTRACT_PROC_ATTRIB_NAKED)) OrElse _
               .OverrideId <> 0 OrElse .VirtualSlot <> 0 Then Continue For
        End With
        With ContractParameters(Slot - 1)
            If .ModeText <> "byval" Then Continue For
            Dim As LongInt Dtype = ContractSymbols(ParameterId).DataTypeId, BaseType = Dtype And 31
            If (Dtype And &H1E0) <> &H20 OrElse ConstPointeeData(Dtype) OrElse ContractSymbols(ParameterId).SubTypeId <> 0 Then Continue For
            Dim As LongInt TypeRow = Schema27Find("Y", LTrim(Str(Schema27Rows(Schema27Find("S", LTrim(Str(ParameterId)))).ModuleOrdinal)), LTrim(Str(BaseType)))
            If Schema20Choice(Schema27Value(TypeRow, 3), "|integer|float|") = 0 AndAlso BaseType <> 1 Then Continue For
            Dim As LongInt VariableId = EnumCanonicalSymbolId(.VariableId)
            If VariableId < 1 OrElse Variables(VariableId) > 0 Then FailureText = "pointer-parameter body identity is inconsistent": Exit For
            With ContractSymbols(VariableId)
                If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
                   (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL) = 0 OrElse _
                   EnumCanonicalSymbolId(.OwnerId) <> EnumCanonicalSymbolId(ProcedureId) OrElse _
                   (.DataTypeId And &H3FFFF) <> (Dtype And &H3FFFF) OrElse .SubTypeId <> 0 Then
                    FailureText = "pointer-parameter body storage disagrees with its formal": Exit For
                End If
            End With
            Variables(VariableId) = CLng(ParameterId)
        End With
    Next ParameterId
    Dim As LongInt RowIndex = Schema27First("B")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 2) = "reference" Then
            Dim As LongInt VariableId = EnumCanonicalSymbolId(Schema27Number(RowIndex, 1))
            If VariableId > 0 AndAlso Variables(VariableId) > 0 Then Referenced(Variables(VariableId)) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("MR")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(Schema27Value(RowIndex, 4), 10) = "reference-" Then
            Dim As LongInt VariableId = EnumCanonicalSymbolId(Schema27Number(RowIndex, 2))
            If VariableId > 0 AndAlso Variables(VariableId) > 0 Then Referenced(Variables(VariableId)) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' Generic EX coverage can be unavailable for accepted standalone calls or
    ' indexed writes. Their independent selected-call and assignment receipts
    ' below own the complete effects needed here; absence of generic EX is
    ' never used as evidence that these statements have no effects.
    Dim As AssignmentInput Assignments()
    Dim As FunctionResultInput Results()
    Dim As LongInt AssignmentCount
    If IndexAssignmentInputs(Assignments(), AssignmentCount) = 0 OrElse IndexFunctionResultInputs(Results()) = 0 Then
        FailureText = "pointer-parameter write/result coverage is incomplete"
    End If
    For Slot As LongInt = 1 To AssignmentCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        With Assignments(Slot)
            ConstPointeeMark .LeftRow, 0, Variables(), Blocked(), OriginHeads(), NextOrigins(), WorkLeft
            Dim As LongInt LeftType = Schema27Number(.LeftRow, 12)
            Dim As LongInt LeftSymbol = Schema27Number(.LeftRow, 13)
            Dim As String Payload = Schema27Value(.PropertyRow, 4)
            If FblintTsvField(Payload, 2) = "compound" Then Continue For
            If (LeftType And &H1E0) > 0 AndAlso ConstPointeeData(LeftType) = 0 Then _
                ConstPointeeMark .RightRow, -1, Variables(), Blocked(), OriginHeads(), NextOrigins(), WorkLeft
            If LeftSymbol > 0 AndAlso LeftSymbol <= UBound(ContractSymbols) AndAlso _
               (ContractSymbols(LeftSymbol).Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF) AndAlso _
               (LeftType And CONST_POINTEE_VALUE_CONST) = 0 Then _
                ConstPointeeMark .RightRow, 0, Variables(), Blocked(), OriginHeads(), NextOrigins(), WorkLeft
        End With
    Next Slot
    For Slot As LongInt = 0 To UBound(Results)
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        If Results(Slot).PropertyRow > 0 Then
            Dim As LongInt ResultType = ContractSymbols(Results(Slot).ProcedureId).DataTypeId
            If ConstPointeeData(ResultType) Then Continue For
            Dim As Integer BlockData = -1
            If Results(Slot).ReferenceForm = "reference" AndAlso (ResultType And CONST_POINTEE_VALUE_CONST) = 0 Then BlockData = 0
            ConstPointeeMark Schema27Find("E", LTrim(Str(Results(Slot).ExpressionId))), BlockData, _
                Variables(), Blocked(), OriginHeads(), NextOrigins(), WorkLeft
        End If
    Next Slot
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        With ContractNodes(NodeId)
            ' REF variable initialization binds an address directly and does
            ' not create an ordinary source assignment. The selected native
            ' destination symbol retains both REF and its declared value type.
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then
                Dim As LongInt LeftId = .LeftId
                If LeftId > 0 AndAlso ContractNodes(LeftId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
                    Dim As LongInt AliasId = ContractNodes(LeftId).SymbolId
                    If AliasId > 0 AndAlso (ContractSymbols(AliasId).Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF) Then
                        Dim As LongInt AliasType = ContractSymbols(AliasId).DataTypeId
                        If (AliasType And &H1E0) > 0 OrElse (AliasType And CONST_POINTEE_VALUE_CONST) = 0 Then _
                            ConstPointeeNative .RightId, -1, Variables(), Blocked(), WorkLeft
                    End If
                End If
            End If
            If .ClassId <> CONST_POINTEE_ARGUMENT_NODE OrElse Schema27Number(MemorySemanticPhase(NodeId), 4) <> 1 Then Continue For
            Dim As LongInt SourceRow = Schema27Find("E", Schema27Value(Schema27Find("K", "node", LTrim(Str(NodeId)), "call-argument-expression"), 4))
            If SourceRow Then
                ConstPointeeMark SourceRow, -1, Variables(), Blocked(), OriginHeads(), NextOrigins(), WorkLeft
            Else
                ConstPointeeNative .LeftId, -1, Variables(), Blocked(), WorkLeft
            End If
            ' ARG passing-mode describes the lowered ABI. Consult the selected
            ' formal G slot for the source ByRef contract instead.
            Dim As LongInt FormalSlot
            If .SymbolId > 0 Then FormalSlot = Context.Slots(.SymbolId)
            If FormalSlot > 0 AndAlso ContractParameters(FormalSlot - 1).ModeText = "byref" AndAlso _
               (ContractSymbols(.SymbolId).DataTypeId And CONST_POINTEE_VALUE_CONST) = 0 Then
                If SourceRow Then
                    ConstPointeeMark SourceRow, 0, Variables(), Blocked(), OriginHeads(), NextOrigins(), WorkLeft
                Else
                    ConstPointeeNative .LeftId, 0, Variables(), Blocked(), WorkLeft
                End If
            End If
        End With
    Next NodeId
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText
    Dim As ConstPointeeFinding Pending()
    ReDim Pending(0 To 31)
    Dim As LongInt PendingCount
    For VariableId As LongInt = 1 To UBound(Variables)
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        Dim As LongInt ParameterId = Variables(VariableId)
        If ParameterId = 0 OrElse Referenced(ParameterId) = 0 OrElse Blocked(ParameterId) Then Continue For
        Dim As LongInt ProcedureId = Context.Owners(ParameterId)
        If ConstPointeeConflict(ProcedureId, ParameterId, WorkLeft) Then Continue For
        If PendingCount >= CONST_POINTEE_SITE_LIMIT Then FailureText = "pointer-parameter finding limit exceeded": Exit For
        If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
        Dim As AssignmentStorage Origin
        Dim As String ParameterText = LTrim(Str(ParameterId))
        Origin.LocationRow = Schema27Find("LOC", "declaration", Schema27Value(Context.Declarations(ParameterId), 1), "range")
        Origin.MacroOriginRow = Schema27Find("MR", "symbol", ParameterText, "formal-name")
        If Origin.MacroOriginRow > 0 Then Origin.LocationRow = 0
        If SelfAssignmentSite(Origin, Pending(PendingCount).Site, WorkLeft, FailureText) = 0 Then Exit For
        Pending(PendingCount).MessageText = "Accepted uses of pointer parameter " + ParameterApiName(ParameterId, ContractParameters(Context.Slots(ParameterId) - 1).Ordinal) + _
            " permit a pointer to Const primitive data. " + _
            "This differs from Const on the pointer value. Review all declarations and interface contracts; no automatic signature rewrite."
        PendingCount += 1
    Next VariableId
    If WorkLeft < 0 Then FailureText = "pointer-parameter const traversal budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: pointer-parameter const publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, RuleId, .MessageText, "api"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_const_pointee.bi
