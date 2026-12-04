' Project: fb-linter
' File: fb_linter_string_append_rules.bi
' Purpose: Review dynamic String growth in accepted compiler-owned loops.
' Responsibilities: Selected append calls, descriptor identity and repeat proofs.
' This file intentionally does NOT parse assignments, loop headers or literals.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_STRING_APPEND_RULES_BI
#Define FB_LINTER_STRING_APPEND_RULES_BI

' -------------------------------------------------------------------------
' Selected runtime operations and storage identities
' -------------------------------------------------------------------------

Private Function StringAppendRuntime(ByVal NodeId As LongInt) As Integer
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL OrElse .CallKind <> "runtime" Then Return 0
        Dim As LongInt ProcedureId = .SymbolId
        If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then Return 0
        With ContractSymbols(ProcedureId)
            If .OriginText <> "runtime" Then Return 0
            Select Case .AliasText
            Case "fb_StrConcatAssign", "fb_StrConcatByref": Return 1
            Case "fb_StrAssign", "fb_StrInit", "fb_WstrAssignToA", "fb_WstrAssignToA_Init": Return 2
            End Select
        End With
    End With
    Return 0
End Function

Private Function StringAppendSourceCall(ByVal CallId As LongInt, ByRef WorkLeft As LongInt) As LongInt
    If StringAppendRuntime(CallId) = 1 Then Return CallId
    Dim As LongInt SourceId = MemorySizeArgument(CallId, 2, WorkLeft)
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse SourceId < 1 OrElse SourceId > UBound(ContractNodes) Then Return 0
        With ContractNodes(SourceId)
            Select Case .ClassId
            Case FBLINT_SEMANTIC_NODE_CLASS_CONV: SourceId = .LeftId
            Case FBLINT_SEMANTIC_NODE_CLASS_ASSIGN: SourceId = .RightId
            Case FBLINT_SEMANTIC_NODE_CLASS_CALL
                If .CallKind <> "runtime" OrElse .SymbolId < 1 Then Return 0
                With ContractSymbols(.SymbolId)
                    If .OriginText = "runtime" AndAlso _
                       (.AliasText = "fb_WstrConcatAW" OrElse .AliasText = "fb_StrConcat") Then Return SourceId
                End With
                Return 0
            Case Else: Return 0
            End Select
        End With
    Next Depth
    WorkLeft = -1
    Return 0
End Function

