' Project: fb-linter performance policy
' File: fb_linter_unnecessary_copy_rules.bi
' Purpose: Find expensive local copies whose destinations are only read.
' Responsibilities: Direct initializer identity, lexical lifetime, immutable
' access closure and nontrivial copy/lifetime qualification.
' This file intentionally does NOT rewrite declarations, infer through calls,
' infer copy cost from byte size or advise aliases for cheap scalar values.

#Ifndef FB_LINTER_UNNECESSARY_COPY_RULES_BI
#Define FB_LINTER_UNNECESSARY_COPY_RULES_BI
#Include Once "fb_linter_native_lifetime.bi"
#Include Once "fb_linter_native_copy_inputs.bi"
#Include Once "fb_linter_native_copy_access.bi"
#Include Once "fb_linter_native_reference_inputs.bi"

Const UNNECESSARY_COPY_RULE As String = "FBL-PERF-001"
Const UNNECESSARY_COPY_CATEGORY As String = "performance"
Const UNNECESSARY_COPY_FINDING_LIMIT As LongInt = 4096

Type UnnecessaryCopyFinding
    Path As String
    LineNumber As LongInt
    ColumnNumber As LongInt
    TargetName As String
    SourceName As String
    IsReference As Integer
End Type

' -------------------------------------------------------------------------
' Compiler-proven candidate shape
' -------------------------------------------------------------------------

Private Function UnnecessaryCopyExpressionVariable(ByVal ExpressionRow As LongInt) As LongInt
    If ExpressionRow < 1 OrElse ExpressionRow > Schema27RowCount OrElse _
       Schema27Value(ExpressionRow, 1) = "" OrElse _
       (Schema27Number(ExpressionRow, 8) <> FBLINT_SEMANTIC_NODE_CLASS_VAR AndAlso _
        Schema27Number(ExpressionRow, 8) <> FBLINT_SEMANTIC_NODE_CLASS_DEREF) OrElse _
       Schema27Find("EX", Schema27Value(ExpressionRow, 1)) <> 0 Then Return 0
    Dim As LongInt PropertyRow = Schema27Find("K", "expression", _
        Schema27Value(ExpressionRow, 1), "bound-value-symbol")
    Dim As LongInt SymbolId = EnumCanonicalSymbolId(Schema27Number(PropertyRow, 4))
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    If Schema27Number(ExpressionRow, 8) = FBLINT_SEMANTIC_NODE_CLASS_DEREF AndAlso _
       (ContractSymbols(SymbolId).Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF)) = 0 Then Return 0
    Return SymbolId
End Function

Private Function UnnecessaryCopyLocal(ByVal SymbolId As LongInt) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    Const REJECTED_ATTRIBUTES As LongInt = _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC
    With ContractSymbols(SymbolId)
        Return .CanonicalId = SymbolId AndAlso _
            .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso _
            .OriginText = "source" AndAlso .StorageText = "local" AndAlso _
            (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) <> 0 AndAlso _
            (.Attributes And REJECTED_ATTRIBUTES) = 0 AndAlso _
            .FirstDeclaration > 0
    End With
End Function

