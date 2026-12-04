' Project: fb-linter parameter value policy
' File: fb_linter_parameter_byval_rules.bi
' Purpose: Review scalar ByRef inputs whose complete observed uses only read values.
' Responsibilities: Formal identity, native use paths, interface escapes and sites.
' This file intentionally does NOT infer callee effects or rewrite passing modes.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_PARAMETER_BYVAL_RULES_BI
#Define FB_LINTER_PARAMETER_BYVAL_RULES_BI

' -------------------------------------------------------------------------
' Interface and value boundaries
' -------------------------------------------------------------------------

Private Function ParameterByValProcedure(ByVal ProcedureId As LongInt) As Integer
    If ParameterApiProcedure(ProcedureId) = 0 Then Return 0
    With ContractSymbols(ProcedureId)
        Return (Schema20Choice(.ProcedureKind, "|sub|function|") AndAlso _
            (.Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or _
             FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXPORT)) = 0 AndAlso _
            (.ProcedureAttributes And (FBLINT_SEMANTIC_PROC_ATTRIB_VIRTUAL Or _
             FBLINT_SEMANTIC_PROC_ATTRIB_ABSTRACT)) = 0 AndAlso _
            .OverrideId = 0 AndAlso .BodyHasOpaqueCode = 0 AndAlso Len(.BodySourcePath) > 0)
    End With
End Function