Private Function StringAppendDescriptorSize(ByVal CallId As LongInt, ByVal Ordinal As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt SizeId = MemorySemanticUnwrap(MemorySizeArgument(CallId, Ordinal, WorkLeft), WorkLeft)
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    Return (MemorySizeInteger(SizeId, Magnitude, NegativeValue) AndAlso Magnitude = 1 AndAlso NegativeValue <> 0)
End Function

' A BYREF String body variable contains a descriptor address. G identifies
' that passing mode independently of the VAR node's lowered pointer type.
' Local descriptors arrive through ADDROF. Shared descriptors use an OFFSET
' node carrying the same source symbol as its zero-offset VAR child. Arrays,
' arbitrary pointers and references without that exact identity need separate
' alias proofs.
Private Function StringAppendDescriptor(ByVal NodeId As LongInt, ByRefFormals() As UByte, _
    ByRef WorkLeft As LongInt) As LongInt
    NodeId = MemorySemanticUnwrap(NodeId, WorkLeft)
    If NodeId < 1 Then Return 0
    Dim As Integer AddressTaken
    Dim As LongInt AddressSymbolId
    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_ADDROF Then
        AddressTaken = -1
        NodeId = MemorySemanticUnwrap(ContractNodes(NodeId).LeftId, WorkLeft)
    ElseIf ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_OFFSET Then
        With ContractNodes(NodeId)
            If .ByteOffset <> 0 OrElse .SymbolId < 1 OrElse .LeftId < 1 Then Return 0
            AddressSymbolId = .SymbolId
            NodeId = MemorySemanticUnwrap(.LeftId, WorkLeft)
        End With
        AddressTaken = -1
    End If
    If NodeId < 1 OrElse ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse _
       ContractNodes(NodeId).ByteOffset <> 0 Then Return 0
    Dim As LongInt SymbolId = ContractNodes(NodeId).SymbolId
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    If AddressSymbolId > 0 AndAlso AddressSymbolId <> SymbolId Then Return 0
    With ContractSymbols(SymbolId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse (.DataTypeId And &H1FF) <> 17 OrElse _
           .ArrayRank <> 0 OrElse (.Attributes And CONTRACT_SYMBOL_ATTRIB_REF) <> 0 Then Return 0
    End With
    If AddressTaken Then
        If (ContractNodes(NodeId).DataTypeId And &H1FF) = 17 Then Return SymbolId
    ElseIf ByRefFormals(SymbolId) AndAlso (ContractNodes(NodeId).DataTypeId And &H1FF) = &H31 Then
        Return SymbolId
    End If
    Return 0
End Function

Private Function StringAppendLoop(ByVal BlockRow As LongInt, ByRef WorkLeft As LongInt) As LongInt
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse BlockRow < 1 Then Return 0
        Select Case Schema27Value(BlockRow, 5)
        Case "for", "while", "do": Return BlockRow
        Case "procedure": Return 0
        End Select
        BlockRow = Schema27Find("BLK", Schema27Value(BlockRow, 2))
    Next Depth
    WorkLeft = -1
    Return 0
End Function

' -------------------------------------------------------------------------
' Single-character, fixed-count repeat proofs
' -------------------------------------------------------------------------

#Include Once "fb_linter_string_repeat_inputs.bi"

' -------------------------------------------------------------------------
' Complete statement observations
' -------------------------------------------------------------------------

Private Sub StringAppendOperations(Calls() As LongInt, Owners() As LongInt, _
    Kinds() As UByte, ByRef WorkLeft As LongInt)
    Dim As UByte ByRefFormals()
    ReDim ByRefFormals(0 To UBound(ContractSymbols))
    For ParameterIndex As LongInt = 0 To ContractParameterCount - 1
        WorkLeft -= 1
        With ContractParameters(ParameterIndex)
            If .ModeText = "byref" AndAlso .VariableId > 0 AndAlso .VariableId <= UBound(ByRefFormals) Then _
                ByRefFormals(.VariableId) = 1
        End With
    Next ParameterIndex
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        Dim As Integer OperationKind = StringAppendRuntime(NodeId)
        If OperationKind = 0 Then Continue For
        Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
        If PhaseRow = 0 OrElse Schema27Number(PhaseRow, 4) <> 1 Then Continue For
        ' FB_STRSIZEVARLEN is -1. Fixed buffers use their actual capacity.
        If StringAppendDescriptorSize(NodeId, 1, WorkLeft) = 0 Then Continue For
        Dim As LongInt OwnerId = StringAppendDescriptor(MemorySizeArgument(NodeId, 0, WorkLeft), ByRefFormals(), WorkLeft)
        If OwnerId = 0 Then Continue For
        If OperationKind = 2 Then
            ' A Unicode BOM makes ordinary literals wide in FBC. The accepted
            ' operation may concatenate in wide storage, then assign back to
            ' the narrow descriptor. Follow that actual producer and require
            ' its first input to be the same descriptor as the assignment.
            Dim As LongInt SourceId = StringAppendSourceCall(NodeId, WorkLeft)
            If SourceId > 0 Then
                Dim As LongInt Ordinal
                If ContractSymbols(ContractNodes(SourceId).SymbolId).AliasText = "fb_StrConcat" Then Ordinal = 1
                If StringAppendDescriptorSize(SourceId, Ordinal + 1, WorkLeft) AndAlso _
                   StringAppendDescriptor(MemorySizeArgument(SourceId, Ordinal, WorkLeft), ByRefFormals(), WorkLeft) = OwnerId Then OperationKind = 1
            End If
        End If
        Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", LTrim(Str(NodeId))), 3))
        If StatementRow = 0 Then Continue For
        If Kinds(StatementRow) <> 0 Then
            Kinds(StatementRow) = 3 ' Multiple mutations do not supply a reset/repeat proof.
        Else
            Kinds(StatementRow) = CByte(OperationKind)
            Calls(StatementRow) = NodeId: Owners(StatementRow) = OwnerId
        End If
    Next NodeId
End Sub

Private Sub StringAppendBodyIndex(Closing() As UByte, BodyCounts() As LongInt, Counters() As LongInt, _
    ByRef WorkLeft As LongInt)
    Dim As LongInt RowIndex = Schema27First("BEND")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(RowIndex, 2))
        Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(RowIndex, 1))
        ' An inline IF repeats its opening statement as BEND. It is content.
        If Schema27Value(BlockRow, 3) <> Schema27Value(RowIndex, 2) Then Closing(StatementRow) = 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(Schema27Value(RowIndex, 3), 12) = "for-counter:" Then
            Dim As LongInt StatementRow = Schema27Find("ST", Mid(Schema27Value(RowIndex, 3), 13))
            If StatementRow > 0 Then Counters(StatementRow) = Schema27Number(RowIndex, 2)
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Closing(RowIndex) = 0 AndAlso Schema27Number(RowIndex, 2) = 0 AndAlso _
           Schema27Value(Schema27Find("STE", Schema27Value(RowIndex, 1)), 3) = "parsed" Then
            Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(RowIndex, 3))
            For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
                WorkLeft -= 1
                If WorkLeft < 0 OrElse BlockRow = 0 Then Exit For
                If Schema27Value(BlockRow, 5) = "procedure" Then Exit For
                BodyCounts(BlockRow) += 1
                BlockRow = Schema27Find("BLK", Schema27Value(BlockRow, 2))
                If Depth = MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1
            Next Depth
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
End Sub

