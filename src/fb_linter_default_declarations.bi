' Project: fb-linter compiler-owned API policies
' File: fb_linter_default_declarations.bi
' Purpose: Review written default restrictions and defaults on virtual methods.
' Responsibilities: Original initializer ownership, fresh anchors and atomic publication.
' This file intentionally does NOT parse signatures, diagnose omitted calls or rewrite APIs.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_DEFAULT_DECLARATIONS_BI
#Define FB_LINTER_DEFAULT_DECLARATIONS_BI

Const DEFAULT_DECLARATION_WORK_LIMIT As LongInt = 8000000
Const DEFAULT_DECLARATION_SYMBOL_LIMIT As LongInt = 250000

' -------------------------------------------------------------------------
' Original defaults, before prototype/body merging
' -------------------------------------------------------------------------

Sub RunDefaultDeclarationChecks(ByRef RootPath As String)
    Dim As Integer CheckDeclared = (SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-DESIGN-012", "design"))
    Dim As Integer CheckVirtual = ((Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso _
        RuleIsEnabled("FBL-API-013", "api"))
    If (CheckDeclared = 0 AndAlso CheckVirtual = 0) OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
            RecordAnalysisFailure "fb-linter: default declarations require complete compiler contracts for " + RootPath
        Exit Sub
    End If
    If UBound(ContractSymbols) > DEFAULT_DECLARATION_SYMBOL_LIMIT Then
        RecordAnalysisFailure "fb-linter: default declaration identity limit exceeded for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "formal-parameter-spans"), 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: original formal declarations are unavailable for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = DEFAULT_DECLARATION_WORK_LIMIT, ByteCount
    Dim As LongInt Aliases(Any)
    Dim As Integer Defaults(Any), CanonicalDefaults(Any)
    Dim As String FailureText
    ReDim Aliases(0 To UBound(ContractSymbols))
    ReDim Defaults(0 To UBound(ContractSymbols)): ReDim CanonicalDefaults(0 To UBound(ContractSymbols))
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "default declaration relationship budget exceeded": Exit Do
        If Schema27Value(RowIndex, 5) = "canonical-symbol" Then
            Dim As LongInt OriginalId = Schema27Number(RowIndex, 2), CanonicalId = Schema27Number(RowIndex, 4)
            If OriginalId < 1 OrElse OriginalId > UBound(Aliases) OrElse _
               CanonicalId < 1 OrElse CanonicalId > UBound(Aliases) Then
                FailureText = "default declaration canonical identity is unavailable": Exit Do
            End If
            Aliases(OriginalId) = CanonicalId
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "original default initializer budget exceeded": Exit Do
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso _
           Schema27Value(RowIndex, 5) = "default-initializer" Then
            Dim As LongInt SymbolId = Schema27Number(RowIndex, 2)
            If SymbolId < 1 OrElse SymbolId > UBound(Defaults) Then
                FailureText = "original default identity is unavailable": Exit Do
            End If
            Dim As String IdentityText = Schema27Value(RowIndex, 2)
            Dim As String SpanKind = Schema27Value(Schema27Find("K", "symbol", IdentityText, "formal-span-kind"), 4)
            ' Only the parameter parser emits formal-span-kind. Runtime and
            ' synthesized signatures have defaults too, but no written formal.
            If Schema20Choice(SpanKind, "|physical|generated|") Then
                If Schema27Number(Schema27Find("S", IdentityText), 3) <> FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM Then
                    FailureText = "original default does not belong to a parameter": Exit Do
                End If
                ' S class 4 is the compiler's parameter class. Keep the raw
                ' identity: a body-only default may be discarded by canonical
                ' merging while its original initializer still proves writing.
                Defaults(SymbolId) = -1
                Dim As LongInt CanonicalId = DeniedApiCanonical(SymbolId, Aliases(), WorkLeft)
                If CanonicalId < 1 OrElse CanonicalId > UBound(CanonicalDefaults) OrElse WorkLeft < 0 Then
                    FailureText = "default initializer canonical ownership is invalid": Exit Do
                End If
                CanonicalDefaults(CanonicalId) = -1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' A retained optional written formal must have a retained initializer.
    ' Missing ownership is a transport failure, not evidence of a clean API.
    For ParameterIndex As LongInt = 0 To ContractParameterCount - 1
        If Len(FailureText) Then Exit For
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "default signature coverage budget exceeded": Exit For
        With ContractParameters(ParameterIndex)
            If .OptionalFlag AndAlso .Ordinal >= 0 Then
                Dim As String IdentityText = LTrim(Str(.SymbolId))
                If Len(Schema27Value(Schema27Find("K", "symbol", IdentityText, "formal-span-kind"), 4)) AndAlso _
                   CanonicalDefaults(.SymbolId) = 0 Then
                    FailureText = "optional written formal lacks its original initializer": Exit For
                End If
            End If
        End With
    Next ParameterIndex
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub

' -------------------------------------------------------------------------
' Verified physical names and honest generated anchors
' -------------------------------------------------------------------------

    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount, PendingCount
    Dim As FormalSpanFinding Pending(Any)
    Dim As String Messages(Any), Rules(Any)
    ReDim Pending(0 To UBound(Defaults) * 2 + 1)
    ReDim Messages(0 To UBound(Pending)): ReDim Rules(0 To UBound(Pending))
    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    For SymbolId As LongInt = 1 To UBound(Defaults)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "default declaration source budget exceeded": Exit For
        If Defaults(SymbolId) = 0 Then Continue For
        Dim As LongInt CanonicalId = DeniedApiCanonical(SymbolId, Aliases(), WorkLeft)
        If CanonicalId < 1 OrElse CanonicalId > UBound(ContractSymbols) OrElse WorkLeft < 0 Then
            FailureText = "written default canonical ownership is invalid": Exit For
        End If
        Dim As LongInt ProcedureId = ContractSymbols(CanonicalId).OwnerId
        If ContractSymbols(CanonicalId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM OrElse _
           ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) OrElse _
           ContractSymbols(ProcedureId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then
            FailureText = "written default procedure ownership is invalid": Exit For
        End If
        Dim As Integer IsVirtualDefault
        If ProcedureId > 0 AndAlso ProcedureId <= UBound(ContractSymbols) Then
            IsVirtualDefault = (ContractSymbols(ProcedureId).VirtualSlot > 0)
        End If
        If CheckDeclared = 0 AndAlso (CheckVirtual = 0 OrElse IsVirtualDefault = 0) Then Continue For
        Dim As String IdentityText = LTrim(Str(SymbolId))
        Dim As String DeclarationText = Schema27Value(Schema27Find("K", "symbol", IdentityText, "formal-declaration"), 4)
        Dim As LongInt DeclarationRow = Schema27Find("DCL", DeclarationText)
        Dim As LongInt LocationRow = Schema27Find("LOC", "declaration", DeclarationText, "range")
        Dim As LongInt OriginRow = Schema27Find("MR", "symbol", IdentityText, "formal-name")
        Dim As String ParameterName = Schema27Value(Schema27Find("K", "symbol", IdentityText, "declaration-name"), 4)
        Dim As String MessageText = "Selected default-argument declaration policy disallows this written parameter initializer."
        Dim As Integer GeneratedSite
        If Len(ParameterName) Then MessageText += " Parameter: " + ParameterName + "."
        If OriginRow > 0 Then
            If DeniedApiMacroSite(Schema27Number(OriginRow, 3), LocationRow, _
               Pending(PendingCount).NameText, WorkLeft, FailureText) = 0 Then Exit For
            GeneratedSite = -1
        ElseIf Schema27Value(LocationRow, 11) = "mapped" Then
            If Schema27Value(DeclarationRow, 2) <> IdentityText OrElse _
               Schema20Choice(Schema27Value(DeclarationRow, 3), "|parameter-prototype|parameter-definition|") = 0 Then
                FailureText = "default declaration occurrence disagrees with its original parameter": Exit For
            End If
            Pending(PendingCount).NameText = UCase(ParameterName)
            If Len(ParameterName) = 0 Then
                ' An unnamed scalar formal begins with its written mode, or
                ' AS when no mode was written. These are parser receipts, not
                ' tokens guessed from a complete procedure header.
                Select Case Schema27Number(Schema27Find("K", "symbol", IdentityText, "formal-written-mode"), 4)
                Case 1: Pending(PendingCount).NameText = "BYVAL"
                Case 2: Pending(PendingCount).NameText = "BYREF"
                Case 0: Pending(PendingCount).NameText = "AS"
                Case Else: FailureText = "unnamed default has no scalar passing receipt": Exit For
                End Select
            End If
        Else
            LocationRow = 0
        End If
        If LocationRow > 0 Then
            If DeniedNameAtLocation(LocationRow, PendingCount, Pending(), SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
            If GeneratedSite Then
                MessageText += " In expansion '" + Pending(PendingCount).NameText + "', original formal identity " + IdentityText + "."
            End If
        Else
            Pending(PendingCount).Path = RootPath
            MessageText += " No physical declaration site was exported for original formal identity " + IdentityText + "."
        End If
        If CheckDeclared Then
            Rules(PendingCount) = "FBL-DESIGN-012": Messages(PendingCount) = MessageText
            PendingCount += 1
        End If
        If CheckVirtual AndAlso IsVirtualDefault Then
            If CheckDeclared Then Pending(PendingCount) = Pending(PendingCount - 1)
            Rules(PendingCount) = "FBL-API-013"
            Messages(PendingCount) = "Written default on a virtual parameter is selected from the caller's static signature, not the dispatched implementation."
            If Len(ParameterName) Then Messages(PendingCount) += " Parameter: " + ParameterName + "."
            If GeneratedSite Then Messages(PendingCount) += " Anchored to the introducing macro invocation."
            If LocationRow = 0 Then Messages(PendingCount) += " No physical declaration site was exported."
            PendingCount += 1
        End If
    Next SymbolId
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If PendingCount > 0 AndAlso PendingCount > WorkLeft \ (CLngInt(FindingCount) + PendingCount) Then
        RecordAnalysisFailure "fb-linter: default declaration publication budget exceeded for " + RootPath: Exit Sub
    End If
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Slot As Integer = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            Rules(Slot), Messages(Slot), IIf(Rules(Slot) = "FBL-API-013", "api", "design")
    Next Slot
End Sub

#EndIf
' end of fb_linter_default_declarations.bi
