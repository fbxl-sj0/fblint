' Project: fb-linter
' File: fb_linter_declaration_budgets.bi
' Purpose: Apply independent interface and procedure-state size policies.
' Responsibilities: Canonical formal slots, body bindings and bounded ownership.
' This file intentionally does NOT parse signatures, count compiler storage,
' treat argument count as a local count, or change existing policy defaults.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.

#Ifndef FB_LINTER_DECLARATION_BUDGETS_BI
#Define FB_LINTER_DECLARATION_BUDGETS_BI

Const DECLARATION_BUDGET_MAX_WORK As LongInt = 1000000
' FBC symb.bi: main and module-level routines are compiler scaffolding.
Const DECLARATION_BUDGET_SYNTHETIC_ROUTINE As LongInt = &H00003000
' FBC symb.bi: overloaded procedures share a written name, not an identity.
Const DECLARATION_BUDGET_OVERLOADED As LongInt = &H00000001
Const DECLARATION_BUDGET_MAX_PATTERN As Integer = 1024

' -------------------------------------------------------------------------
' Independent policy configuration
' -------------------------------------------------------------------------

Function ValidateIgnoredArgumentNames(ByRef ValueText As String) As String
    Dim As regex_t Pattern
    If Len(ValueText) > DECLARATION_BUDGET_MAX_PATTERN Then
        Print "fb-linter: ignored-argument-names exceeds the 1024-character pattern bound"
        End 2
    End If
    If Len(ValueText) Then
        If regcomp(@Pattern, StrPtr(ValueText), REG_EXTENDED Or REG_ICASE Or REG_NOSUB) <> 0 Then
            Print "fb-linter: ignored-argument-names requires a valid POSIX extended regular expression"
            End 2
        End If
        regfree @Pattern
    End If
    Return ValueText
End Function

Function BudgetIgnoredArgument(ByRef NameText As String, ByRef Pattern As regex_t, _
    ByVal PatternReady As Integer, ByRef WorkLeft As LongInt) As Integer
    If PatternReady = 0 Then Return 0
    ' POSIX requires a valid input address even for a zero-length string.
    ' An explicitly unnamed prototype slot is different from an omitted fact.
    Dim As ZString * 1 EmptyName
    Dim As ZString Ptr NamePointer = StrPtr(NameText)
    If Len(NameText) = 0 Then NamePointer = @EmptyName
    WorkLeft -= (Len(NameText) + 1) * (Len(Options.IgnoredArgumentNames) + 1)
    If WorkLeft < 0 Then Return 0
    Dim As Integer Result = regnexec(@Pattern, NamePointer, Len(NameText), 0, 0, 0)
    If Result = 0 Then Return -1
    If Result <> REG_NOMATCH Then WorkLeft = -1
    Return 0
End Function

' -------------------------------------------------------------------------
' Canonical procedures, arguments and lexical ownership
' -------------------------------------------------------------------------

