' Project: fb-linter declaration analysis
' File: fb_linter_forward_declaration_namespace.bi
' Purpose: Review unused incomplete type targets that resemble a namespace typo.
' Responsibilities: Exact alias targets, namespace ownership, use proof and sites.
' This file intentionally does NOT parse Type statements, guess names or rewrite aliases.
'
' FreeBASIC creates a compiler-owned forward type when a Type alias names a
' not-yet-declared aggregate. If that target is never completed or used while
' the same name is defined in another namespace, the alias often contains a
' namespace mistake. All identities and source ranges below come from FBC.

#Ifndef FB_LINTER_FORWARD_DECLARATION_NAMESPACE_BI
#Define FB_LINTER_FORWARD_DECLARATION_NAMESPACE_BI

#Include Once "fb_linter_type_alias_inputs.bi"

' A fixed power-of-two table keeps same-name definition lookup linear in the
' accepted symbols while retaining an exact string comparison for collisions.
Const FORWARD_NAMESPACE_BUCKET_COUNT As Integer = 4096
Const FORWARD_NAMESPACE_FINDING_LIMIT As LongInt = 100000

Private Function ForwardNamespaceOwner(ByVal OwnerId As LongInt) As Integer
    If OwnerId < 1 OrElse OwnerId > UBound(ContractSymbols) Then Return 0
    Return ContractSymbols(OwnerId).ClassId = 8
End Function

Private Function ForwardNamespaceName(ByVal OwnerId As LongInt, ByRef NameText As String, _
    ByRef WorkLeft As LongInt) As Integer
    If ForwardNamespaceOwner(OwnerId) = 0 Then Return 0
    If AncestorQualifiedName(OwnerId, NameText, WorkLeft, -1) = 0 Then Return 0
    If Len(NameText) = 0 Then NameText = "(global)"
    Return -1
End Function

Private Function ForwardNamespaceQualifiedName(ByVal SymbolId As LongInt, _
    ByRef NameText As String, ByRef WorkLeft As LongInt) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    Dim As String OwnerName
    If ForwardNamespaceName(ContractSymbols(SymbolId).OwnerId, OwnerName, WorkLeft) = 0 Then Return 0
    NameText = ContractSymbols(SymbolId).NameText
    If OwnerName <> "(global)" Then NameText = OwnerName + "." + NameText
    Return Len(NameText) > 0
End Function