Sub RunStringAppendChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 OrElse _
       (RuleIsEnabled("FBL-STR-008", "str") = 0 AndAlso RuleIsEnabled("FBL-STR-015", "str") = 0 AndAlso _
        RuleIsEnabled("FBL503", "strings") = 0) Then Exit Sub
    If RuleIsEnabled("FBL-STR-015", "str") Then
        Dim As String Required(0 To 5) = {"scalar-for-bound-inputs", "scalar-for-selected-steps", "scalar-for-entry-results", "selected-call-argument-inputs", "parsed-string-intrinsics", "lowered-ast"}
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            Dim As String ModuleText = LTrim(Str(ModuleOrdinal))
            For Index As Integer = 0 To UBound(Required)
                If Schema27Value(Schema27Find("CAP", ModuleText, Required(Index)), 3) <> "available" Then
                    If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                        RecordAnalysisFailure "fb-linter: original string repeat input is unavailable: " + Required(Index) + " for " + RootPath
                    Exit Sub
                End If
            Next Index
        Next ModuleOrdinal
    End If
    Dim As LongInt WorkLeft = MEMORY_SEMANTIC_WORK_LIMIT
    Dim As LongInt Calls(), Owners(), BodyCounts(), FreshOwners(), Counters()
    Dim As UByte Kinds(), Closing(), Pending(), WarnedLoops()
    Dim As String RepeatCounts()
    Dim As String RepeatBytes()
    Dim As String FailureText
    Dim As Long RepeatLocations()
    Dim As LongInt RepeatSiteCount
    ReDim Calls(0 To Schema27RowCount): ReDim Owners(0 To Schema27RowCount)
    ReDim BodyCounts(0 To Schema27RowCount): ReDim FreshOwners(0 To Schema27RowCount)
    ReDim RepeatCounts(0 To Schema27RowCount): ReDim RepeatBytes(0 To Schema27RowCount)
    ReDim RepeatLocations(0 To Schema27RowCount)
    ReDim Kinds(0 To Schema27RowCount)
    ReDim Closing(0 To Schema27RowCount): ReDim Pending(0 To Schema27RowCount)
    ReDim WarnedLoops(0 To Schema27RowCount)
    ReDim Counters(0 To Schema27RowCount)
    StringAppendOperations Calls(), Owners(), Kinds(), WorkLeft
    StringAppendBodyIndex Closing(), BodyCounts(), Counters(), WorkLeft
    Dim As LongInt RowIndex = Schema27First("ST")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(RowIndex, 3))
        Dim As LongInt LoopRow = StringAppendLoop(BlockRow, WorkLeft)
        If LoopRow > 0 AndAlso Closing(RowIndex) = 0 Then
            If Kinds(RowIndex) = 1 Then
                If FreshOwners(BlockRow) <> Owners(RowIndex) Then
                    If BlockRow = LoopRow AndAlso Schema27Number(RowIndex, 2) = 0 AndAlso BodyCounts(LoopRow) = 1 AndAlso _
                       Schema27Value(Schema27Find("STE", Schema27Value(RowIndex, 1)), 2) = "call-or-assignment" AndAlso _
                       RuleIsEnabled("FBL-STR-015", "str") Then
                        If StringRepeatByte(Calls(RowIndex), Counters(Schema27Find("ST", Schema27Value(LoopRow, 3))), RepeatBytes(RowIndex), WorkLeft, FailureText) Then
                            StringRepeatTripCount LoopRow, Counters(Schema27Find("ST", Schema27Value(LoopRow, 3))), _
                                RepeatCounts(RowIndex), WorkLeft, FailureText
                        End If
                    End If
                    If Len(RepeatCounts(RowIndex)) > 0 Then
                        Pending(RowIndex) = 3
                        RepeatLocations(RowIndex) = StringRepeatLocation(RowIndex, WorkLeft)
                        If RepeatLocations(RowIndex) = 0 Then FailureText = "string repeat physical append site is unavailable": Exit Do
                        RepeatSiteCount += 1
                    ElseIf RuleIsEnabled("FBL-STR-008", "str") Then
                        Pending(RowIndex) = 1
                    ElseIf RuleIsEnabled("FBL503", "strings") AndAlso WarnedLoops(LoopRow) = 0 Then
                        Pending(RowIndex) = 2: WarnedLoops(LoopRow) = 1
                    End If
                End If
            ElseIf Kinds(RowIndex) = 2 AndAlso BlockRow = LoopRow AndAlso Schema27Number(RowIndex, 2) = 0 AndAlso _
                   Schema27Value(Schema27Find("STE", Schema27Value(RowIndex, 1)), 2) = "call-or-assignment" Then
                FreshOwners(BlockRow) = Owners(RowIndex)
            Else
                FreshOwners(BlockRow) = 0
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "string append traversal budget exhausted"
    If Len(FailureText) Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    If RepeatSiteCount > 0 Then
        ' Plan physical repeat findings before publishing any diagnostics from
        ' this combined pass. Logical #Line paths are not edit/report sites.
        BeginFindingPublicationPlan WorkLeft
        For RowIndex = 1 To UBound(Pending)
            If Pending(RowIndex) <> 3 Then Continue For
            Dim As StringRepeatSite Site
            StringRepeatReadSite RepeatLocations(RowIndex), Site
            Dim As String MessageText = StringRepeatMessage(RepeatBytes(RowIndex), RepeatCounts(RowIndex))
            If PlanFindingPublication(Site.Path, Site.LineNumber, Site.ColumnNumber, "FBL-STR-015", MessageText) = 0 Then Exit For
        Next RowIndex
        If FinishFindingPublicationPlan() = 0 Then
            RecordAnalysisFailure "fb-linter: string repeat publication failed for " + RootPath: Exit Sub
        End If
    End If
    ConstantInitializeReporting
    For RowIndex = 1 To UBound(Pending)
        Select Case Pending(RowIndex)
        Case 1
            MemorySemanticReport RootPath, Calls(RowIndex), "FBL-STR-008", _
                "selected runtime operation appends to a dynamic String inside an accepted loop; review repeated buffer growth.", "str"
        Case 2
            MemorySemanticReport RootPath, Calls(RowIndex), "FBL503", _
                "selected runtime operation repeatedly grows a dynamic String in an accepted loop.", "strings"
        Case 3
            Dim As StringRepeatSite Site
            StringRepeatReadSite RepeatLocations(RowIndex), Site
            Dim As String MessageText = StringRepeatMessage(RepeatBytes(RowIndex), RepeatCounts(RowIndex))
            ConstantReportAt Site.Path, Site.LineNumber, Site.ColumnNumber, "FBL-STR-015", MessageText, "str"
        End Select
    Next RowIndex
End Sub

#EndIf
' end of fb_linter_string_append_rules.bi
