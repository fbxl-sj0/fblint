' Project: fb-linter
' File: fb_linter_raw_memory_nontrivial.bi
' Purpose: Review raw C operations that bypass record value operations.
' Responsibilities: Selected APIs, original operands, copy traits and comparisons.
' This file intentionally does NOT infer ownership from names or rewrite calls.
#Ifndef FB_LINTER_RAW_MEMORY_NONTRIVIAL_BI
#Define FB_LINTER_RAW_MEMORY_NONTRIVIAL_BI
#Include Once "fb_linter_native_lifetime.bi"
Declare Function DeniedApiQualifiedName(ByVal SymbolId As LongInt, ByRef NameOut As String, ByRef WorkLeft As LongInt) As Integer

' -------------------------------------------------------------------------
' Separate fill, copy and comparison contracts
' -------------------------------------------------------------------------

Private Function RawNontrivialPolicy(ByVal ProcedureId As LongInt, ByRef Names As String, _
    ByRef WorkLeft As LongInt) As Integer
    If Len(Names) = 0 Then Return 0
    Dim As String QualifiedName
    If DeniedApiQualifiedName(ProcedureId, QualifiedName, WorkLeft) = 0 Then Return 0
    Return InStr(";" + Names + ";", ";" + UCase(QualifiedName) + ";") <> 0
End Function

Private Function RawNontrivialApi(ByRef Calls As SemanticCallIndex, ByVal Slot As LongInt, _
    ByRef SizeOrdinal As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt RowIndex = Calls.Nodes(Slot).RowIndex
    Dim As LongInt ProcedureId = Schema27Number(RowIndex, 9)
    If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then Return 0
    If Schema27Property(Schema27Value(RowIndex, 1), "call-kind") <> "direct" Then Return 0
    Dim As LongInt Signature = Schema27Find("F", LTrim(Str(ProcedureId)))
    If Schema27Find("G", LTrim(Str(ProcedureId)), "-1") Then Return 0
    Dim As Integer Kind, Configured = 0, Count = 3
    SizeOrdinal = 2
    If RawNontrivialPolicy(ProcedureId, Options.RawMemorySetNames, WorkLeft) Then Kind = 1
    If RawNontrivialPolicy(ProcedureId, Options.RawMemoryCopyNames, WorkLeft) Then
        If Kind Then FailureText = "raw memory API has conflicting configured contracts": Return 0
        Kind = 2
    End If
    If RawNontrivialPolicy(ProcedureId, Options.RawMemoryCompareNames, WorkLeft) Then
        If Kind Then FailureText = "raw memory API has conflicting configured contracts": Return 0
        Kind = 3
    End If
    If Kind Then
        ' A configured function supplies its own API contract. Its selected
        ' formals still must consume the two operands and the byte count.
        Configured = -1
    Else
        Dim As String AliasText = SemanticCallExternalAlias(Calls, Slot, WorkLeft, FailureText)
        Select Case AliasText
        Case "memset": Kind = 1
        Case "memcpy", "memmove", "strncpy", "stpncpy": Kind = 2
        Case "memccpy", "_memccpy": Kind = 2: Count = 4: SizeOrdinal = 3
        Case "strcpy": Kind = 2: Count = 2: SizeOrdinal = -1
        Case "memcmp", "strncmp": Kind = 3
        Case "strcmp": Kind = 3: Count = 2: SizeOrdinal = -1
        Case Else: Return 0
        End Select
        With ContractSymbols(ProcedureId)
            If Kind = 3 Then
                If (.DataTypeId And &H1E0) <> 0 Then Return 0
                Dim As LongInt TypeRow = Schema27Find("Y", LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal)), LTrim(Str(.DataTypeId And 31)))
                If Schema27Number(TypeRow, 4) <> 4 Then Return 0
                If Schema20Choice(Schema27Value(TypeRow, 3), "|long|integer|") = 0 Then Return 0
            Else
                If (.DataTypeId And &H1FF) <> &H20 AndAlso (.DataTypeId And &H1FF) <> &H24 Then Return 0
            End If
        End With
    End If
    If Schema27Number(Signature, 4) <> Count OrElse Schema27Number(Signature, 6) Then Return 0
    If SemanticCallFormal(ProcedureId, 0, "ptr") = 0 Then Return 0
    If Kind = 1 Then
        If Configured = 0 AndAlso SemanticCallFormal(ProcedureId, 1, "int") = 0 Then Return 0
    ElseIf SemanticCallFormal(ProcedureId, 1, "ptr") = 0 Then
        Return 0
    End If
    If SizeOrdinal >= 0 AndAlso SemanticCallFormal(ProcedureId, SizeOrdinal, "size") = 0 Then Return 0
    If Count = 4 AndAlso SemanticCallFormal(ProcedureId, 2, "int") = 0 Then Return 0
    Return Kind
