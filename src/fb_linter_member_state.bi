' Project: fb-linter member-state policies
' File: fb_linter_member_state.bi
' Purpose: Review exposed state and getter existence using compiler-owned declarations.
' Responsibilities: Independent policy predicates, exact owners, verified sites and atomic publication.
' This file intentionally does NOT infer mutation, resolve getter callability or change an API.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_MEMBER_STATE_BI
#Define FB_LINTER_MEMBER_STATE_BI

Const MEMBER_STATE_WORK_LIMIT As LongInt = 8000000
Const MEMBER_STATE_SYMBOL_LIMIT As LongInt = 250000

Sub RunMemberStateChecks(ByRef RootPath As String)
    If (Options.Profile <> "style" AndAlso SelectedRuleCount = 0) OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    Dim As Integer CheckFields = RuleIsEnabled("FBL-DECL-028", "decl")
    Dim As Integer CheckState = RuleIsEnabled("FBL-DECL-032", "decl")
    Dim As Integer CheckGetter = RuleIsEnabled("FBL-API-024", "api")
    If CheckFields = 0 AndAlso CheckState = 0 AndAlso CheckGetter = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
            RecordAnalysisFailure "fb-linter: member state requires complete compiler ownership for " + RootPath
        Exit Sub
    End If
    If UBound(ContractSymbols) > MEMBER_STATE_SYMBOL_LIMIT Then
        RecordAnalysisFailure "fb-linter: member state identity limit exceeded for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = MEMBER_STATE_WORK_LIMIT, ByteCount, SymbolId, RowIndex
    Dim As String FailureText, SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount, PendingCount
    Dim As Integer Wanted(Any), Seen(Any), NonPublic(Any)
    Dim As LongInt Aliases(Any), Counts(Any), NextGetters(Any), NextSetters(Any)
    ReDim Wanted(0 To UBound(ContractSymbols)): ReDim Seen(0 To UBound(ContractSymbols))
    ReDim NonPublic(0 To UBound(ContractSymbols)): ReDim Counts(0 To UBound(ContractSymbols))
    ReDim Aliases(0 To UBound(ContractSymbols))
    ReDim NextGetters(0 To UBound(ContractSymbols)): ReDim NextSetters(0 To UBound(ContractSymbols))
    Dim As LongInt GetterHeads(0 To METHOD_HASH_SIZE - 1), SetterHeads(0 To METHOD_HASH_SIZE - 1)

