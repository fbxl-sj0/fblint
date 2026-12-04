' Project: fb-linter
' File: fb_linter_memory_raw_rules.bi
' Purpose: Review accepted raw clearing and copying operations.
' Responsibilities: Runtime and C ABI identities, typed destinations and byte sizes.
' This file intentionally does NOT infer object ownership from source names.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_MEMORY_RAW_RULES_BI
#Define FB_LINTER_MEMORY_RAW_RULES_BI
#Include Once "fb_linter_semantic_expression_facts.bi"
#Include Once "fb_linter_semantic_value_context.bi"
#Include Once "fb_linter_semantic_native_calls.bi"

' -------------------------------------------------------------------------
' Accepted runtime and external C memory operations
' -------------------------------------------------------------------------

Function MemoryRawOperation(ByVal NodeId As LongInt) As Integer
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then Return 0
        Dim As LongInt ProcedureId = .SymbolId
        If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then Return 0
        With ContractSymbols(ProcedureId)
            ' CLEAR is a compiler runtime procedure with a BYREF AS ANY
            ' destination. Its ABI alias is memset, not a distinct CRT API.
            If .OriginText = "runtime" AndAlso .NameText = "CLEAR" AndAlso _
               .AliasText = "memset" AndAlso ContractNodes(NodeId).CallKind = "runtime" Then Return 1
            If ContractNodes(NodeId).CallKind <> "direct" OrElse _
               .BodyStartLine > 0 OrElse .ReturnByRef Then Return 0
            If (.DataTypeId And &H1FF) <> &H20 Then Return 0
            Dim As Integer OperationKind
            Select Case .AliasText
            Case "memset": OperationKind = 2
            Case "memcpy", "memmove": OperationKind = 3
            Case Else: Return 0
            End Select
            Dim As String LinkageText = Schema27Value(Schema27Find("K", "symbol", _
                LTrim(Str(ProcedureId)), "procedure-linkage"), 4)
            If LinkageText <> "c" AndAlso LinkageText <> "basic" Then Return 0
            If .CallingConvention <> "cdecl" Then
                Dim As LongInt NativeRow = Schema27Find("N", LTrim(Str(NodeId)))
                If NativeRow < 1 Then Return 0
                Dim As LongInt TargetRow = Schema27Find("Q", LTrim(Str(Schema27Rows(NativeRow).ModuleOrdinal)))
                ' Win64 has one register ABI for the two calling conventions.
                ' Win32 STDCALL changes stack cleanup and is not a C prototype.
                If .CallingConvention <> "stdcall" OrElse Schema27Value(TargetRow, 2) <> "win64" OrElse _
                   Schema27Number(TargetRow, 6) <> 8 Then Return 0
            End If
            If Schema27Number(Schema27Find("F", LTrim(Str(ProcedureId))), 4) <> 3 Then Return 0
            If Schema27Find("G", LTrim(Str(ProcedureId)), "-1") > 0 Then Return 0
            For Ordinal As LongInt = 0 To 2
                Dim As LongInt ParameterIndex = ContractParameterAt(ProcedureId, Ordinal)
                If ParameterIndex < 0 Then Return 0
                With ContractParameters(ParameterIndex)
                    If .SymbolId < 1 OrElse .SymbolId > UBound(ContractSymbols) Then Return 0
                    Dim As LongInt ParameterType = ContractSymbols(.SymbolId).DataTypeId And &H1FF
                    If .ModeText <> "byval" AndAlso _
                       (Ordinal <> 0 OrElse .ModeText <> "byref" OrElse ParameterType <> 0) Then Return 0
                    Select Case Ordinal
                    Case 0
                        ' A translated BYREF AS ANY parameter is the same
                        ' void-address ABI as BYVAL AS ANY PTR.
                        If ParameterType <> &H20 AndAlso ParameterType <> 0 Then Return 0
                        If ParameterType = 0 AndAlso .ModeText <> "byref" Then Return 0
                    Case 1
                        If OperationKind = 2 Then
                            If SemanticCallFormal(ProcedureId, 1, "int") = 0 Then Return 0
                        Else
                            If ParameterType <> &H20 Then Return 0
                        End If
                    Case 2
                        If SemanticCallFormal(ProcedureId, 2, "size") = 0 Then Return 0
                    End Select
                End With
            Next Ordinal
            Return OperationKind
        End With
    End With
