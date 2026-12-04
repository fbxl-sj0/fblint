' Project: fb-linter instance receiver policies
' File: fb_linter_receiver_policy.bi
' Purpose: Review receiver use at original compiler-owned method definitions.
' Responsibilities: Exact receiver proof, definition sites and atomic findings.
' This file intentionally does NOT parse headers or rewrite an interface to STATIC.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_RECEIVER_POLICY_BI
#Define FB_LINTER_RECEIVER_POLICY_BI

Const RECEIVER_POLICY_WORK_LIMIT As LongInt = 8000000

Function ReceiverPolicyEligible(ByVal ProcedureId As LongInt) As Integer
    With ContractSymbols(ProcedureId)
        If .OriginText <> "source" OrElse .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
           (.ProcedureKind <> "sub" AndAlso .ProcedureKind <> "function") Then Return 0
        If (.ProcedureAttributes And FBLINT_SEMANTIC_PROC_ATTRIB_METHOD) = 0 OrElse _
           (.ProcedureAttributes And (FBLINT_SEMANTIC_PROC_ATTRIB_VIRTUAL Or _
                FBLINT_SEMANTIC_PROC_ATTRIB_ABSTRACT Or CONTRACT_PROC_ATTRIB_NAKED)) <> 0 OrElse _
           .OverrideId <> 0 OrElse .VirtualSlot <> 0 OrElse .BodyHasOpaqueCode Then Return 0
        If Options.MethodStaticCheckEmpty = 0 AndAlso .BodyHasOperations = 0 Then Return 0
    End With
    Return -1
End Function