' -------------------------------------------------------------------------
' Storage identity and complete per-record visibility
' -------------------------------------------------------------------------

    For SymbolId = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "member state symbol budget exceeded": Exit For
        With ContractSymbols(SymbolId)
            If .OriginText <> "source" Then Continue For
            If CheckGetter AndAlso .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC AndAlso _
               (.ProcedureKind = "property-get" OrElse .ProcedureKind = "property-set") Then
                If .OwnerId < 1 OrElse .OwnerId > UBound(ContractSymbols) OrElse _
                   ContractSymbols(.OwnerId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT Then
                    FailureText = "property accessor ownership is unavailable": Exit For
                End If
                If (.ProcedureKind = "property-get" AndAlso (.ExplicitCount < 0 OrElse .ExplicitCount > 1)) OrElse _
                   (.ProcedureKind = "property-set" AndAlso (.ExplicitCount < 1 OrElse .ExplicitCount > 2)) Then
                    FailureText = "property accessor signature is unavailable": Exit For
                End If
            End If
            If .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD Then
                Dim As LongInt OwnerId = .OwnerId
                If OwnerId < 1 OrElse OwnerId > UBound(ContractSymbols) OrElse _
                   ContractSymbols(OwnerId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT Then
                    FailureText = "source field ownership is unavailable": Exit For
                End If
                Counts(OwnerId) += 1
                If .VisibilityText <> "public" Then NonPublic(OwnerId) = -1
                If CheckFields AndAlso ContractSymbols(OwnerId).IsUnion = 0 AndAlso _
                   ContractSymbols(OwnerId).HasUserInstanceMethod AndAlso .VisibilityText <> "private" AndAlso _
                   (Options.ExposedFieldsIgnorePublic = 0 OrElse .VisibilityText <> "public") Then Wanted(SymbolId) Or= 1
                If CheckState AndAlso .VisibilityText = "public" Then Wanted(SymbolId) Or= 2
            ElseIf .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso CheckState Then
                ' Native variable visibility defaults to "public" even for
                ' private module storage and locals. The PUBLIC linkage bit
                ' proves an exported module variable; LOCAL excludes static
                ' locals. A type-owned static member has actual member access.
                Dim As Integer PublicState, TypeMember
                If .OwnerId > 0 AndAlso .OwnerId <= UBound(ContractSymbols) Then
                    If ContractSymbols(.OwnerId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT Then
                        TypeMember = -1
                        PublicState = (.VisibilityText = "public")
                    End If
                End If
                ' A private static member definition may need public linker
                ' visibility. That does not change its source access section.
                If TypeMember = 0 AndAlso (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_PUBLIC) AndAlso _
                   (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) = 0 Then PublicState = -1
                If PublicState Then Wanted(SymbolId) Or= 2
            ElseIf CheckGetter AndAlso PropertyIsAccessor(SymbolId, "property-get") Then
                Dim As Integer Bucket = PropertyBucket(SymbolId)
                NextGetters(SymbolId) = GetterHeads(Bucket): GetterHeads(Bucket) = SymbolId
            End If
        End With
    Next SymbolId
    For SymbolId = 1 To UBound(ContractSymbols)
        If Len(FailureText) Then Exit For
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "member state record budget exceeded": Exit For
        With ContractSymbols(SymbolId)
            If CheckFields = 0 OrElse .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT OrElse _
               .OriginText <> "source" OrElse .IsUnion OrElse .HasUserInstanceMethod = 0 Then Continue For
            If .HasDeclaredFieldCount = 0 OrElse Counts(SymbolId) <> .DeclaredFieldCount Then
                FailureText = "behavioral type has incomplete declared field membership": Exit For
            End If
        End With
    Next SymbolId

' -------------------------------------------------------------------------
' Getter existence is not public index callability
' -------------------------------------------------------------------------

    For SymbolId = 1 To UBound(ContractSymbols)
        If Len(FailureText) Then Exit For
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "member state predicate budget exceeded": Exit For
        If (Wanted(SymbolId) And 1) AndAlso Options.ExposedFieldsIgnoreAllPublic Then
            If NonPublic(ContractSymbols(SymbolId).OwnerId) = 0 Then Wanted(SymbolId) And= Not 1
        End If
        If CheckGetter = 0 OrElse PropertyIsAccessor(SymbolId, "property-set") = 0 OrElse _
           ContractSymbols(SymbolId).VisibilityText <> "public" Then Continue For
        Dim As Integer Bucket = PropertyBucket(SymbolId), HasGetter, AlreadyReported
        Dim As LongInt CandidateId = GetterHeads(Bucket)
        Do While CandidateId > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then FailureText = "getter existence budget exceeded": Exit Do
            If ContractSymbols(CandidateId).OwnerId = ContractSymbols(SymbolId).OwnerId AndAlso _
               ContractSymbols(CandidateId).NameText = ContractSymbols(SymbolId).NameText Then HasGetter = -1: Exit Do
            CandidateId = NextGetters(CandidateId)
        Loop
        If Len(FailureText) Then Exit For
        If HasGetter Then Continue For
        CandidateId = SetterHeads(Bucket)
        Do While CandidateId > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then FailureText = "setter group budget exceeded": Exit Do
            If ContractSymbols(CandidateId).OwnerId = ContractSymbols(SymbolId).OwnerId AndAlso _
               ContractSymbols(CandidateId).NameText = ContractSymbols(SymbolId).NameText Then AlreadyReported = -1: Exit Do
            CandidateId = NextSetters(CandidateId)
        Loop
        If Len(FailureText) Then Exit For
        If AlreadyReported = 0 Then
            Wanted(SymbolId) Or= 4
            NextSetters(SymbolId) = SetterHeads(Bucket): SetterHeads(Bucket) = SymbolId
        End If
    Next SymbolId
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub

' -------------------------------------------------------------------------
' Existing native declaration sites and bounded publication
' -------------------------------------------------------------------------

    If DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "member state alias budget exceeded": Exit Do
        If Schema27Value(RowIndex, 5) = "canonical-symbol" Then
            Dim As LongInt OriginalId = Schema27Number(RowIndex, 2), CanonicalId = Schema27Number(RowIndex, 4)
            If OriginalId < 1 OrElse OriginalId > UBound(Aliases) OrElse _
               CanonicalId < 1 OrElse CanonicalId > UBound(Aliases) Then
                FailureText = "member state canonical identity is unavailable": Exit Do
            End If
            Aliases(OriginalId) = CanonicalId
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As OriginalNameFact Sites(Any)
    ReDim Sites(0 To UBound(ContractSymbols))
    Dim As LongInt BindingOrdinal
    RowIndex = Schema27First("B")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: BindingOrdinal += 1
        If WorkLeft < 0 Then FailureText = "member state declaration budget exceeded": Exit Do
        If Schema27Value(RowIndex, 2) = "declaration" Then
            SymbolId = DeniedApiCanonical(Schema27Number(RowIndex, 1), Aliases(), WorkLeft)
            If SymbolId < 1 OrElse SymbolId > UBound(Wanted) OrElse WorkLeft < 0 Then
                FailureText = "member declaration canonical ownership is invalid": Exit Do
            End If
            If SymbolId > 0 AndAlso Wanted(SymbolId) AndAlso Seen(SymbolId) = 0 Then
                Seen(SymbolId) = -1
                Sites(SymbolId).SymbolId = SymbolId: Sites(SymbolId).NameText = ContractSymbols(SymbolId).NameText
                Sites(SymbolId).LocationRow = Schema27Find("LOC", "binding", LTrim(Str(BindingOrdinal)), "range")
                Sites(SymbolId).MacroId = Schema27Number(Schema27Find("MR", "binding", LTrim(Str(BindingOrdinal)), "name"), 3)
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("MR")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "member state macro budget exceeded": Exit Do
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(Schema27Value(RowIndex, 4), 12) = "declaration-" Then
            SymbolId = DeniedApiCanonical(Schema27Number(RowIndex, 2), Aliases(), WorkLeft)
            If SymbolId < 1 OrElse SymbolId > UBound(Wanted) OrElse WorkLeft < 0 Then
                FailureText = "member macro canonical ownership is invalid": Exit Do
            End If
            If SymbolId > 0 AndAlso Wanted(SymbolId) AndAlso Seen(SymbolId) = 0 Then
                Seen(SymbolId) = -1
                Sites(SymbolId).SymbolId = SymbolId: Sites(SymbolId).NameText = ContractSymbols(SymbolId).NameText
                Sites(SymbolId).MacroId = Schema27Number(RowIndex, 3)
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As OriginalNameFinding Pending(Any)
    ReDim Pending(0 To 31)
    For SymbolId = 1 To UBound(Wanted)
        If Len(FailureText) Then Exit For
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "member state staging budget exceeded": Exit For
        If Wanted(SymbolId) = 0 Then Continue For
        If Seen(SymbolId) = 0 Then
            Sites(SymbolId).SymbolId = SymbolId: Sites(SymbolId).NameText = ContractSymbols(SymbolId).NameText
            Sites(SymbolId).UnlocatedRoot = RootPath
        End If
        For PolicySlot As Integer = 0 To 2
            Dim As Integer PolicyBit = 1 Shl PolicySlot
            If (Wanted(SymbolId) And PolicyBit) = 0 Then Continue For
            Dim As String RuleId, MessageText
            Select Case PolicyBit
            Case 1
                RuleId = "FBL-DECL-028"
                MessageText = "Non-private field " + ContractSymbols(SymbolId).NameText + _
                    " belongs to a type with user-declared instance methods; review direct state access as part of its intended API."
            Case 2
                RuleId = "FBL-DECL-032"
                MessageText = "Public storage " + ContractSymbols(SymbolId).NameText + _
                    " exposes state directly; review whether an accessor or explicit state API would preserve encapsulation."
            Case 4
                RuleId = "FBL-API-024"
                MessageText = "Public property " + ContractSymbols(SymbolId).NameText + _
                    " has a setter but no getter of the same name in its owning type; review a readable property or a named action method."
            End Select
            If OriginalNameQueue(Sites(SymbolId), RuleId, MessageText, Pending(), PendingCount, _
               SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
        Next PolicySlot
    Next SymbolId
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "member state ownership budget exceeded"
    If PendingCount > 0 AndAlso Len(FailureText) = 0 Then
        If PendingCount > WorkLeft \ (CLngInt(FindingCount) + PendingCount) Then FailureText = "member state publication budget exceeded"
    End If
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Slot As Integer = 0 To PendingCount - 1
        With Pending(Slot)
            Dim As String CategoryText = IIf(.RuleId = "FBL-API-024", "api", "decl")
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText, CategoryText
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_member_state.bi