End Function

Sub MemoryRawDestination(ByVal NodeId As LongInt, ByRef DataTypeId As LongInt, _
    ByRef SubTypeId As LongInt, ByRef PointerStorage As Integer, ByRef WorkLeft As LongInt)
    DataTypeId = 0: SubTypeId = 0: PointerStorage = 0
    NodeId = MemorySemanticUnwrap(NodeId, WorkLeft)
    If NodeId < 1 Then Exit Sub
    With ContractNodes(NodeId)
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then
            NodeId = .LeftId
            If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Exit Sub
            DataTypeId = ContractNodes(NodeId).DataTypeId
            SubTypeId = ContractNodes(NodeId).SubTypeId
            PointerStorage = ((DataTypeId And &H1E0) <> 0)
        ElseIf (.DataTypeId And &H1E0) = &H20 Then
            DataTypeId = .DataTypeId - &H20
            SubTypeId = .SubTypeId
        End If
    End With
End Sub

' ST keeps logical #LINE coordinates. Its checked LOC keeps the physical
' opening token used for diagnostics and suppressions. Generated statements
' use the outer invocation's mapped name rather than macro replacement text.
Private Function MemoryRawLocation(ByVal NodeId As LongInt, ByRef WorkLeft As LongInt) As LongInt
    Dim As LongInt OwnerRow = Schema27Find("OWN", "node", LTrim(Str(NodeId)))
    Dim As String StatementId = Schema27Value(OwnerRow, 3)
    Dim As LongInt LocationRow = Schema27Find("LOC", "statement", StatementId, "opening-token")
    Dim As LongInt OriginRow = Schema27Find("MR", "statement", StatementId, "start")
    If OriginRow > 0 Then
        Dim As LongInt MacroRow = Schema27Find("MI", Schema27Value(OriginRow, 3))
        Dim As Integer Depth
        Do While MacroRow > 0
            WorkLeft -= 1: Depth += 1
            If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
            LocationRow = Schema27Find("LOC", "macro-attempt", Schema27Value(MacroRow, 1), "name")
            MacroRow = Schema27Find("MI", Schema27Value(MacroRow, 2))
        Loop
    End If
    If Schema27Value(LocationRow, 11) <> "mapped" Then Return 0
    Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
    Dim As LongInt LineValue = Schema27Number(LocationRow, 5), ColumnValue = Schema27Number(LocationRow, 6)
    If FileRow < 1 OrElse LineValue < 1 OrElse LineValue > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
       ColumnValue < 0 OrElse ColumnValue >= CONSTRUCT_METRIC_POSITION_LIMIT Then Return 0
    Return LocationRow
End Function

Private Sub MemoryRawReport(ByVal LocationRow As LongInt, ByRef RuleId As String, ByRef MessageText As String)
    If RuleIsEnabled(RuleId, "ptr") = 0 Then Exit Sub
    Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
    ConstantReportAt Schema27Value(FileRow, 2), CInt(Schema27Number(LocationRow, 5)), _
        CInt(Schema27Number(LocationRow, 6) + 1), RuleId, MessageText, "ptr"
End Sub

' -------------------------------------------------------------------------
' Complete analysis before publishing diagnostics
' -------------------------------------------------------------------------

#Include Once "fb_linter_raw_memory_nontrivial.bi"