End Function

Private Function RawNontrivialCopyType(ByVal TypeId As LongInt, States() As UByte, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String, ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then
        FailureText = "raw copy value type budget exceeded": Return 0
    End If
    If TypeId < 1 OrElse TypeId > UBound(States) OrElse Schema27Find("U", LTrim(Str(TypeId))) = 0 Then
        FailureText = "raw copy record observation is unavailable": Return 0
    End If
    Select Case States(TypeId)
    Case 1: FailureText = "raw copy value type graph is cyclic": Return 0
    Case 2: Return 0
    Case 3: Return -1
    End Select
    States(TypeId) = 1
    Dim As Integer Nontrivial = 0
    With ContractSymbols(TypeId)
        ' A default constructor alone does not make a copy nontrivial. The
        ' selected copy members, value fields and virtual storage do. A user
        ' destructor is likewise not evidence of a custom copy operation.
        Dim As LongInt Procedures(0 To 3) = {.CopyConstructorId, .ConstCopyConstructorId, .CopyAssignmentId, .ConstCopyAssignmentId}
        For Slot As Integer = 0 To UBound(Procedures)
            If Procedures(Slot) = 0 Then Continue For
            Dim As String RoleText = IIf(Slot < 2, "copy-constructor", "copy-assignment")
            If NativeLifetimeSelectedProcedure(TypeId, Procedures(Slot), RoleText, WorkLeft, FailureText) = 0 Then Return 0
            If Slot < 2 OrElse ContractSymbols(Procedures(Slot)).OriginText = "source" Then Nontrivial = -1
        Next Slot
        If (.StatusFlags And NATIVE_LIFETIME_HAS_RTTI) Then Nontrivial = -1
        If .HasDeclaredFieldCount = 0 Then FailureText = "raw copy field coverage is unavailable": Return 0
        Dim As LongInt FieldId = .FirstField
        Do While FieldId > 0
            WorkLeft -= 1
            If WorkLeft < 0 OrElse FieldId > UBound(ContractSymbols) Then
                FailureText = "raw copy field budget exceeded": Return 0
            End If
            With ContractSymbols(FieldId)
                If .ArrayIsRuntime Then Nontrivial = -1
                Select Case (.DataTypeId And &H1FF)
                Case NATIVE_LIFETIME_STRING_TYPE, NATIVE_LIFETIME_USTRING_TYPE: Nontrivial = -1
                Case NATIVE_LIFETIME_STRUCT_TYPE
                    If RawNontrivialCopyType(.SubTypeId, States(), WorkLeft, FailureText, Depth + 1) Then Nontrivial = -1
                End Select
                If Len(FailureText) Then Return 0
                FieldId = .NextField
            End With
        Loop
        If .BaseTypeId > 0 Then
            If RawNontrivialCopyType(.BaseTypeId, States(), WorkLeft, FailureText, Depth + 1) Then Nontrivial = -1
        End If
    End With
    States(TypeId) = IIf(Nontrivial, 3, 2)
    Return Nontrivial
End Function

' -------------------------------------------------------------------------
' Original arguments and whole-object size queries
' -------------------------------------------------------------------------

Private Function RawNontrivialArgument(ByRef Calls As SemanticCallIndex, ByVal Slot As LongInt, _
    ByVal Ordinal As Integer, ByRef Fact As SemanticExpressionFact, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt ArgumentSlot
    If SemanticCallSelectedArgument(Calls, Slot, Ordinal, ArgumentSlot, WorkLeft, FailureText) = 0 Then Return 0
    If SemanticCallArgumentInput(Schema27Number(Calls.Nodes(ArgumentSlot).RowIndex, 1), Fact) = 0 Then
        FailureText = "raw memory original argument observation is unavailable": Return 0
    End If
    Return -1
End Function

Private Function RawNontrivialInputs(ByRef RootPath As String, Findings() As UByte, _
    ByRef WorkLeft As LongInt) As Integer
    If RuleIsEnabled("FBL-PTR-024", "ptr") = 0 Then Return -1
    Dim As SemanticCallIndex Calls
    Dim As String FailureText
    Dim As UByte CopyStates(Any), Comparisons(Any)
    ReDim CopyStates(0 To UBound(ContractSymbols)): ReDim Comparisons(0 To UBound(ContractSymbols))
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String Required(0 To 3) = {"size-query-inputs", "declaration-typing-inputs", "selected-member-roles", "procedure-typing-inputs"}
        For Capability As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Capability)) = 0 Then
                FailureText = "raw memory value-operation observations are unavailable": GoTo FailedInputs
            End If
        Next Capability
    Next ModuleOrdinal
    If SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 Then GoTo FailedInputs
    ' FB comparison operators are nonmember procedures. Their selected G
    ' formals identify records independently of spelling or namespace lookup.
    For ProcedureId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        With ContractSymbols(ProcedureId)
            If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse .ProcedureKind <> "operator" Then Continue For
            If Schema20Choice(.OperatorText, "|equal|not-equal|less-than|greater-than|less-or-equal|greater-or-equal|") = 0 Then Continue For
            For Ordinal As Integer = 0 To 1
                Dim As LongInt ParameterId = ContractParameterAt(ProcedureId, Ordinal)
                If ParameterId < 0 Then Continue For
                Dim As LongInt SymbolId = ContractParameters(ParameterId).SymbolId
                If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then FailureText = "raw comparison formal identity is unavailable": Exit For
                With ContractSymbols(SymbolId)
                    If (.DataTypeId And &H1FF) = NATIVE_LIFETIME_STRUCT_TYPE AndAlso .SubTypeId > 0 AndAlso .SubTypeId <= UBound(Comparisons) Then Comparisons(.SubTypeId) = 1
                End With
            Next Ordinal
        End With
        If Len(FailureText) Then Exit For
    Next ProcedureId
    For Slot As LongInt = 1 To Calls.NodeCount
        WorkLeft -= 1: If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
        Dim As LongInt NodeId = Schema27Number(Calls.Nodes(Slot).RowIndex, 1)
        If NodeId < 1 OrElse NodeId > UBound(Findings) Then FailureText = "raw memory node identity is unavailable": Exit For
        If ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then Continue For
        Dim As Integer SizeOrdinal, Kind = RawNontrivialApi(Calls, Slot, SizeOrdinal, WorkLeft, FailureText)
        If Kind = 0 Then Continue For
        ' Existing CLEAR/memset storage policy publishes the fill case once.
        If Kind = 1 AndAlso MemoryRawOperation(NodeId) <> 0 Then Continue For
        Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
        If PhaseRow = 0 OrElse Schema27Number(PhaseRow, 4) <> 1 Then Continue For
        Dim As SemanticExpressionFact Destination, Source, SizeFact
        If RawNontrivialArgument(Calls, Slot, 0, Destination, WorkLeft, FailureText) = 0 Then Continue For
        ' Explicit void/byte pointer views ask for representation access.
        ' The original argument preserves that distinction before C lowering.
        If (Destination.Dtype And &H1FF) <> (NATIVE_LIFETIME_STRUCT_TYPE + &H20) Then Continue For
        Dim As LongInt TypeId = Destination.SubtypeId
        If TypeId < 1 OrElse TypeId > UBound(CopyStates) Then FailureText = "raw memory record identity is unavailable": Exit For
        If Kind > 1 Then
            If RawNontrivialArgument(Calls, Slot, 1, Source, WorkLeft, FailureText) = 0 Then Continue For
            If (Source.Dtype And &H1FF) <> (NATIVE_LIFETIME_STRUCT_TYPE + &H20) Then Continue For
        End If
        If SizeOrdinal >= 0 Then
            If RawNontrivialArgument(Calls, Slot, SizeOrdinal, SizeFact, WorkLeft, FailureText) = 0 Then Continue For
            Dim As LongInt QueryRow = MemorySizeQuery(Schema27Find("E", LTrim(Str(SizeFact.Identity))), WorkLeft, "sizeof", 0)
            If QueryRow = 0 Then Continue For
            Dim As String QueryId = Schema27Value(QueryRow, 1)
            If (Schema27Number(Schema27Find("K", "expression", QueryId, "size-query-dtype"), 4) And &H1FF) <> NATIVE_LIFETIME_STRUCT_TYPE Then Continue For
            If Schema27Number(Schema27Find("K", "expression", QueryId, "size-query-subtype"), 4) <> TypeId Then Continue For
        End If
        Select Case Kind
        Case 1
            If MemorySizeManaged(NATIVE_LIFETIME_STRUCT_TYPE, TypeId, WorkLeft) Then Findings(NodeId) Or= 128
        Case 2
            If RawNontrivialCopyType(TypeId, CopyStates(), WorkLeft, FailureText) Then Findings(NodeId) Or= 32
        Case 3
            If Comparisons(TypeId) Then Findings(NodeId) Or= 64
        End Select
    Next Slot
FailedInputs:
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "raw memory nontrivial type budget exceeded"
    If Len(FailureText) Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Return 0
    End If
    Return -1
End Function

#EndIf
' end of fb_linter_raw_memory_nontrivial.bi