Function ReceiverPolicyIdentity(ByVal ProcedureId As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt ParameterId = ContractSymbols(ProcedureId).ReceiverParameterId
    Dim As LongInt VariableId = ContractSymbols(ProcedureId).ReceiverVariableId
    If ParameterId < 1 OrElse VariableId < 1 OrElse ParameterId > UBound(ContractSymbols) OrElse _
       VariableId > UBound(ContractSymbols) Then
        FailureText = "method receiver identities are unavailable": Return 0
    End If
    If ContractSymbols(ParameterId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM OrElse _
       ContractSymbols(VariableId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
       ContractSymbols(ParameterId).OwnerId <> ProcedureId OrElse _
       ContractSymbols(VariableId).OwnerId <> ProcedureId OrElse _
       (ContractSymbols(ParameterId).Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM) = 0 Then
        FailureText = "method receiver ownership is inconsistent": Return 0
    End If
    Return -1
End Function

' -------------------------------------------------------------------------
' Statement-owned name bindings are sites, not header-line approximations
' -------------------------------------------------------------------------

Sub RunReceiverPolicyChecks(ByRef RootPath As String)
    If (Options.Profile <> "style" AndAlso SelectedRuleCount = 0) OrElse _
       RuleIsEnabled("FBL-METH-002", "method") = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        If Options.RequireSemantic OrElse SelectedRuleCount > 0 Then _
            RecordAnalysisFailure "fb-linter: receiver policy requires complete compiler identities for " + RootPath
        Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "procedure-typing-inputs"), 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: original method definition receipts are unavailable for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = RECEIVER_POLICY_WORK_LIMIT, ByteCount
    Dim As String FailureText, SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount, PendingCount
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As LongInt Aliases(Any), NameBindings(Any), Definitions(Any)
    ReDim Aliases(0 To UBound(ContractSymbols))
    ReDim NameBindings(0 To UBound(ContractSymbols))
    ReDim Definitions(0 To UBound(ContractSymbols))
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "receiver alias budget exceeded": Exit Do
        If Schema27Value(RowIndex, 5) = "canonical-symbol" Then _
            Aliases(Schema27Number(RowIndex, 2)) = Schema27Number(RowIndex, 4)
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As LongInt BindingOrdinal
    RowIndex = Schema27First("B")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: BindingOrdinal += 1
        If WorkLeft < 0 Then FailureText = "receiver binding budget exceeded": Exit Do
        If Schema27Value(RowIndex, 2) = "declaration" Then
            Dim As LongInt StatementRow = Schema27Find("ST", _
                Schema27Value(Schema27Find("OWN", "binding", LTrim(Str(BindingOrdinal))), 3))
            Dim As LongInt TypingRow = Schema27Alias(Schema27Key("procedure-typing", Schema27Value(StatementRow, 1)))
            If TypingRow > 0 Then
                Dim As SemanticProcedureTyping Header
                If SemanticProcedureTypingDecode(TypingRow, Header) = 0 Then
                    FailureText = "receiver definition receipt is inconsistent": Exit Do
                End If
                If Header.RoleText = "definition" Then
                    Dim As LongInt ProcedureId = NamedFormalCanonicalId(Schema27Number(TypingRow, 2), Aliases(), WorkLeft)
                    Dim As LongInt BindingId = NamedFormalCanonicalId(Schema27Number(RowIndex, 1), Aliases(), WorkLeft)
                    If ProcedureId > 0 AndAlso ProcedureId = BindingId Then
                        If NameBindings(ProcedureId) > 0 Then
                            FailureText = "method definition has multiple name bindings": Exit Do
                        End If
                        NameBindings(ProcedureId) = BindingOrdinal
                    End If
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As FormalSpanFinding Pending(Any)
    Dim As String Messages(Any)
    ReDim Pending(0 To 31): ReDim Messages(0 To 31)
    RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "receiver definition budget exceeded": Exit Do
        If Left(Schema27Value(RowIndex, 3), Len(PROCEDURE_TYPING_PREFIX)) = PROCEDURE_TYPING_PREFIX Then
            Dim As SemanticProcedureTyping Header
            If SemanticProcedureTypingDecode(RowIndex, Header) = 0 Then
                FailureText = "original receiver header is inconsistent": Exit Do
            End If
            If Header.RoleText = "definition" Then
                Dim As LongInt ProcedureId = NamedFormalCanonicalId(Schema27Number(RowIndex, 2), Aliases(), WorkLeft)
                If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then
                    FailureText = "receiver procedure identity is unavailable": Exit Do
                End If
                Definitions(ProcedureId) += 1
                If Definitions(ProcedureId) > 1 Then FailureText = "method has multiple definition receipts": Exit Do
                With ContractSymbols(ProcedureId)
                    ' A definition header alone does not establish complete
                    ' body coverage. Missing P storage must not silently turn
                    ' a method into an empty-body exemption or a no-use proof.
                    If .OriginText = "source" AndAlso _
                       (.ProcedureKind = "sub" OrElse .ProcedureKind = "function") AndAlso _
                       (.ProcedureAttributes And FBLINT_SEMANTIC_PROC_ATTRIB_METHOD) <> 0 AndAlso _
                       (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC) = 0 AndAlso _
                       Len(.BodySourcePath) = 0 Then
                        FailureText = "method definition body receipt is unavailable": Exit Do
                    End If
                End With
                If ReceiverPolicyEligible(ProcedureId) AndAlso _
                   (Options.AvoidBreakingExportedApi = 0 OrElse Header.Exported = 0) Then
                    ' STATIC methods have no hidden instance slot. Receiver
                    ' absence on an instance method is missing evidence, not use.
                    If (ContractSymbols(ProcedureId).Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC) <> 0 Then GoTo ReceiverNextRow
                    If ReceiverPolicyIdentity(ProcedureId, FailureText) = 0 Then Exit Do
                    Dim As LongInt ParameterId = ContractSymbols(ProcedureId).ReceiverParameterId
                    Dim As LongInt VariableId = ContractSymbols(ProcedureId).ReceiverVariableId
                    If ContractSymbols(ParameterId).HasBindingReference OrElse ContractSymbols(ParameterId).HasAstValueReference OrElse _
                       ContractSymbols(VariableId).HasBindingReference OrElse ContractSymbols(VariableId).HasAstValueReference Then GoTo ReceiverNextRow
                    If PendingCount >= FBLINT_MAX_SEMANTIC_SYMBOL_TYPES Then FailureText = "receiver finding count exceeded": Exit Do
                    If PendingCount > UBound(Pending) Then
                        ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2)
                        ReDim Preserve Messages(0 To UBound(Pending))
                    End If
                    Dim As String ProcedureName = ContractSymbols(ProcedureId).NameText
                    Pending(PendingCount).NameText = UCase(ProcedureName)
                    Dim As LongInt LocationRow, OriginRow
                    If NameBindings(ProcedureId) > 0 Then
                        Dim As String BindingText = LTrim(Str(NameBindings(ProcedureId)))
                        LocationRow = Schema27Find("LOC", "binding", BindingText, "range")
                        OriginRow = Schema27Find("MR", "binding", BindingText, "name")
                    Else
                        OriginRow = Schema27Find("MR", "statement", Schema27Value(Header.StatementRow, 1), "start")
                    End If
                    If OriginRow > 0 Then
                        If DeniedApiMacroSite(Schema27Number(OriginRow, 3), LocationRow, _
                           Pending(PendingCount).NameText, WorkLeft, FailureText) = 0 Then Exit Do
                    End If
                    If LocationRow = 0 Then FailureText = "method definition name or expansion site is unavailable": Exit Do
                    If DeniedNameAtLocation(LocationRow, PendingCount, Pending(), SourceBytes(), VerifiedFiles(), _
                       FileCount, WorkLeft, FailureText) = 0 Then Exit Do
                    Messages(PendingCount) = "Compiler bindings and typed AST show no use of " + ProcedureName + _
                        "'s exact receiver; consider whether STATIC is appropriate without changing an established ABI or public interface."
                    If OriginRow > 0 Then Messages(PendingCount) += " Anchored to the introducing macro invocation."
                    PendingCount += 1
                End If
            End If
        End If
ReceiverNextRow:
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount > 0 Then
        If PendingCount > WorkLeft \ (CLngInt(FindingCount) + PendingCount) Then
            RecordAnalysisFailure "fb-linter: receiver publication budget exceeded for " + RootPath: Exit Sub
        End If
    End If
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    Dim As String RuleId = "FBL-METH-002", CategoryText = "method"
    For Slot As Integer = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            RuleId, Messages(Slot), CategoryText
    Next Slot
End Sub

#EndIf
' end of fb_linter_receiver_policy.bi