Private Function UnnecessaryCopyOwnerProcedure(ByVal SymbolId As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt
    Dim As LongInt OwnerId = ContractSymbols(SymbolId).OwnerId, Visits
    Do While OwnerId > 0 AndAlso OwnerId <= UBound(ContractSymbols)
        WorkLeft -= 1: Visits += 1
        If WorkLeft < 0 OrElse Visits > UBound(ContractSymbols) Then Return 0
        If ContractSymbols(OwnerId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then Return OwnerId
        If ContractSymbols(OwnerId).ClassId <> SYMBOL_POLICY_SCOPE_CLASS Then Return 0
        OwnerId = ContractSymbols(OwnerId).OwnerId
    Loop
    Return 0
End Function

Private Function UnnecessaryCopySourceOutlivesTarget(ByVal SourceId As LongInt, _
    ByVal TargetId As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt SourceOwner = ContractSymbols(SourceId).OwnerId
    Dim As LongInt OwnerId = ContractSymbols(TargetId).OwnerId, Visits
    Do While OwnerId > 0 AndAlso OwnerId <= UBound(ContractSymbols)
        WorkLeft -= 1: Visits += 1
        If WorkLeft < 0 OrElse Visits > UBound(ContractSymbols) Then Return 0
        If OwnerId = SourceOwner Then Return -1
        If ContractSymbols(OwnerId).ClassId <> SYMBOL_POLICY_SCOPE_CLASS Then Return 0
        OwnerId = ContractSymbols(OwnerId).OwnerId
    Loop
    Return 0
End Function


Private Function UnnecessaryCopyTypeEligible(ByVal TargetId As LongInt, _
    ByVal SourceId As LongInt, States() As UByte, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    With ContractSymbols(TargetId)
        If (.DataTypeId And NATIVE_LIFETIME_TYPE_AND_POINTER_MASK) <> _
           (ContractSymbols(SourceId).DataTypeId And NATIVE_LIFETIME_TYPE_AND_POINTER_MASK) OrElse _
           .SubTypeId <> ContractSymbols(SourceId).SubTypeId OrElse _
           .ElementBytes <> ContractSymbols(SourceId).ElementBytes Then Return 0
        Return NativeCopyTypeCost(TargetId, States(), WorkLeft, FailureText)
    End With
End Function

' -------------------------------------------------------------------------
' Complete source-use closure
' -------------------------------------------------------------------------

Private Function UnnecessaryCopySource(ByVal SymbolId As LongInt, FormalParameters() As LongInt) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(FormalParameters) Then Return 0
    Return (FormalParameters(SymbolId) > 0 OrElse UnnecessaryCopyLocal(SymbolId))
End Function

Private Function UnnecessaryCopyIndexUses(Candidates() As UByte, DeclarationCounts() As UByte, _
    ReferenceCounts() As Long, Unsafe() As UByte, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As UByte ReadBindings(), NativeUnsafe()
    If NativeCopyReadAccess(Candidates(), ReadBindings(), NativeUnsafe(), WorkLeft, FailureText) = 0 Then Return 0
    For SymbolId As LongInt = 1 To UBound(Unsafe)
        If NativeUnsafe(SymbolId) Then Unsafe(SymbolId) = 1
    Next SymbolId
    Dim As LongInt BindingId, RowIndex = Schema27First("B")
    Do While RowIndex > 0
        WorkLeft -= 1: BindingId += 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt SymbolId = EnumCanonicalSymbolId(Schema27Number(RowIndex, 1))
        If SymbolId > 0 AndAlso SymbolId <= UBound(Candidates) AndAlso Candidates(SymbolId) Then
            Select Case Schema27Value(RowIndex, 2)
            Case "declaration"
                If DeclarationCounts(SymbolId) = 255 Then FailureText = "unnecessary-copy declaration count overflow": Return 0
                DeclarationCounts(SymbolId) += 1
            Case "reference"
                ReferenceCounts(SymbolId) += 1
                If ReadBindings(BindingId) = 0 Then Unsafe(SymbolId) = 1
            Case Else
                Unsafe(SymbolId) = 1
            End Select
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Private Function UnnecessaryCopyDirectWritesAbsent(ByVal SymbolId As LongInt) As Integer
    Dim As LongInt PropertyRow = Schema27Find("K", "symbol", _
        LTrim(Str(SymbolId)), "direct-source-write")
    Return PropertyRow > 0 AndAlso Schema27Value(PropertyRow, 4) = "0"
End Function

Private Function UnnecessaryCopyDeclaration(ByVal SymbolId As LongInt, _
    ByVal StatementId As LongInt, ByRef DeclarationIndex As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    DeclarationIndex = -1
    Dim As LongInt DeclarationLink = ContractSymbols(SymbolId).FirstDeclaration, Visits
    Do While DeclarationLink > 0
        WorkLeft -= 1: Visits += 1
        If WorkLeft < 0 OrElse Visits > ContractDeclarationCount Then Return 0
        Dim As LongInt IndexValue = DeclarationLink - 1
        If IndexValue < 0 OrElse IndexValue >= ContractDeclarationCount OrElse _
           ContractDeclarations(IndexValue).SymbolId <> SymbolId Then Return 0
        If DeclarationIndex >= 0 Then Return 0
        DeclarationIndex = IndexValue
        DeclarationLink = ContractDeclarations(IndexValue).NextDeclaration
    Loop
    Return DeclarationIndex >= 0 AndAlso _
        ContractDeclarations(DeclarationIndex).StatementId = StatementId
End Function

' -------------------------------------------------------------------------
' Atomic diagnostic pass
' -------------------------------------------------------------------------

Sub RunUnnecessaryCopyChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled(UNNECESSARY_COPY_RULE, UNNECESSARY_COPY_CATEGORY) = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: unnecessary-copy compiler facts are unavailable for " + RootPath
        Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String ModuleText = LTrim(Str(ModuleOrdinal))
        If Schema27Value(Schema27Find("CAP", ModuleText, "source-assignment-inputs"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", ModuleText, "assignment-initializers"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", ModuleText, "bound-expression-symbols"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", ModuleText, "direct-source-writes"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", ModuleText, "aggregate-field-order"), 3) <> "available" OrElse _
           Schema20Choice(Schema27Value(Schema27Find("CAP", ModuleText, _
               "source-access-roles"), 3), "|partial|available|") = 0 Then
            RecordAnalysisFailure "fb-linter: unnecessary-copy source contracts are incomplete for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal

    Dim As LongInt WorkLeft = 8 * SCHEMA27_ROW_LIMIT
    Dim As String FailureText
    Dim As AssignmentInput Inputs()
    Dim As LongInt InputCount
    If IndexAssignmentInputs(Inputs(), InputCount, WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: unnecessary-copy assignment inventory is invalid for " + RootPath
        Exit Sub
    End If
    WorkLeft = 8 * SCHEMA27_ROW_LIMIT

    Dim As LongInt FormalParameters()
    If NativeCopyFormalParameters(FormalParameters(), WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As LongInt Bound = UBound(ContractSymbols)
    Dim As UByte CopyTypeStates()
    ReDim CopyTypeStates(0 To Bound)
    Dim As UByte Candidates(), DeclarationCounts(), Unsafe()
    Dim As Long ReferenceCounts(), CandidateSources(), CandidateStatements()
    ReDim Candidates(0 To Bound), DeclarationCounts(0 To Bound), Unsafe(0 To Bound)
    ReDim ReferenceCounts(0 To Bound), CandidateSources(0 To Bound), CandidateStatements(0 To Bound)

    For Slot As LongInt = 1 To InputCount
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        With Inputs(Slot)
            Dim As String Payload = Schema27Value(.PropertyRow, 4)
            If FblintTsvField(Payload, 2) <> "initializer" OrElse _
               FblintTsvField(Payload, 4) <> "builtin" Then Continue For
            Dim As LongInt TargetId = UnnecessaryCopyExpressionVariable(.LeftRow)
            Dim As LongInt SourceId = UnnecessaryCopyExpressionVariable(.RightRow)
            If TargetId = 0 OrElse SourceId = 0 OrElse TargetId = SourceId OrElse _
               UnnecessaryCopyLocal(TargetId) = 0 OrElse UnnecessaryCopySource(SourceId, FormalParameters()) = 0 Then Continue For
            If UnnecessaryCopyTypeEligible(TargetId, SourceId, CopyTypeStates(), WorkLeft, FailureText) = 0 OrElse _
               UnnecessaryCopySourceOutlivesTarget(SourceId, TargetId, WorkLeft) = 0 Then Continue For
            Dim As LongInt TargetProcedure = UnnecessaryCopyOwnerProcedure(TargetId, WorkLeft)
            Dim As LongInt SourceProcedure = UnnecessaryCopyOwnerProcedure(SourceId, WorkLeft)
            If TargetProcedure = 0 OrElse TargetProcedure <> SourceProcedure OrElse _
               ContractSymbols(TargetProcedure).BodyHasOpaqueCode Then Continue For
            If CandidateSources(TargetId) <> 0 AndAlso _
               (CandidateSources(TargetId) <> SourceId OrElse _
                CandidateStatements(TargetId) <> Schema27Number(.StatementRow, 1)) Then
                Unsafe(TargetId) = 1
            ElseIf CandidateSources(TargetId) = 0 Then
                Candidates(TargetId) = 1: Candidates(SourceId) = 1
                CandidateSources(TargetId) = CLng(SourceId)
                CandidateStatements(TargetId) = CLng(Schema27Number(.StatementRow, 1))
            End If
        End With
    Next Slot

    Dim As LongInt InitializerExpressions(), InitializerStatements()
    If NativeCopyInitializers(InitializerExpressions(), InitializerStatements(), WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim As LongInt ReferenceProcedures(), ReferenceReceivers()
    If NativeReferenceCopyInputs(InitializerExpressions(), ReferenceProcedures(), ReferenceReceivers(), WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    For TargetId As LongInt = 1 To Bound
        If Len(FailureText) > 0 Then Exit For
        Dim As LongInt ExpressionRow = InitializerExpressions(TargetId)
        If ExpressionRow < 1 Then Continue For
        Dim As LongInt StatementRow = InitializerStatements(TargetId)
        Dim As LongInt StatementId = Schema27Number(StatementRow, 1)
        Dim As LongInt SourceId = UnnecessaryCopyExpressionVariable(ExpressionRow)
        Dim As LongInt ReferenceProcedure = ReferenceProcedures(TargetId)
        If SourceId = 0 AndAlso ReferenceProcedure > 0 AndAlso UnnecessaryCopyLocal(TargetId) Then
            Dim As LongInt ReceiverId = ReferenceReceivers(TargetId)
            Dim As LongInt TargetProcedure = UnnecessaryCopyOwnerProcedure(TargetId, WorkLeft)
            Dim As Integer StableReceiver = (ReceiverId = 0)
            If ReceiverId > 0 AndAlso UnnecessaryCopySource(ReceiverId, FormalParameters()) Then
                StableReceiver = (UnnecessaryCopySourceOutlivesTarget(ReceiverId, TargetId, WorkLeft) AndAlso _
                    UnnecessaryCopyOwnerProcedure(ReceiverId, WorkLeft) = TargetProcedure)
            End If
            If TargetProcedure > 0 AndAlso ContractSymbols(TargetProcedure).BodyHasOpaqueCode = 0 AndAlso StableReceiver AndAlso _
               (ContractSymbols(TargetId).DataTypeId And NATIVE_LIFETIME_TYPE_AND_POINTER_MASK) = _
               (ContractSymbols(ReferenceProcedure).DataTypeId And NATIVE_LIFETIME_TYPE_AND_POINTER_MASK) AndAlso _
               ContractSymbols(TargetId).SubTypeId = ContractSymbols(ReferenceProcedure).SubTypeId AndAlso _
               NativeCopyTypeCost(TargetId, CopyTypeStates(), WorkLeft, FailureText) Then
                Candidates(TargetId) = 1
                If ReceiverId > 0 Then Candidates(ReceiverId) = 1
                CandidateSources(TargetId) = CLng(ReceiverId)
                CandidateStatements(TargetId) = CLng(StatementId)
            Else
                ReferenceProcedures(TargetId) = 0
            End If
        End If
        If TargetId > 0 AndAlso SourceId > 0 AndAlso TargetId <> SourceId AndAlso _
           StatementRow > 0 AndAlso Schema27Value(Schema27Find("STE", _
               LTrim(Str(StatementId))), 2) = "declaration" AndAlso _
           UnnecessaryCopyLocal(TargetId) AndAlso UnnecessaryCopySource(SourceId, FormalParameters()) AndAlso _
           UnnecessaryCopyTypeEligible(TargetId, SourceId, CopyTypeStates(), WorkLeft, FailureText) AndAlso _
           UnnecessaryCopySourceOutlivesTarget(SourceId, TargetId, WorkLeft) Then
            Dim As LongInt TargetProcedure = UnnecessaryCopyOwnerProcedure(TargetId, WorkLeft)
            Dim As LongInt SourceProcedure = UnnecessaryCopyOwnerProcedure(SourceId, WorkLeft)
            If TargetProcedure > 0 AndAlso TargetProcedure = SourceProcedure AndAlso _
               ContractSymbols(TargetProcedure).BodyHasOpaqueCode = 0 Then
                If CandidateSources(TargetId) <> 0 AndAlso _
                   (CandidateSources(TargetId) <> SourceId OrElse _
                    CandidateStatements(TargetId) <> StatementId) Then
                    Unsafe(TargetId) = 1
                ElseIf CandidateSources(TargetId) = 0 Then
                    Candidates(TargetId) = 1: Candidates(SourceId) = 1
                    CandidateSources(TargetId) = CLng(SourceId)
                    CandidateStatements(TargetId) = CLng(StatementId)
                End If
            End If
        End If
    Next TargetId
    If WorkLeft < 0 Then FailureText = "unnecessary-copy candidate budget exceeded"
    If Len(FailureText) = 0 AndAlso _
       UnnecessaryCopyIndexUses(Candidates(), DeclarationCounts(), ReferenceCounts(), _
           Unsafe(), WorkLeft, FailureText) = 0 AndAlso Len(FailureText) = 0 Then _
        FailureText = "unnecessary-copy use budget exceeded"

    Dim As UnnecessaryCopyFinding Findings(0 To UNNECESSARY_COPY_FINDING_LIMIT - 1)
    Dim As LongInt FindingCount
    If Len(FailureText) = 0 Then
        For TargetId As LongInt = 1 To Bound
            If CandidateSources(TargetId) = 0 AndAlso ReferenceProcedures(TargetId) = 0 Then Continue For
            WorkLeft -= 1: If WorkLeft < 0 Then Exit For
            Dim As LongInt SourceId = CandidateSources(TargetId)
            If Unsafe(TargetId) OrElse DeclarationCounts(TargetId) <> 1 OrElse ReferenceCounts(TargetId) < 1 OrElse _
               UnnecessaryCopyDirectWritesAbsent(TargetId) = 0 Then Continue For
            If SourceId > 0 Then
                If Unsafe(SourceId) OrElse DeclarationCounts(SourceId) <> IIf(FormalParameters(SourceId) > 0, 0, 1) OrElse _
                   UnnecessaryCopyDirectWritesAbsent(SourceId) = 0 Then Continue For
            End If
            Dim As LongInt TargetDeclaration, SourceDeclaration
            If UnnecessaryCopyDeclaration(TargetId, CandidateStatements(TargetId), _
               TargetDeclaration, WorkLeft) = 0 Then Continue For
            Dim As LongInt SourceBinding
            If SourceId > 0 AndAlso FormalParameters(SourceId) = 0 Then
                If UnnecessaryCopyDeclaration(SourceId, ContractDeclarations( _
                   ContractSymbols(SourceId).FirstDeclaration - 1).StatementId, _
                   SourceDeclaration, WorkLeft) = 0 Then Continue For
                SourceBinding = ContractDeclarations(SourceDeclaration).BindingOrdinal
            End If
            Dim As LongInt TargetBinding = ContractDeclarations(TargetDeclaration).BindingOrdinal
            If Schema27Find("MR", "binding", LTrim(Str(TargetBinding)), "name") > 0 OrElse _
               Schema27Find("MR", "binding", LTrim(Str(SourceBinding)), "name") > 0 Then Continue For
            Dim As LongInt LocationRow = Schema27Find("LOC", "binding", _
                LTrim(Str(TargetBinding)), "range")
            If LocationRow = 0 OrElse Schema27Value(LocationRow, 11) <> "mapped" Then Continue For
            If FindingCount >= UNNECESSARY_COPY_FINDING_LIMIT Then _
                FailureText = "unnecessary-copy finding limit exceeded": Exit For
            With Findings(FindingCount)
                .Path = ContractDeclarations(TargetDeclaration).SourcePath
                .LineNumber = ContractDeclarations(TargetDeclaration).LineNumber
                .ColumnNumber = ContractDeclarations(TargetDeclaration).StartColumn + 1
                .TargetName = ContractSymbols(TargetId).NameText
                .IsReference = (ReferenceProcedures(TargetId) > 0)
                If .IsReference Then
                    .SourceName = ContractSymbols(ReferenceProcedures(TargetId)).NameText
                Else
                    .SourceName = ContractSymbols(SourceId).NameText
                End If
            End With
            FindingCount += 1
        Next TargetId
    End If
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then _
        FailureText = "unnecessary-copy work budget exceeded"
    If Len(FailureText) > 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    For Slot As LongInt = 0 To FindingCount - 1
        With Findings(Slot)
            Dim As String MessageText = "local copy '" + .TargetName + _
                "' of '" + .SourceName + "' is only read; review a ByRef As Const alias while preserving copy and lifetime effects."
            If .IsReference Then MessageText = "local copy '" + .TargetName + _
                "' from the const reference returned by '" + .SourceName + _
                "' is only read; review an alias while preserving return lifetime, copy and cleanup effects."
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, _
                UNNECESSARY_COPY_RULE, MessageText, UNNECESSARY_COPY_CATEGORY
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_unnecessary_copy_rules.bi