Private Function ParameterByValScalar(ByVal VariableId As LongInt) As Integer
    With ContractSymbols(VariableId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
           (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF) = 0 Then Return 0
        If .DataTypeId And FBLINT_SEMANTIC_FBC_DATATYPE_POINTER_MASK Then Return -1
        If (.DataTypeId And &H1FF) = 10 Then Return -1 ' FBC enums carry an integer value and a canonical enum subtype.
        ' Strings and aggregates deliberately retain reference passing: value
        ' copies have allocation, constructor or buffer-layout consequences.
        Return FblintSemanticCompilerNumericTypeCode(.DataTypeId)
    End With
End Function

Private Function ParameterByValRead(ByVal NodeId As LongInt, ByVal VariableId As LongInt, _
    ByVal ProcedureId As LongInt, Modes() As UByte, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt DataTypeId = ContractSymbols(VariableId).DataTypeId
    With ContractNodes(NodeId)
        If .OwnerId <> ProcedureId Then Return 0
        Dim As LongInt ParentId = .ParentId
        If ParentId < 1 OrElse ParentId > UBound(ContractNodes) Then Return 0
        ' A ByRef scalar is represented by the address of the caller's slot.
        ' Reading its value requires the first native DEREF. Forwarding that
        ' address to another ByRef formal has no such DEREF and stays quiet.
        With ContractNodes(ParentId)
            If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_DEREF OrElse .LeftId <> NodeId OrElse _
               (.DataTypeId And &H1FF) <> (DataTypeId And &H1FF) OrElse _
               .SubTypeId <> ContractSymbols(VariableId).SubTypeId Then Return 0
        End With
        NodeId = ParentId
    End With
    Dim As LongInt Visits
    Do
        WorkLeft -= 1: Visits += 1
        If WorkLeft < 0 OrElse Visits > UBound(ContractNodes) Then WorkLeft = -1: Return 0
        Dim As LongInt ParentId = ContractNodes(NodeId).ParentId
        If ParentId < 1 OrElse ParentId > UBound(ContractNodes) Then Return 0
        With ContractNodes(ParentId)
            If .OwnerId <> ProcedureId Then Return 0
            Select Case .ClassId
            Case FBLINT_SEMANTIC_NODE_CLASS_ASSIGN
                Return (.RightId = NodeId AndAlso .OperatorText = "assign" AndAlso _
                    Schema27Value(Schema27Find("N", LTrim(Str(ParentId))), 7) = "builtin")
            Case FBLINT_SEMANTIC_NODE_CLASS_BOP, FBLINT_SEMANTIC_NODE_CLASS_UOP
                Return (Schema27Value(Schema27Find("N", LTrim(Str(ParentId))), 7) = "builtin")
            Case FBLINT_SEMANTIC_NODE_CLASS_CONV
                ' Overloaded conversions are CALLs, not these native values.
            Case FBLINT_SEMANTIC_NODE_CLASS_DEREF
                ' Reading a pointer to access its pointee does not replace
                ' the pointer parameter itself, even when the pointee is written.
                Return ((DataTypeId And FBLINT_SEMANTIC_FBC_DATATYPE_POINTER_MASK) <> 0 AndAlso .LeftId = NodeId)
            Case 22 ' FBC AST_NODECLASS_ARG retains its selected formal identity.
                If .LeftId <> NodeId Then Return 0
                Dim As LongInt FormalId = ParameterApiCanonical(.SymbolId)
                If FormalId < 1 OrElse FormalId > UBound(Modes) Then Return 0
                Return (Modes(FormalId) = 1)
            Case Else
                ' Address formation, writes, assembly and unknown structural
                ' uses cannot establish a value-only parameter contract.
                Return 0
            End Select
        End With
        NodeId = ParentId
    Loop
End Function

' -------------------------------------------------------------------------
' Complete native reference closure
' -------------------------------------------------------------------------

Private Function CollectParameterByVal(ByRef Context As ParameterApiIndex, Flags() As UByte, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt Bound = UBound(ContractSymbols), Variables(), References(), Reads()
    Dim As UByte UnsafeUses(), EscapedProcedures(), Modes()
    ReDim Variables(0 To Bound): ReDim References(0 To Bound): ReDim Reads(0 To Bound)
    ReDim UnsafeUses(0 To Bound): ReDim EscapedProcedures(0 To Bound)
    ReDim Modes(0 To Bound): ReDim Flags(0 To Bound)
    For Slot As LongInt = 0 To ContractParameterCount - 1
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "ByVal formal work budget exceeded": Return 0
        With ContractParameters(Slot)
            Dim As LongInt FormalId = ParameterApiCanonical(.SymbolId)
            If FormalId < 1 OrElse FormalId > Bound Then FailureText = "ByVal formal identity is unavailable": Return 0
            If .ModeText = "byval" Then Modes(FormalId) = 1
        End With
    Next Slot
    For ParameterId As LongInt = 1 To Bound
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "ByVal parameter work budget exceeded": Return 0
        Dim As LongInt Slot = Context.Slots(ParameterId), ProcedureId = Context.Owners(ParameterId)
        If Slot = 0 OrElse ParameterByValProcedure(ProcedureId) = 0 Then Continue For
        With ContractParameters(Slot - 1)
            If .ModeText <> "byref" OrElse .VariableId = 0 OrElse .DescriptorRank <> 0 Then Continue For
            If .VariableId < 1 OrElse .VariableId > Bound Then FailureText = "ByVal body variable is unavailable": Return 0
            If ParameterByValScalar(.VariableId) = 0 Then Continue For
            ' A compound store can lower to a self-modifying BOP with no
            ' separate ASSIGN node. The parser's explicit write observation
            ' survives that transformation and also covers FOR updates.
            Dim As String WriteFlag = Schema27Value(Schema27Find("K", "symbol", _
                LTrim(Str(.VariableId)), "direct-source-write"), 4)
            If WriteFlag <> "0" AndAlso WriteFlag <> "1" Then
                FailureText = "ByVal body variable lacks its write observation": Return 0
            End If
            If WriteFlag = "1" Then Continue For
            If Variables(.VariableId) Then FailureText = "ByVal body variable has repeated formals": Return 0
            Variables(.VariableId) = ParameterId
        End With
    Next ParameterId
    Dim As LongInt RowIndex = Schema27First("B")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "ByVal binding budget exceeded": Return 0
        If Schema27Value(RowIndex, 2) = "reference" Then
            Dim As LongInt SymbolId = ParameterApiCanonical(Schema27Number(RowIndex, 1))
            If SymbolId > 0 AndAlso SymbolId <= Bound Then
                If Variables(SymbolId) > 0 Then References(Variables(SymbolId)) += 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("MR")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "ByVal macro reference budget exceeded": Return 0
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(Schema27Value(RowIndex, 4), 10) = "reference-" Then
            Dim As LongInt SymbolId = ParameterApiCanonical(Schema27Number(RowIndex, 2))
            If SymbolId > 0 AndAlso SymbolId <= Bound Then
                If Variables(SymbolId) > 0 Then References(Variables(SymbolId)) += 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("N")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "ByVal native use budget exceeded": Return 0
        Dim As LongInt NodeId = Schema27Number(RowIndex, 1)
        With ContractNodes(NodeId)
            Dim As LongInt SymbolId = .SymbolId
            If SymbolId > 0 AndAlso SymbolId <= Bound Then
                If ContractSymbols(SymbolId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC AndAlso _
                   .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then EscapedProcedures(SymbolId) = 1
                Dim As LongInt ParameterId = Variables(SymbolId)
                If ParameterId > 0 Then
                    Reads(ParameterId) += 1
                    If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse _
                       ParameterByValRead(NodeId, SymbolId, Context.Owners(ParameterId), Modes(), WorkLeft) = 0 Then _
                        UnsafeUses(ParameterId) = 1
                End If
            End If
        End With
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For ParameterId As LongInt = 1 To Bound
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "ByVal closure budget exceeded": Return 0
        If Context.Slots(ParameterId) = 0 Then Continue For
        If Variables(ContractParameters(Context.Slots(ParameterId) - 1).VariableId) <> ParameterId Then Continue For
        If UnsafeUses(ParameterId) = 0 AndAlso EscapedProcedures(Context.Owners(ParameterId)) = 0 AndAlso _
           Reads(ParameterId) = References(ParameterId) Then Flags(ParameterId) = 1
    Next ParameterId
    Return -1
End Function

' -------------------------------------------------------------------------
' Atomic advice publication
' -------------------------------------------------------------------------

Sub RunParameterByValChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled("FBL-API-026", "api") = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: ByVal policy requires complete compiler interfaces for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "lowered-ast"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "direct-source-writes"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "for-counter-writes"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "macro-reference-origins"), 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: ByVal policy requires complete native references for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As ParameterApiIndex Context
    Dim As LongInt WorkLeft = FormalSpanWorkBudget(), PendingCount
    Dim As String FailureText
    Dim As UByte Flags()
    If IndexParameterApis(Context, 0, WorkLeft, FailureText) = 0 OrElse _
       CollectParameterByVal(Context, Flags(), WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As FormalSpanFinding Pending()
    Dim As String Rules(), Messages(), SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    ReDim Pending(0 To 31): ReDim Rules(0 To 31): ReDim Messages(0 To 31)
    For ParameterId As LongInt = 1 To UBound(Flags)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "ByVal finding budget exceeded": Exit For
        If Flags(ParameterId) = 0 Then Continue For
        Dim As LongInt Slot = Context.Slots(ParameterId)
        Dim As String MessageText = "Scalar ByRef parameter `" + ParameterApiName(ParameterId, ContractParameters(Slot - 1).Ordinal) + _
            "` has only observed value reads; consider ByVal to express input intent. Review callers before changing the interface."
        If ParameterApiStage(RootPath, Context, ParameterId, Context.Owners(ParameterId), "FBL-API-026", _
           MessageText, Pending(), Rules(), Messages(), PendingCount, WorkLeft, FailureText) = 0 Then Exit For
    Next ParameterId
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        If PlanFindingPublication(Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
           Rules(Slot), Messages(Slot)) = 0 Then Exit For
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: ByVal publication budget exceeded for " + RootPath: Exit Sub
    For Slot As LongInt = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            Rules(Slot), Messages(Slot), "api"
    Next Slot
End Sub

#EndIf
' end of fb_linter_parameter_byval_rules.bi