Private Function ForwardNamespaceStatementHasAlias(ByVal StatementId As LongInt, _
    ByVal ForwardId As LongInt, FirstAliasByStatement() As LongInt, _
    NextAliasByDeclaration() As LongInt, AliasForward() As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    If StatementId < 1 OrElse StatementId > UBound(FirstAliasByStatement) Then Return 0
    Dim As LongInt DeclarationReference = FirstAliasByStatement(StatementId), Visits
    Do While DeclarationReference > 0
        WorkLeft -= 1: Visits += 1
        If WorkLeft < 0 OrElse DeclarationReference > UBound(NextAliasByDeclaration) OrElse _
           Visits > ContractDeclarationCount Then Return 0
        Dim As LongInt DeclarationIndex = DeclarationReference - 1
        If DeclarationIndex < 0 OrElse DeclarationIndex >= ContractDeclarationCount Then Return 0
        Dim As LongInt AliasId = ContractDeclarations(DeclarationIndex).SymbolId
        If AliasId > 0 AndAlso AliasId <= UBound(AliasForward) AndAlso _
           AliasForward(AliasId) = ForwardId Then Return -1
        DeclarationReference = NextAliasByDeclaration(DeclarationIndex)
    Loop
    Return 0
End Function

Sub RunForwardDeclarationNamespaceChecks(ByRef RootPath As String)
    Dim As String RuleId = "FBL-DECL-035"
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled(RuleId, "decl") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: forward declaration namespace checks require complete compiler facts for " + RootPath
        Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If ExpressionReceiptCapability(ModuleOrdinal, "selected-type-alias-inputs") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "type-alias-declaration-sites") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "macro-reference-origins") = 0 Then
            RecordAnalysisFailure "fb-linter: forward declaration namespace alias/use coverage is unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal

    Dim As LongInt WorkLeft = FormalSpanWorkBudget(), SymbolLimit = UBound(ContractSymbols), StatementId
    Dim As String FailureText
    Dim As LongInt AliasForward(), ForwardAliasCount(), ForwardTargetCount(), _
        ForwardSiteBinding(), ForwardRepresentativeAlias(), DefinitionNext()
    Dim As UByte ForwardUsed(), MacroDeclaredAlias()
    ReDim AliasForward(0 To SymbolLimit)
    ReDim ForwardAliasCount(0 To SymbolLimit)
    ReDim ForwardTargetCount(0 To SymbolLimit)
    ReDim ForwardSiteBinding(0 To SymbolLimit)
    ReDim ForwardRepresentativeAlias(0 To SymbolLimit)
    ReDim DefinitionNext(0 To SymbolLimit)
    ReDim ForwardUsed(0 To SymbolLimit)
    ReDim MacroDeclaredAlias(0 To SymbolLimit)

    Dim As LongInt MacroRowIndex = Schema27First("MR")
    Do While MacroRowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "forward declaration macro budget exceeded": Exit Do
        If Schema27Value(MacroRowIndex, 1) = "symbol" AndAlso _
           Left(Schema27Value(MacroRowIndex, 4), 12) = "declaration-" Then
            Dim As LongInt MacroSymbolId = Schema27Number(MacroRowIndex, 2)
            If MacroSymbolId < 1 OrElse MacroSymbolId > SymbolLimit Then
                FailureText = "forward declaration macro identity is invalid": Exit Do
            End If
            MacroDeclaredAlias(MacroSymbolId) = 1
        End If
        MacroRowIndex = Schema27Rows(MacroRowIndex).NextTag
    Loop

    ' Retain only source aliases whose unresolved compiler target belongs to
    ' the same module or namespace. Local aliases and damaged owner graphs do
    ' not participate in this namespace-level check.
    For AliasId As LongInt = 1 To SymbolLimit
        If Len(FailureText) Then Exit For
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "forward declaration symbol budget exceeded": Exit For
        With ContractSymbols(AliasId)
            If .ClassId <> CONTRACT_SYMBOL_TYPEDEF OrElse .OriginText <> "source" OrElse _
               ForwardNamespaceOwner(.OwnerId) = 0 OrElse MacroDeclaredAlias(AliasId) Then Continue For
            Dim As LongInt ForwardId = .SubTypeId
            If ForwardId < 1 OrElse ForwardId > SymbolLimit Then Continue For
            If ContractSymbols(ForwardId).ClassId <> 14 Then Continue For
            If ContractSymbols(ForwardId).OriginText <> "compiler" OrElse _
               ContractSymbols(ForwardId).OwnerId <> .OwnerId OrElse _
               Len(ContractSymbols(ForwardId).NameText) = 0 Then
                FailureText = "forward alias target ownership is inconsistent": Exit For
            End If
            AliasForward(AliasId) = ForwardId
            ForwardAliasCount(ForwardId) += 1
            If ForwardRepresentativeAlias(ForwardId) = 0 Then _
                ForwardRepresentativeAlias(ForwardId) = AliasId
        End With
    Next AliasId

    Dim As LongInt MaximumStatementId
    Dim As LongInt RowIndex = Schema27First("ST")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        StatementId = Schema27Number(RowIndex, 1)
        If WorkLeft < 0 OrElse StatementId < 1 OrElse _
           StatementId > FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES Then
            FailureText = "forward declaration statement identity exceeds model bounds": Exit Do
        End If
        If StatementId > MaximumStatementId Then MaximumStatementId = StatementId
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    Dim As LongInt FirstAliasByStatement(), NextAliasByDeclaration()
    ReDim FirstAliasByStatement(0 To MaximumStatementId)
    ReDim NextAliasByDeclaration(0 To IIf(ContractDeclarationCount > 0, ContractDeclarationCount - 1, 0))
    For AliasId As LongInt = 1 To SymbolLimit
        If Len(FailureText) Then Exit For
        If AliasForward(AliasId) = 0 Then Continue For
        Dim As LongInt DeclarationReference = ContractSymbols(AliasId).FirstDeclaration, DeclarationVisits
        If DeclarationReference = 0 Then FailureText = "forward alias declaration site is unavailable": Exit For
        Do While DeclarationReference > 0
            WorkLeft -= 1: DeclarationVisits += 1
            Dim As LongInt DeclarationIndex = DeclarationReference - 1
            If WorkLeft < 0 OrElse DeclarationIndex < 0 OrElse _
               DeclarationIndex >= ContractDeclarationCount OrElse DeclarationVisits > ContractDeclarationCount Then
                FailureText = "forward alias declaration chain is invalid": Exit Do
            End If
            With ContractDeclarations(DeclarationIndex)
                StatementId = .StatementId
                If .SymbolId <> AliasId OrElse StatementId < 1 OrElse StatementId > MaximumStatementId Then
                    FailureText = "forward alias declaration ownership is inconsistent": Exit Do
                End If
                NextAliasByDeclaration(DeclarationIndex) = FirstAliasByStatement(StatementId)
                FirstAliasByStatement(StatementId) = DeclarationIndex + 1
                DeclarationReference = .NextDeclaration
            End With
        Loop
    Next AliasId

    ' The compiler's closed alias-selection inventory distinguishes real uses
    ' from the Type statement that merely introduced the unresolved target.
    Dim As SelectedTypeAliasInput AliasInputs()
    Dim As LongInt AliasInputCount
    If Len(FailureText) = 0 AndAlso _
       IndexSelectedTypeAliasInputs(AliasInputs(), AliasInputCount, WorkLeft, FailureText) = 0 Then
        ' IndexSelectedTypeAliasInputs supplies a specific contract failure.
    End If
    For InputIndex As LongInt = 1 To AliasInputCount
        If Len(FailureText) Then Exit For
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "forward alias use budget exceeded": Exit For
        Dim As LongInt SelectedAliasId = Schema27Number(AliasInputs(InputIndex).AliasRow, 1)
        If SelectedAliasId < 1 OrElse SelectedAliasId > SymbolLimit Then
            FailureText = "forward alias use identity is invalid": Exit For
        End If
        Dim As LongInt ForwardId = AliasForward(SelectedAliasId)
        If ForwardId > 0 Then
            Dim As LongInt SubjectId
            If Schema27Value(AliasInputs(InputIndex).PropertyRow, 1) = "symbol" Then _
                SubjectId = Schema27Number(AliasInputs(InputIndex).SubjectRow, 1)
            ' A typedef selecting an earlier typedef only extends the alias
            ' chain. It becomes a real use when a value, formal or expression
            ' selects any member of that chain.
            If SubjectId < 1 OrElse SubjectId > SymbolLimit OrElse _
               ContractSymbols(SubjectId).ClassId <> CONTRACT_SYMBOL_TYPEDEF OrElse _
               AliasForward(SubjectId) <> ForwardId Then ForwardUsed(ForwardId) = 1
        End If
    Next InputIndex

    ' Match each compiler-owned forward target to the Type statement that
    ' caused it. Macro-created targets remain valid input but are not diagnosed,
    ' matching clang-tidy's refusal to report macro forward declarations.
    Dim As LongInt BindingOrdinal
    RowIndex = Schema27First("B")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        BindingOrdinal += 1: WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "forward target binding budget exceeded": Exit Do
        If Schema27Value(RowIndex, 2) = "reference" Then
            Dim As LongInt ForwardId = Schema27Number(RowIndex, 1)
            If ForwardId > 0 AndAlso ForwardId <= SymbolLimit AndAlso _
               ForwardAliasCount(ForwardId) > 0 AndAlso ContractSymbols(ForwardId).ClassId = 14 Then
                Dim As String BindingText = LTrim(Str(BindingOrdinal))
                Dim As LongInt OwnerRow = Schema27Find("OWN", "binding", BindingText)
                StatementId = Schema27Number(OwnerRow, 3)
                If OwnerRow = 0 OrElse StatementId < 1 OrElse StatementId > MaximumStatementId Then
                    FailureText = "forward target statement ownership is unavailable": Exit Do
                End If
                If ForwardNamespaceStatementHasAlias(StatementId, ForwardId, FirstAliasByStatement(), _
                    NextAliasByDeclaration(), AliasForward(), WorkLeft) Then
                    ForwardTargetCount(ForwardId) += 1
                    Dim As LongInt MacroRow = Schema27Find("MR", "binding", BindingText, "name")
                    If MacroRow = 0 AndAlso ForwardSiteBinding(ForwardId) = 0 Then
                        Dim As LongInt LocationRow = Schema27Find("LOC", "binding", BindingText, "range")
                        If Schema27Number(RowIndex, 3) <> 1 OrElse LocationRow = 0 Then
                            FailureText = "forward target physical site is unavailable": Exit Do
                        End If
                        ForwardSiteBinding(ForwardId) = BindingOrdinal
                    End If
                Else
                    ForwardUsed(ForwardId) = 1
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For ForwardId As LongInt = 1 To SymbolLimit
        If Len(FailureText) Then Exit For
        If ForwardAliasCount(ForwardId) = 0 Then Continue For
        If ForwardTargetCount(ForwardId) = 0 Then
            FailureText = "forward alias has no matching target reference": Exit For
        End If
    Next ForwardId

    ' Index real namespace-level definitions by exact canonical spelling.
    Dim As LongInt DefinitionHeads(0 To FORWARD_NAMESPACE_BUCKET_COUNT - 1)
    For SymbolId As LongInt = 1 To SymbolLimit
        If Len(FailureText) Then Exit For
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "forward definition index budget exceeded": Exit For
        With ContractSymbols(SymbolId)
            If (.ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT AndAlso _
                .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_CLASS) OrElse _
               .OriginText <> "source" OrElse ForwardNamespaceOwner(.OwnerId) = 0 OrElse _
               Len(.NameText) = 0 Then Continue For
            Dim As Integer Bucket = CInt(Schema27Hash(.NameText) And (FORWARD_NAMESPACE_BUCKET_COUNT - 1))
            DefinitionNext(SymbolId) = DefinitionHeads(Bucket)
            DefinitionHeads(Bucket) = SymbolId
        End With
    Next SymbolId

    Dim As FormalSpanFinding Pending()
    Dim As String Messages()
    Dim As LongInt LocationRows()
    ReDim Pending(0 To 31): ReDim Messages(0 To 31): ReDim LocationRows(0 To 31)
    Dim As LongInt PendingCount
    For ForwardId As LongInt = 1 To SymbolLimit
        If Len(FailureText) Then Exit For
        If ForwardAliasCount(ForwardId) = 0 OrElse _
           ForwardUsed(ForwardId) OrElse ForwardSiteBinding(ForwardId) = 0 Then Continue For
        Dim As String ForwardName = ContractSymbols(ForwardId).NameText
        Dim As Integer Bucket = CInt(Schema27Hash(ForwardName) And (FORWARD_NAMESPACE_BUCKET_COUNT - 1))
        Dim As LongInt DefinitionId = DefinitionHeads(Bucket), AlternativeId, AlternativeCount, DefinitionVisits
        Do While DefinitionId > 0
            WorkLeft -= 1: DefinitionVisits += 1
            If WorkLeft < 0 OrElse DefinitionId > SymbolLimit OrElse DefinitionVisits > SymbolLimit Then
                FailureText = "forward definition lookup is invalid": Exit Do
            End If
            With ContractSymbols(DefinitionId)
                If .NameText = ForwardName AndAlso .OwnerId <> ContractSymbols(ForwardId).OwnerId Then
                    AlternativeCount += 1
                    If AlternativeId = 0 OrElse DefinitionId < AlternativeId Then AlternativeId = DefinitionId
                End If
            End With
            DefinitionId = DefinitionNext(DefinitionId)
        Loop
        If Len(FailureText) OrElse AlternativeId = 0 Then Continue For
        If PendingCount >= FORWARD_NAMESPACE_FINDING_LIMIT Then
            FailureText = "forward declaration finding limit exceeded": Exit For
        End If
        If PendingCount > UBound(Pending) Then
            ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
            ReDim Preserve Messages(0 To UBound(Pending))
            ReDim Preserve LocationRows(0 To UBound(Pending))
        End If
        Pending(PendingCount).NameText = ForwardName
        Dim As String BindingText = LTrim(Str(ForwardSiteBinding(ForwardId)))
        Dim As LongInt LocationRow = Schema27Find("LOC", "binding", BindingText, "range")
        Dim As String AliasName, ForwardQualified, AlternativeName
        If ForwardNamespaceQualifiedName(ForwardId, ForwardQualified, WorkLeft) = 0 OrElse _
           DeniedTypeQualifiedName(ForwardRepresentativeAlias(ForwardId), AliasName, WorkLeft) = 0 OrElse _
           DeniedTypeQualifiedName(AlternativeId, AlternativeName, WorkLeft) = 0 Then
            FailureText = "forward declaration qualified identity is unavailable": Exit For
        End If
        Messages(PendingCount) = "Type alias '" + AliasName + "' introduces unused incomplete target '" + _
            ForwardQualified + "', while '" + AlternativeName + "' is defined in another namespace"
        If AlternativeCount > 1 Then Messages(PendingCount) += " along with " + _
            LTrim(Str(AlternativeCount - 1)) + " other same-named definition(s)"
        Messages(PendingCount) += "; verify that the alias target is in the intended namespace. No automatic rewrite."
        LocationRows(PendingCount) = LocationRow
        PendingCount += 1
    Next ForwardId

    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If Len(FailureText) = 0 AndAlso PendingCount > 0 Then _
        DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    For Slot As LongInt = 0 To PendingCount - 1
        If Len(FailureText) Then Exit For
        Dim As LongInt LocationRow = LocationRows(Slot)
        If DeniedNameAtLocation(LocationRow, CInt(Slot), Pending(), SourceBytes(), VerifiedFiles(), _
            FileCount, WorkLeft, FailureText) = 0 Then Exit For
    Next Slot
    If Len(FailureText) Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If

    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, RuleId, Messages(Slot)) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: forward declaration namespace publication budget exceeded for " + RootPath
        Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, Messages(Slot), "decl"
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_forward_declaration_namespace.bi