Sub RunMemoryRawChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse _
       (RuleIsEnabled("FBL804", "memory") = 0 AndAlso RuleIsEnabled("FBL808", "memory") = 0 AndAlso _
        RuleIsEnabled("FBL-MEM-003", "mem") = 0 AndAlso RuleIsEnabled("FBL-PTR-024", "ptr") = 0 AndAlso _
        RuleIsEnabled("FBL-PTR-027", "ptr") = 0 AndAlso RuleIsEnabled("FBL-PTR-028", "ptr") = 0) Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For Capability As Integer = 1 To 3
            Dim As String CapabilityText
            Select Case Capability
            Case 1: CapabilityText = "procedure-linkage"
            Case 2: CapabilityText = "selected-call-argument-inputs"
            Case 3: CapabilityText = "typed-source-expressions"
            End Select
            If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), CapabilityText), 3) <> "available" Then
                If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                    RecordAnalysisFailure "fb-linter: raw memory " + CapabilityText + " facts are unavailable for " + RootPath
                Exit Sub
            End If
        Next Capability
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = MEMORY_SEMANTIC_WORK_LIMIT
    Dim As Integer QueryFactsAvailable = -1
    If RuleIsEnabled("FBL808", "memory") OrElse RuleIsEnabled("FBL-MEM-003", "mem") Then
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "size-query-inputs"), 3) <> "available" Then
                QueryFactsAvailable = 0
                If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                    RecordAnalysisFailure "fb-linter: raw memory size query inputs are unavailable for " + RootPath
                Exit For
            End If
        Next ModuleOrdinal
    End If
    Dim As LongInt Expressions(), SizeQueries(), QueryFindings(), Locations()
    Dim As UByte Findings()
    MemorySizeExpressionIndex Expressions(), SizeQueries(), WorkLeft
    ReDim Findings(0 To UBound(ContractNodes))
    ReDim QueryFindings(0 To UBound(ContractNodes))
    ReDim Locations(0 To UBound(ContractNodes))
    Dim As LongInt OperationKind, DestinationId, SizeId, FillId, PhaseRow
    Dim As LongInt DataTypeId, SubTypeId, QueryRow
    Dim As Integer PointerStorage, NegativeValue, HasExactSize
    Dim As ULongInt Magnitude
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        OperationKind = MemoryRawOperation(NodeId)
        If OperationKind = 0 Then Continue For
        PhaseRow = MemorySemanticPhase(NodeId)
        If PhaseRow = 0 OrElse Schema27Number(PhaseRow, 4) <> 1 Then Continue For
        DestinationId = MemorySizeArgument(NodeId, 0, WorkLeft)
        SizeId = MemorySemanticUnwrap(MemorySizeArgument(NodeId, 2, WorkLeft), WorkLeft)
        HasExactSize = MemorySizeInteger(SizeId, Magnitude, NegativeValue)
        If OperationKind < 3 Then
            FillId = MemorySemanticUnwrap(MemorySizeArgument(NodeId, 1, WorkLeft), WorkLeft)
            Dim As ULongInt FillMagnitude
            Dim As Integer FillNegative
            Dim As Integer HasExactFill = MemorySizeInteger(FillId, FillMagnitude, FillNegative)
            If HasExactSize AndAlso Magnitude = 0 Then
                ' Preserve CLEAR's existing no-op advice. For CRT calls, a
                ' known zero or negative fill cannot be improved by swapping
                ' the arguments, so the upstream swap warning stays quiet.
                If OperationKind = 1 OrElse HasExactFill = 0 OrElse _
                   (FillNegative = 0 AndAlso FillMagnitude > 0) Then Findings(NodeId) Or= 8
            End If
            If SelectedRuleCount > 0 AndAlso HasExactFill Then
                ' Signed and unsigned byte spellings express the same useful
                ' patterns. In particular, -1 intentionally fills all bits.
                ' Review only values requiring more than one byte to express.
                If (FillNegative = 0 AndAlso FillMagnitude > 255) OrElse _
                   (FillNegative AndAlso FillMagnitude > 128) Then Findings(NodeId) Or= 16
            End If
        End If
        If HasExactSize AndAlso Magnitude = 0 Then Continue For
        MemoryRawDestination DestinationId, DataTypeId, SubTypeId, PointerStorage, WorkLeft
        If OperationKind < 3 AndAlso MemorySizeManaged(DataTypeId, SubTypeId, WorkLeft) Then
            Findings(NodeId) Or= 1
            If OperationKind = 1 Then Findings(NodeId) Or= 2
            If QueryFactsAvailable AndAlso OperationKind = 1 Then
                QueryRow = SizeQueries(SizeId)
                If QueryRow = 0 Then QueryRow = Expressions(SizeId)
                If MemorySizeQuery(QueryRow, WorkLeft, "len", 0) > 0 Then Findings(NodeId) Or= 4
            End If
        End If
        ' Taking the address of pointer storage explicitly requests its
        ' representation. That operation does not claim to measure a pointee.
        If QueryFactsAvailable AndAlso PointerStorage = 0 Then
            QueryRow = SizeQueries(SizeId)
            If QueryRow = 0 Then QueryRow = Expressions(SizeId)
            QueryRow = MemorySizeQuery(QueryRow, WorkLeft, "sizeof")
            If QueryRow > 0 Then QueryFindings(NodeId) = QueryRow
        End If
    Next NodeId
    If RawNontrivialInputs(RootPath, Findings(), WorkLeft) = 0 Then Exit Sub
    For NodeId As LongInt = 1 To UBound(Findings)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        If ((Findings(NodeId) And 8) AndAlso RuleIsEnabled("FBL-PTR-027", "ptr")) OrElse _
           ((Findings(NodeId) And 16) AndAlso RuleIsEnabled("FBL-PTR-028", "ptr")) Then
            Locations(NodeId) = MemoryRawLocation(NodeId, WorkLeft)
            If Locations(NodeId) = 0 Then
                RecordAnalysisFailure "fb-linter: raw fill physical opening or invocation is unavailable for " + RootPath
                Exit Sub
            End If
        End If
    Next NodeId
    If WorkLeft < 0 Then
        RecordAnalysisFailure "fb-linter: raw memory work budget exceeded for " + RootPath
        Exit Sub
    End If
    For NodeId As LongInt = 1 To UBound(Findings)
        If Findings(NodeId) And 1 Then MemorySemanticReport RootPath, NodeId, "FBL-PTR-024", _
            "compiler-selected raw clearing targets managed storage and bypasses its lifetime operations.", "ptr"
        If Findings(NodeId) And 32 Then MemorySemanticReport RootPath, NodeId, "FBL-PTR-024", _
            "compiler-selected raw copy bypasses nontrivial record copy operations.", "ptr"
        If Findings(NodeId) And 64 Then MemorySemanticReport RootPath, NodeId, "FBL-PTR-024", _
            "compiler-selected raw comparison bypasses declared record comparison operators; review its intended value semantics.", "ptr"
        If Findings(NodeId) And 128 Then MemorySemanticReport RootPath, NodeId, "FBL-PTR-024", _
            "configured raw fill bypasses record construction or lifetime operations.", "ptr"
        If Findings(NodeId) And 2 Then MemorySemanticReport RootPath, NodeId, "FBL804", _
            "compiler-selected Clear targets storage with owned members or lifetime operations."
        If Findings(NodeId) And 4 Then MemorySemanticReport RootPath, NodeId, "FBL808", _
            "compiler-selected Clear uses a Len query for managed storage."
        If Findings(NodeId) And 8 Then MemoryRawReport Locations(NodeId), "FBL-PTR-027", _
            "compiler-selected raw fill has a zero byte count; review whether fill and size arguments were swapped."
        If Findings(NodeId) And 16 Then MemoryRawReport Locations(NodeId), "FBL-PTR-028", _
            "compiler-valued raw fill lies outside the signed/unsigned byte range and is truncated to one byte."
        If QueryFindings(NodeId) > 0 Then NumericSemanticReport RootPath, QueryFindings(NodeId), 0, _
            "FBL-MEM-003", "compiler-selected memory byte count measures pointer storage; review whether pointee storage was intended.", "mem"
    Next NodeId
End Sub

#EndIf
' end of fb_linter_memory_raw_rules.bi