Function BudgetProcedure(ByVal SymbolId As LongInt) As Integer
    Dim As String NameText = ContractSymbols(SymbolId).NameText
    With ContractSymbols(SymbolId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
           .OriginText = "runtime" OrElse .ProcedureKind = "procedure-pointer" OrElse _
           (.StatusFlags And DECLARATION_BUDGET_SYNTHETIC_ROUTINE) <> 0 Then Return 0
        If .BodyStartLine > 0 OrElse .FirstDeclaration > 0 Then Return -1
        If PolicyNormalizeName(NameText) Then Return -1
        ' Special-member declarations have no identifier binding. Compiler-
        ' generated copy members have compiler origin and are not user APIs.
        Return (.OriginText = "source" AndAlso .OwnerId > 0 AndAlso _
            (.ProcedureKind = "constructor" OrElse .ProcedureKind = "operator" OrElse _
             .ProcedureKind = "destructor"))
    End With
End Function

Function BudgetOwningProcedure(ByVal SymbolId As LongInt, ByRef WorkLeft As LongInt) As LongInt
    Dim As LongInt OwnerId = ContractSymbols(SymbolId).OwnerId
    Do While OwnerId > 0
        WorkLeft -= 1
        If WorkLeft < 0 OrElse OwnerId > UBound(ContractSymbols) Then
            WorkLeft = -1
            Return 0
        End If
        If ContractSymbols(OwnerId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then Return OwnerId
        If ContractSymbols(OwnerId).ClassId <> SYMBOL_POLICY_SCOPE_CLASS Then Return 0
        OwnerId = ContractSymbols(OwnerId).OwnerId
    Loop
    Return 0
End Function

Function BudgetParameterName(ByVal ParameterIndex As LongInt, ByRef NameText As String) As Integer
    Dim As LongInt ParameterId = ContractParameters(ParameterIndex).SymbolId
    Dim As LongInt VariableId = ContractParameters(ParameterIndex).VariableId
    ' G's body-variable identity is authoritative when a prototype and its
    ' implementation spell a formal differently. Otherwise use its B range.
    If VariableId > 0 Then
        NameText = ContractSymbols(VariableId).NameText
        If PolicyNormalizeName(NameText) Then Return -1
    End If
    NameText = ContractSymbols(ParameterId).NameText
    If PolicyNormalizeName(NameText) Then Return -1
    If ContractSymbols(ParameterId).HasDeclaredParameterName Then
        ' The compiler records declaration-name even when it is empty. That
        ' proves an unnamed slot; absence of the property proves no spelling.
        NameText = UCase(ContractSymbols(ParameterId).DeclaredParameterName)
        Return -1
    End If
    Return PolicyWrittenName(ContractSymbols(ParameterId).FirstDeclaration - 1, NameText)
End Function

Sub BudgetFormalCounts(ByVal ProcedureId As LongInt, ByRef FixedCount As LongInt, _
    ByRef FilteredCount As LongInt, ByRef BindingFormalCount As LongInt, ByRef UnknownCount As LongInt, _
    ByRef Pattern As regex_t, ByVal PatternReady As Integer, ByRef WorkLeft As LongInt)
    Dim As LongInt ParameterIndex = ContractSymbols(ProcedureId).FirstParameter - 1
    Dim As String NameText
    Do While ParameterIndex >= 0
        WorkLeft -= 1
        If WorkLeft < 0 OrElse ParameterIndex >= ContractParameterCount Then
            WorkLeft = -1
            Exit Sub
        End If
        With ContractParameters(ParameterIndex)
            If .Ordinal >= 0 AndAlso .ModeText <> "vararg" Then
                FixedCount += 1
                If PatternReady = 0 Then
                    FilteredCount += 1
                    If BudgetParameterName(ParameterIndex, NameText) = 0 OrElse NameText <> "_" Then BindingFormalCount += 1
                ElseIf BudgetParameterName(ParameterIndex, NameText) Then
                    If BudgetIgnoredArgument(NameText, Pattern, PatternReady, WorkLeft) = 0 Then
                        FilteredCount += 1
                        If NameText <> "_" Then BindingFormalCount += 1
                    End If
                Else
                    UnknownCount += 1
                End If
            End If
            ParameterIndex = .NextParameter - 1
        End With
    Loop
End Sub

' -------------------------------------------------------------------------
' Stable locations and evidence-based limits
' -------------------------------------------------------------------------

Function BudgetProcedureName(ByVal ProcedureId As LongInt, ByRef WorkLeft As LongInt) As String
    Dim As String NameText = ContractSymbols(ProcedureId).NameText, SignatureText
    Dim As Integer NeedsSignature = (Len(NameText) = 0 OrElse _
        (ContractSymbols(ProcedureId).ProcedureAttributes And DECLARATION_BUDGET_OVERLOADED) <> 0)
    If Len(NameText) = 0 Then NameText = ContractSymbols(ProcedureId).ProcedureKind
    Dim As LongInt OwnerId = ContractSymbols(ProcedureId).OwnerId
    Do While OwnerId > 0
        WorkLeft -= 1
        If WorkLeft < 0 OrElse OwnerId > UBound(ContractSymbols) Then
            WorkLeft = -1
            Return NameText
        End If
        If Len(ContractSymbols(OwnerId).NameText) Then NameText = ContractSymbols(OwnerId).NameText + "." + NameText
        OwnerId = ContractSymbols(OwnerId).OwnerId
    Loop
    If NeedsSignature = 0 Then Return NameText
    ' Several special-member overloads can share the type anchor. Their
    ' canonical signatures keep distinct findings distinct. G records are
    ' indexed by identity, not retained in caller-argument order.
    Dim As LongInt SlotCount = ContractSymbols(ProcedureId).ExplicitCount
    If SlotCount = 0 Then Return NameText + "()"
    If SlotCount < 0 OrElse SlotCount > WorkLeft Then
        WorkLeft = -1
        Return NameText
    End If
    ReDim As String SlotTypes(0 To SlotCount - 1)
    Dim As LongInt ParameterIndex = ContractSymbols(ProcedureId).FirstParameter - 1
    Do While ParameterIndex >= 0
        WorkLeft -= 1
        If WorkLeft < 0 OrElse ParameterIndex >= ContractParameterCount Then
            WorkLeft = -1
            Exit Do
        End If
        With ContractParameters(ParameterIndex)
            If .Ordinal >= 0 Then
                If .Ordinal >= SlotCount Then
                    WorkLeft = -1
                    Exit Do
                End If
                SlotTypes(.Ordinal) = .ModeText + " " + ContractSymbols(.SymbolId).TypeText
                WorkLeft -= Len(SlotTypes(.Ordinal))
            End If
            ParameterIndex = .NextParameter - 1
        End With
    Loop
    For Ordinal As LongInt = 0 To SlotCount - 1
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        If Len(SignatureText) Then SignatureText += ", "
        SignatureText += SlotTypes(Ordinal)
    Next Ordinal
    Return NameText + "(" + SignatureText + ")"
End Function

Sub BudgetReport(ByRef RootPath As String, ByVal ProcedureId As LongInt, _
    ByRef RuleId As String, ByRef Category As String, ByRef MessageText As String)
    Dim As LongInt DeclarationIndex = ContractSymbols(ProcedureId).FirstDeclaration - 1
    If ContractSymbols(ProcedureId).BodyStartLine > 0 Then
        ContractReportBody RootPath, ProcedureId, RuleId, Category, MessageText
    ElseIf DeclarationIndex >= 0 Then
        ContractReport RootPath, DeclarationIndex, RuleId, Category, MessageText
    Else
        Dim As LongInt OwnerId = ContractSymbols(ProcedureId).OwnerId
        If OwnerId > 0 Then DeclarationIndex = ContractSymbols(OwnerId).FirstDeclaration - 1
        If DeclarationIndex >= 0 Then
            MessageText += " Anchored to the declaring type; no member identifier range was supplied."
            ContractReport RootPath, DeclarationIndex, RuleId, Category, MessageText
        Else
            MessageText += " The compiler supplied no physical declaration range."
            ContractReportAt RootPath, RootPath, 0, 0, RuleId, Category, MessageText
        End If
    End If
End Sub

Sub BudgetCheckLimit(ByRef RootPath As String, ByVal ProcedureId As LongInt, _
    ByVal KnownCount As LongInt, ByVal UnknownCount As LongInt, ByVal Limit As Integer, _
    ByRef RuleId As String, ByRef Category As String, ByRef CountKind As String, ByRef ProcedureName As String)
    Dim As String MessageText
    If KnownCount > Limit Then
        MessageText = "procedure `" + ProcedureName + "` has "
        If UnknownCount > 0 Then MessageText += "at least "
        MessageText += LTrim(Str(KnownCount)) + " " + CountKind + "; configured limit is " + LTrim(Str(Limit)) + "."
        BudgetReport RootPath, ProcedureId, RuleId, Category, MessageText
    ElseIf KnownCount + UnknownCount > Limit Then
        ' Macro-only prototype names are sometimes absent from T and B. A
        ' missing name is not proof that it matches the ignored-name policy.
        RecordAnalysisFailure "fb-linter: " + RuleId + " cannot decide the ignored-argument budget for `" + _
            ProcedureName + "` in " + RootPath + "; compiler omitted " + LTrim(Str(UnknownCount)) + " formal names"
    End If
End Sub

' -------------------------------------------------------------------------
' One accepted root, independent argument and state policies
' -------------------------------------------------------------------------

Sub BudgetCountLocals(LocalCounts() As LongInt, BindingCounts() As LongInt, _
    ByVal CheckBindings As Integer, ByRef WorkLeft As LongInt)
    Dim As Integer BodyLocal
    Dim As LongInt ProcedureId
    Dim As String NameText
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        With ContractSymbols(SymbolId)
            BodyLocal = (.ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_CONST OrElse PolicyOrdinaryVariable(SymbolId))
            If BodyLocal = 0 Then
                If CheckBindings = 0 Then Continue For
                ' Pylint's function namespace also contains locally declared
                ' type names. They are not Ruff-style assignment bindings.
                Select Case .ClassId
                Case FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT, FBLINT_SEMANTIC_SYMBOL_CLASS_CLASS, _
                     FBLINT_SEMANTIC_SYMBOL_CLASS_ENUM, CONTRACT_SYMBOL_TYPEDEF
                Case Else
                    Continue For
                End Select
            End If
            If .OriginText = "runtime" Then Continue For
            If .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso _
               .FirstDeclaration = 0 AndAlso .DeclarationRootId = 0 Then Continue For
            NameText = .NameText
            If PolicyNormalizeName(NameText) = 0 Then Continue For
        End With
        ProcedureId = BudgetOwningProcedure(SymbolId, WorkLeft)
        If ProcedureId = 0 OrElse BudgetProcedure(ProcedureId) = 0 OrElse _
           ContractSymbols(ProcedureId).BodyStartLine = 0 Then Continue For
        If BodyLocal Then LocalCounts(ProcedureId) += 1
        ' Pylint exempts the exact discard binding, not every underscore-
        ' prefixed local. Ruff's body-local policy counts it normally.
        If NameText <> "_" Then BindingCounts(ProcedureId) += 1
    Next SymbolId
End Sub

Sub RunDeclarationBudgetChecks(ByRef RootPath As String)
    If SemanticDeclarationBudgetRulesEnabled() = 0 OrElse FblintCompilerIsAuthoritative() = 0 Then Exit Sub
    If FblintSemanticSchemaHasMetadata(FblintSemanticSchemaVersion) = 0 Then
        If SelectedRuleCount > 0 AndAlso (RuleIsEnabled("FBL-API-017", "api") OrElse _
            RuleIsEnabled("FBL-API-018", "api") OrElse RuleIsEnabled("FBL-DESIGN-007", "design")) Then _
            RecordAnalysisFailure "fb-linter: declaration budgets require semantic model 20 for " + RootPath
        Exit Sub
    End If
    If ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: declaration budget identities unavailable for " + RootPath
        Exit Sub
    End If

    Dim As Integer CheckFixed = RuleIsEnabled("FBL-API-004", "api")
    Dim As Integer CheckPositional = RuleIsEnabled("FBL-API-017", "api")
    Dim As Integer CheckArguments = RuleIsEnabled("FBL-API-018", "api")
    Dim As Integer CheckLocals = RuleIsEnabled("FBL-DESIGN-001", "design")
    Dim As Integer CheckBindings = RuleIsEnabled("FBL-DESIGN-007", "design")
    Dim As LongInt WorkLeft = DECLARATION_BUDGET_MAX_WORK
    Dim As regex_t Pattern
    Dim As Integer PatternReady
    If (CheckPositional OrElse CheckArguments OrElse CheckBindings) AndAlso Len(Options.IgnoredArgumentNames) Then
        If regcomp(@Pattern, StrPtr(Options.IgnoredArgumentNames), REG_EXTENDED Or REG_ICASE Or REG_NOSUB) <> 0 Then
            RecordAnalysisFailure "fb-linter: could not compile ignored-argument-names for " + RootPath
            Exit Sub
        End If
        PatternReady = -1
    End If

    ReDim As LongInt LocalCounts(0 To UBound(ContractSymbols))
    ReDim As LongInt BindingCounts(0 To UBound(ContractSymbols))
    Dim As LongInt FixedCount, FilteredCount, BindingFormalCount, UnknownCount
    Dim As String ProcedureName
    If CheckLocals OrElse CheckBindings Then
        BudgetCountLocals LocalCounts(), BindingCounts(), CheckBindings, WorkLeft
    End If

    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        If BudgetProcedure(SymbolId) = 0 Then Continue For
        FixedCount = 0: FilteredCount = 0: BindingFormalCount = 0: UnknownCount = 0
        If CheckFixed OrElse CheckPositional OrElse CheckArguments OrElse _
           (CheckBindings AndAlso ContractSymbols(SymbolId).BodyStartLine > 0) Then _
            BudgetFormalCounts SymbolId, FixedCount, FilteredCount, BindingFormalCount, UnknownCount, Pattern, PatternReady, WorkLeft
        If WorkLeft < 0 Then Exit For
        ProcedureName = BudgetProcedureName(SymbolId, WorkLeft)
        If WorkLeft < 0 Then Exit For
        If PolicyForeign(SymbolId) = 0 AndAlso ContractSymbols(SymbolId).OverrideId = 0 Then
            If CheckFixed Then BudgetCheckLimit RootPath, SymbolId, FixedCount, 0, _
                Options.MaxProcedureParameters, "FBL-API-004", "api", "caller-supplied fixed parameters", ProcedureName
            If CheckPositional Then BudgetCheckLimit RootPath, SymbolId, FilteredCount, UnknownCount, _
                Options.MaxPositionalArguments, "FBL-API-017", "api", "non-ignored positional parameters", ProcedureName
            If CheckArguments Then BudgetCheckLimit RootPath, SymbolId, FilteredCount, UnknownCount, _
                Options.MaxArguments, "FBL-API-018", "api", "non-ignored formal parameters", ProcedureName
        End If
        If ContractSymbols(SymbolId).BodyStartLine > 0 Then
            If CheckLocals Then BudgetCheckLimit RootPath, SymbolId, LocalCounts(SymbolId), 0, _
                Options.MaxProcedureLocals, "FBL-DESIGN-001", "design", "body-local variables and constants", ProcedureName
            If CheckBindings Then BudgetCheckLimit RootPath, SymbolId, BindingCounts(SymbolId) + BindingFormalCount, UnknownCount, _
                Options.MaxProcedureBindings, "FBL-DESIGN-007", "design", "formal and body-local bindings", ProcedureName
        End If
    Next SymbolId
    If PatternReady Then regfree @Pattern
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: declaration budgets exceeded their work/ownership bound for " + RootPath
End Sub

#Endif
' end of fb_linter_declaration_budgets.bi
