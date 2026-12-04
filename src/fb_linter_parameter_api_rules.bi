' Project: fb-linter
' File: fb_linter_parameter_api_rules.bi
' Purpose: Apply API policies to compiler-resolved procedure interfaces.
' Responsibilities: Adjacent slots, read-only aliases and Any Ptr interfaces.
' This file intentionally does NOT parse signatures or infer default values.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_PARAMETER_API_RULES_BI
#Define FB_LINTER_PARAMETER_API_RULES_BI

#Include Once "fb_linter_parameter_api_index.bi"
#Include Once "fb_linter_parameter_api_reads.bi"

Private Function ParameterApiStage(ByRef RootPath As String, ByRef Context As ParameterApiIndex, _
    ByVal SymbolId As LongInt, ByVal ProcedureId As LongInt, ByRef RuleId As String, ByRef MessageText As String, _
    Pending() As FormalSpanFinding, Rules() As String, Messages() As String, ByRef PendingCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    WorkLeft -= Len(MessageText) + 1
    If WorkLeft < 0 Then FailureText = "API finding storage exceeds work budget": Return 0
    If PendingCount > UBound(Pending) Then
        Dim As LongInt Capacity = (UBound(Pending) + 1) * 2
        ReDim Preserve Pending(0 To Capacity - 1)
        ReDim Preserve Rules(0 To Capacity - 1): ReDim Preserve Messages(0 To Capacity - 1)
    End If
    If ParameterApiSite(RootPath, Context, SymbolId, ProcedureId, Pending(PendingCount), FailureText) = 0 Then Return 0
    Rules(PendingCount) = RuleId: Messages(PendingCount) = MessageText
    If Pending(PendingCount).LineNumber = 0 Then Messages(PendingCount) += " Expanded declaration has no physical reporting range."
    PendingCount += 1
    Return -1
End Function

Private Function ParameterApiOrdinalStem(ByRef NameText As String) As String
    Dim As String NormalizedName = LCase(Trim(NameText))
    If Left(NormalizedName, 9) = "argument " Then Return "argument"

    Dim As Integer LastCharacter = Len(NormalizedName)
    While LastCharacter > 0
        Dim As Integer CharacterValue = Asc(NormalizedName, LastCharacter)
        If CharacterValue >= 48 AndAlso CharacterValue <= 57 Then
            LastCharacter -= 1
        ElseIf CharacterValue = 95 AndAlso LastCharacter < Len(NormalizedName) Then
            LastCharacter -= 1
        Else
            Exit While
        End If
    Wend
    If LastCharacter > 0 AndAlso LastCharacter < Len(NormalizedName) Then _
        Return Left(NormalizedName, LastCharacter)
    Return ""
End Function

Private Function ParameterApiGenericName(ByRef NameText As String) As Integer
    Dim As String NormalizedName = LCase(Trim(NameText))
    Dim As String OrdinalName = ParameterApiOrdinalStem(NormalizedName)
    If Len(OrdinalName) Then NormalizedName = OrdinalName
    Select Case NormalizedName
    Case "a", "b", "arg", "argument", "data", "first", "item", _
        "one", "param", "parameter", "second", "thing", "two", "value"
        Return -1
    End Select
    Return 0
End Function

Private Function ParameterApiPairNeedsReview( _
    ByRef FirstName As String, ByRef SecondName As String _
) As Integer
    Dim As String FirstNormalized = LCase(Trim(FirstName))
    Dim As String SecondNormalized = LCase(Trim(SecondName))
    If FirstNormalized = SecondNormalized Then Return -1

    Dim As String FirstOrdinalStem = ParameterApiOrdinalStem(FirstNormalized)
    If Len(FirstOrdinalStem) AndAlso _
        FirstOrdinalStem = ParameterApiOrdinalStem(SecondNormalized) Then _
        Return -1

    If ParameterApiGenericName(FirstNormalized) AndAlso _
        ParameterApiGenericName(SecondNormalized) Then Return -1
    Return 0
End Function

#Include Once "fb_linter_parameter_api_swappable.bi"

Sub RunParameterApiChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SemanticParameterApiRulesEnabled() = 0 Then Exit Sub
    Dim As Integer CheckAdjacent = RuleIsEnabled("FBL-API-001", "api")
    Dim As Integer CheckReadOnly = SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-API-003", "api")
    Dim As Integer CheckPointers = SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-API-006", "api")
    If CheckAdjacent = 0 AndAlso CheckReadOnly = 0 AndAlso CheckPointers = 0 Then Exit Sub
    Dim As String FailureText
    If CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        FailureText = "API policies require complete compiler interfaces"
    Else
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            If CheckReadOnly AndAlso Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "lowered-ast"), 3) <> "available" Then
                FailureText = "API read-only body observations are unavailable": Exit For
            End If
            If CheckReadOnly Then
                Dim As String Required(0 To 6) = {"macro-reference-origins", "selected-call-argument-inputs", _
                    "formal-passing-modes", "direct-source-writes", "procedure-typing-inputs", _
                    "procedure-callback-inputs", "procedure-object-symbol-observations"}
                For Index As Integer = 0 To UBound(Required)
                    If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), Required(Index)), 3) <> "available" Then
                        FailureText = "API read-only needs " + Required(Index): Exit For
                    End If
                Next Index
                If Len(FailureText) Then Exit For
            End If
        Next ModuleOrdinal
    End If
    If Len(FailureText) Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As ParameterApiIndex Context
    Dim As LongInt WorkLeft = FormalSpanWorkBudget(), PendingCount
    If IndexParameterApis(Context, 0, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As UByte ReadOnlyFlags()
    If CheckReadOnly Then
        If CollectParameterApiReads(Context, ReadOnlyFlags(), WorkLeft, FailureText) = 0 Then
            RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
        End If
    End If
    Dim As FormalSpanFinding Pending()
    Dim As String Rules(), Messages()
    ReDim Pending(0 To 31): ReDim Rules(0 To 31): ReDim Messages(0 To 31)
    If CheckAdjacent Then
        If RunEasilySwappableParameterChecks(RootPath, Context, Pending(), Rules(), _
           Messages(), PendingCount, WorkLeft, FailureText) = 0 Then
            RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
        End If
    End If
    For ParameterId As LongInt = 1 To UBound(Context.Slots)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "API parameter work budget exceeded": Exit For
        Dim As LongInt Slot = Context.Slots(ParameterId), ProcedureId = Context.Owners(ParameterId)
        If Slot = 0 Then Continue For
        With ContractParameters(Slot - 1)
            If .ModeText = "vararg" Then Continue For
            Dim As String NameText = ParameterApiName(ParameterId, .Ordinal), MessageText
            Dim As Integer OrdinaryRoutine = Schema20Choice(ContractSymbols(ProcedureId).ProcedureKind, "|sub|function|")
            If CheckReadOnly AndAlso OrdinaryRoutine AndAlso .ModeText = "byref" AndAlso .VariableId > 0 Then
                If ReadOnlyFlags(ParameterId) Then
                    Dim As String QualifierAdvice = "`As Const`"
                    If (ContractSymbols(.VariableId).DataTypeId And FBLINT_SEMANTIC_FBC_DATATYPE_POINTER_MASK) <> 0 Then _
                        QualifierAdvice = "`Const` before the outermost `Ptr`"
                    MessageText = "Private ByRef parameter `" + NameText + _
                        "` has only compiler-confirmed const-correct reads; " + QualifierAdvice + _
                        " would prevent accidental writes to the referenced value. Pointee storage retains its own qualifiers."
                    If ParameterApiStage(RootPath, Context, ParameterId, ProcedureId, "FBL-API-003", MessageText, _
                        Pending(), Rules(), Messages(), PendingCount, WorkLeft, FailureText) = 0 Then Exit For
                End If
            End If
        End With
    Next ParameterId
    If CheckPointers AndAlso Len(FailureText) = 0 Then
        For ProcedureId As LongInt = 1 To UBound(ContractSymbols)
            WorkLeft -= 1
            If WorkLeft < 0 Then FailureText = "API pointer-interface work budget exceeded": Exit For
            If ParameterApiProcedure(ProcedureId) = 0 Then Continue For
            Dim As LongInt Count = IIf(ParameterApiAnyPointer(ProcedureId), 1, 0)
            Dim As LongInt Slot = ContractSymbols(ProcedureId).FirstParameter
            Do While Slot > 0
                WorkLeft -= 1
                If WorkLeft < 0 Then FailureText = "API pointer-formal work budget exceeded": Exit Do
                With ContractParameters(Slot - 1)
                    If .ModeText <> "vararg" AndAlso ParameterApiAnyPointer(.SymbolId) Then Count += 1
                    Slot = .NextParameter
                End With
            Loop
            If Len(FailureText) Then Exit For
            If Count > 0 Then
                Dim As String MessageText = "Procedure signature exposes " + LTrim(Str(Count)) + _
                    " untyped pointer interface(s) (`Any Ptr` or its compiler-equivalent `void *`); review whether a concrete pointee type or typed wrapper would reduce unsafe casts. Low-level and ABI uses may be intentional."
                If ParameterApiStage(RootPath, Context, ProcedureId, ProcedureId, "FBL-API-006", MessageText, _
                    Pending(), Rules(), Messages(), PendingCount, WorkLeft, FailureText) = 0 Then Exit For
            End If
        Next ProcedureId
    End If
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If PendingCount > 0 AndAlso Len(FailureText) = 0 Then _
        DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount > 0 Then
        BeginFindingPublicationPlan WorkLeft
        For Slot As LongInt = 0 To PendingCount - 1
            If PlanFindingPublication(Pending(Slot).Path, _
               Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
               Rules(Slot), Messages(Slot)) = 0 Then Exit For
        Next Slot
        If FinishFindingPublicationPlan() = 0 Then
            RecordAnalysisFailure "fb-linter: API finding publication budget exceeded for " + RootPath: Exit Sub
        End If
    End If
    For Slot As LongInt = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, Rules(Slot), Messages(Slot), "api"
    Next Slot
End Sub

#EndIf
' end of fb_linter_parameter_api_rules.bi
