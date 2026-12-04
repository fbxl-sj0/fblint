' Project: fb-linter member const policy
' File: fb_linter_member_const.bi
' Purpose: Identify instance methods whose compiler-owned receiver use is const-safe.
' Responsibilities: Logical constness proof, interface exclusions and atomic findings.
' This file intentionally does NOT rewrite declarations or infer effects from source text.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
#Ifndef FB_LINTER_MEMBER_CONST_BI
#Define FB_LINTER_MEMBER_CONST_BI
#Include Once "fb_linter_native_argument_access.bi"

Const MEMBER_CONST_WORK_LIMIT As LongInt = 12000000
Const MEMBER_CONST_NODE_FIELD As LongInt = 19
Const MEMBER_CONST_NODE_ARGUMENT As LongInt = 22
Const MEMBER_CONST_PARENT_LIMIT As LongInt = 16384

Type MemberConstCandidate
    ProcedureId As LongInt
    DefinitionRow As LongInt
    PrototypeRow As LongInt
    ReceiverParameterId As LongInt
    ReceiverVariableId As LongInt
    ReceiverUsed As Integer
    UnsafeUse As Integer
End Type

' -------------------------------------------------------------------------
' Candidate interface and field policy
' -------------------------------------------------------------------------

Function MemberConstProcedureEligible(ByVal ProcedureId As LongInt) As Integer
    If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(ProcedureId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
           .OriginText <> "source" OrElse _
           (.ProcedureKind <> "sub" AndAlso .ProcedureKind <> "function") Then _
            Return 0
        If (.ProcedureAttributes And FBLINT_SEMANTIC_PROC_ATTRIB_METHOD) = 0 OrElse _
           (.ProcedureAttributes And (FBLINT_SEMANTIC_PROC_ATTRIB_CONSTRUCTOR Or _
                FBLINT_SEMANTIC_PROC_ATTRIB_DESTRUCTOR1 Or _
                FBLINT_SEMANTIC_PROC_ATTRIB_DESTRUCTOR0 Or _
                FBLINT_SEMANTIC_PROC_ATTRIB_OPERATOR Or _
                FBLINT_SEMANTIC_PROC_ATTRIB_PROPERTY Or _
                FBLINT_SEMANTIC_PROC_ATTRIB_VIRTUAL Or _
                FBLINT_SEMANTIC_PROC_ATTRIB_ABSTRACT Or _
                CONTRACT_PROC_ATTRIB_NAKED)) <> 0 Then Return 0
        If (.Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or _
                FBLINT_SEMANTIC_FBC_SYMBATTRIB_CONST)) <> 0 OrElse _
           .OverrideId <> 0 OrElse .VirtualSlot <> 0 Then Return 0
        If .BodyStartLine < 1 OrElse .BodyEndLine < .BodyStartLine OrElse _
           .BodyHasOperations = 0 OrElse .BodyHasOpaqueCode <> 0 OrElse _
           .ReturnByRef <> 0 Then Return 0
        If (.StatusFlags And DECLARATION_BUDGET_SYNTHETIC_ROUTINE) <> 0 OrElse _
           (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN) <> 0 OrElse _
           Len(.AliasText) > 0 Then Return 0
        If Options.AvoidBreakingExportedApi AndAlso _
           (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXPORT) <> 0 Then Return 0
    End With
    Return -1
End Function

Function MemberConstPrivateScalar(ByVal FieldId As LongInt) As Integer
    Dim As LongInt BaseType = ContractSymbols(FieldId).DataTypeId And _
        FBLINT_SEMANTIC_FBC_DATATYPE_TYPE_MASK
    With ContractSymbols(FieldId)
        If (.DataTypeId And FBLINT_SEMANTIC_FBC_DATATYPE_POINTER_MASK) <> 0 OrElse _
           .FieldArrayRank <> 0 Then Return 0
    End With
    Select Case BaseType
    Case FBLINT_SEMANTIC_FBC_DATATYPE_BOOLEAN, _
         FBLINT_SEMANTIC_FBC_DATATYPE_BYTE, _
         FBLINT_SEMANTIC_FBC_DATATYPE_UBYTE, _
         FBLINT_SEMANTIC_FBC_DATATYPE_SHORT, _
         FBLINT_SEMANTIC_FBC_DATATYPE_USHORT, _
         FBLINT_SEMANTIC_FBC_DATATYPE_INTEGER, _
         FBLINT_SEMANTIC_FBC_DATATYPE_UINTEGER, _
         FBLINT_SEMANTIC_FBC_DATATYPE_ENUM, _
         FBLINT_SEMANTIC_FBC_DATATYPE_LONG, _
         FBLINT_SEMANTIC_FBC_DATATYPE_ULONG, _
         FBLINT_SEMANTIC_FBC_DATATYPE_LONGINT, _
         FBLINT_SEMANTIC_FBC_DATATYPE_ULONGINT, _
         FBLINT_SEMANTIC_FBC_DATATYPE_SINGLE, _
         FBLINT_SEMANTIC_FBC_DATATYPE_DOUBLE
        Return -1
    End Select
    Return 0
End Function

Function MemberConstFieldReadable(ByVal ProcedureId As LongInt, _
    ByVal FieldId As LongInt) As Integer
    If FieldId < 1 OrElse FieldId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(FieldId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD OrElse _
           .OwnerId <> ContractSymbols(ProcedureId).OwnerId Then Return 0
        If .VisibilityText = "public" Then Return -1
    End With
    Return MemberConstPrivateScalar(FieldId)
End Function

Function MemberConstPublicConstMethod(ByVal ProcedureId As LongInt) As Integer
    If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(ProcedureId)
        Return (.ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC AndAlso _
            .VisibilityText = "public" AndAlso _
            (.ProcedureAttributes And FBLINT_SEMANTIC_PROC_ATTRIB_METHOD) <> 0 AndAlso _
            (.Attributes And FBLINT_SEMANTIC_FBC_SYMBATTRIB_CONST) <> 0)
    End With
End Function

' -------------------------------------------------------------------------
' Exact receiver paths
' -------------------------------------------------------------------------

Function MemberConstConstFormal(ByVal CallId As LongInt, ByVal ArgumentId As LongInt) As Integer
    If CallId < 1 OrElse CallId > UBound(ContractNodes) OrElse _
       ArgumentId < 1 OrElse ArgumentId > UBound(ContractNodes) Then Return 0
    If ContractNodes(CallId).CallKind <> "direct" OrElse _
       Schema27Property(LTrim(Str(CallId)), "copyback-count") <> "0" Then Return 0
    Dim As LongInt ParameterId = ContractNodes(ArgumentId).SymbolId
    If ParameterId < 1 OrElse ParameterId > UBound(ContractSymbols) OrElse _
       ContractSymbols(ParameterId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM Then Return 0
    Return ((ContractSymbols(ParameterId).DataTypeId And _
        FBLINT_SEMANTIC_DATATYPE_CONST) <> 0)
End Function

Function MemberConstReceiverPath(ByVal NodeId As LongInt, ByVal ProcedureId As LongInt, _
    CallOwners() As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt CurrentId = NodeId, FieldId, ParentId, CallId
    Dim As Integer AddressTaken, FieldSeen
    For Depth As LongInt = 1 To MEMBER_CONST_PARENT_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "member const receiver budget exceeded": Return 0
        If CurrentId < 1 OrElse CurrentId > UBound(ContractNodes) Then _
            FailureText = "member const receiver path is invalid": Return 0
        ParentId = ContractNodes(CurrentId).ParentId
        If ParentId = 0 Then Return (FieldSeen <> 0 AndAlso AddressTaken = 0)
        If ParentId < 1 OrElse ParentId > UBound(ContractNodes) Then _
            FailureText = "member const receiver parent is invalid": Return 0
        With ContractNodes(ParentId)
            Select Case .ClassId
            Case FBLINT_SEMANTIC_NODE_CLASS_CONV, FBLINT_SEMANTIC_NODE_CLASS_DEREF
                If .LeftId <> CurrentId Then _
                    FailureText = "member const unary edge is inconsistent": Return 0
                CurrentId = ParentId
            Case MEMBER_CONST_NODE_FIELD
                If FieldSeen OrElse .LeftId <> CurrentId OrElse _
                   MemberConstFieldReadable(ProcedureId, .SymbolId) = 0 Then Return 0
                FieldSeen = -1: FieldId = .SymbolId: CurrentId = ParentId
            Case FBLINT_SEMANTIC_NODE_CLASS_ADDROF
                If .LeftId <> CurrentId Then _
                    FailureText = "member const address edge is inconsistent": Return 0
                AddressTaken = -1: CurrentId = ParentId
            Case FBLINT_SEMANTIC_NODE_CLASS_ASSIGN
                If .LeftId = CurrentId Then Return 0
                If .RightId <> CurrentId Then _
                    FailureText = "member const assignment edge is inconsistent": Return 0
                If AddressTaken Then Return 0
                CurrentId = ParentId
            Case MEMBER_CONST_NODE_ARGUMENT
                If .LeftId <> CurrentId Then _
                    FailureText = "member const argument value is inconsistent": Return 0
                CallId = NativeArgumentCall(ParentId, CallOwners(), WorkLeft, FailureText)
                If Len(FailureText) OrElse CallId = 0 Then Return 0
                If FieldSeen Then
                    Dim As LongInt FieldTargetId = ContractNodes(CallId).SymbolId
                    If ContractNodes(CallId).CallKind = "direct" AndAlso _
                       FieldTargetId > 0 AndAlso _
                       FieldTargetId <= UBound(ContractSymbols) AndAlso _
                       ContractSymbols(FieldTargetId).ReceiverParameterId = .SymbolId Then _
                        Return MemberConstPublicConstMethod(FieldTargetId)
                    If AddressTaken = 0 AndAlso _
                       MemorySemanticByValue(ParentId, CallId, WorkLeft) Then Return -1
                    Return MemberConstConstFormal(CallId, ParentId)
                End If
                Dim As LongInt TargetId = ContractNodes(CallId).SymbolId
                If ContractNodes(CallId).CallKind <> "direct" OrElse _
                   TargetId < 1 OrElse TargetId > UBound(ContractSymbols) OrElse _
                   (ContractSymbols(TargetId).ReceiverParameterId <> .SymbolId AndAlso _
                    MemberConstConstFormal(CallId, ParentId) = 0) Then Return 0
                If ContractSymbols(TargetId).ReceiverParameterId = .SymbolId Then _
                    Return MemberConstPublicConstMethod(TargetId)
                Return -1
            Case Else
                ' Arithmetic, comparisons and result conversions consume a
                ' field value without obtaining writable access to its owner.
                If AddressTaken Then Return 0
                CurrentId = ParentId
            End Select
        End With
    Next Depth
    FailureText = "member const receiver path depth exceeded"
    Return 0
End Function

' -------------------------------------------------------------------------
' Original declaration sites
' -------------------------------------------------------------------------

Function MemberConstSite(ByVal DefinitionRow As LongInt, ByVal ProcedureId As LongInt, _
    ByRef SitePath As String, ByRef SiteLine As LongInt, _
    ByRef SiteColumn As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    If UnusedArgumentSite(DefinitionRow, SitePath, SiteLine, SiteColumn) = 0 Then Return 0
    Dim As LongInt DeclarationLink = ContractSymbols(ProcedureId).FirstDeclaration
    Dim As LongInt Matches, Index
    Do While DeclarationLink > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then _
            FailureText = "member const source-site budget exceeded": Return 0
        Index = DeclarationLink - 1
        If Index < 0 OrElse Index >= ContractDeclarationCount Then Return 0
        With ContractDeclarations(Index)
            If ComparablePath(.SourcePath) = ComparablePath(SitePath) AndAlso _
               .LineNumber = SiteLine Then
                SiteColumn = .StartColumn: Matches += 1
            End If
            DeclarationLink = .NextDeclaration
        End With
    Loop
    Return (Matches = 1)
End Function

' -------------------------------------------------------------------------
' Complete-model analysis and atomic publication
' -------------------------------------------------------------------------

Sub RunMemberConstChecks(ByRef RootPath As String)
    If SelectedRuleCount = 0 OrElse _
       RuleIsEnabled("FBL-METH-009", "method") = 0 OrElse _
       Options.SemanticAnalysis = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: member const requires complete compiler facts for " + RootPath
        Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), _
           "procedure-typing-inputs"), 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: original member declarations are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal

    Dim As LongInt CallOwners()
    ReDim CallOwners(0 To UBound(ContractNodes))
    Dim As LongInt WorkLeft = MEMBER_CONST_WORK_LIMIT
    Dim As LongInt SymbolId, CandidateSlot
    Dim As String FailureText
    Dim As SemanticNativeActionIndex Actions
    If SemanticNativeActionsBuild(Actions, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    ReDim As LongInt PrototypeCounts(0 To UBound(ContractSymbols))
    ReDim As LongInt DefinitionCounts(0 To UBound(ContractSymbols))
    ReDim As LongInt PrototypeRows(0 To UBound(ContractSymbols))
    ReDim As LongInt DefinitionRows(0 To UBound(ContractSymbols))
    Dim As LongInt RowIndex = Schema27First("DCL")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "member const declaration budget exceeded": Exit Do
        SymbolId = Schema27Number(RowIndex, 2)
        If SymbolId > 0 AndAlso SymbolId <= UBound(ContractSymbols) Then
            Select Case Schema27Value(RowIndex, 3)
            Case "procedure-prototype"
                PrototypeCounts(SymbolId) += 1: PrototypeRows(SymbolId) = RowIndex
            Case "procedure-definition"
                DefinitionCounts(SymbolId) += 1: DefinitionRows(SymbolId) = RowIndex
            End Select
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    Dim As MemberConstCandidate Candidates(Any)
    ReDim Candidates(0 To 31)
    ReDim As LongInt ReceiverSlots(0 To UBound(ContractSymbols))
    Dim As LongInt CandidateCount
    If Len(FailureText) = 0 Then
        For ProcedureId As LongInt = 1 To UBound(ContractSymbols)
            WorkLeft -= 1
            If WorkLeft < 0 Then FailureText = "member const candidate budget exceeded": Exit For
            If MemberConstProcedureEligible(ProcedureId) = 0 OrElse _
               PrototypeCounts(ProcedureId) <> 1 OrElse _
               DefinitionCounts(ProcedureId) <> 1 Then Continue For
            If ReceiverPolicyIdentity(ProcedureId, FailureText) = 0 Then Exit For
            If CandidateCount >= FBLINT_MAX_SEMANTIC_PROCEDURE_SPANS Then _
                FailureText = "member const candidate count exceeded": Exit For
            If CandidateCount > UBound(Candidates) Then _
                ReDim Preserve Candidates(0 To (UBound(Candidates) + 1) * 2)
            With Candidates(CandidateCount)
                .ProcedureId = ProcedureId
                .DefinitionRow = DefinitionRows(ProcedureId)
                .PrototypeRow = PrototypeRows(ProcedureId)
                .ReceiverParameterId = ContractSymbols(ProcedureId).ReceiverParameterId
                .ReceiverVariableId = ContractSymbols(ProcedureId).ReceiverVariableId
                If ReceiverSlots(.ReceiverParameterId) <> 0 OrElse _
                   ReceiverSlots(.ReceiverVariableId) <> 0 Then
                    FailureText = "member const receiver identity is shared": Exit For
                End If
                ReceiverSlots(.ReceiverParameterId) = CandidateCount + 1
                ReceiverSlots(.ReceiverVariableId) = CandidateCount + 1
            End With
            CandidateCount += 1
        Next ProcedureId
    End If

    If Len(FailureText) = 0 Then
        For NodeId As LongInt = 1 To UBound(ContractNodes)
            WorkLeft -= 1
            If WorkLeft < 0 Then FailureText = "member const node budget exceeded": Exit For
            If ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR Then Continue For
            SymbolId = ContractNodes(NodeId).SymbolId
            If SymbolId < 1 OrElse SymbolId > UBound(ReceiverSlots) Then Continue For
            CandidateSlot = ReceiverSlots(SymbolId) - 1
            If CandidateSlot < 0 Then Continue For
            Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
            If PhaseRow = 0 OrElse _
               Schema27Number(PhaseRow, 2) <> Candidates(CandidateSlot).ProcedureId Then
                FailureText = "member const receiver phase is inconsistent": Exit For
            End If
            Candidates(CandidateSlot).ReceiverUsed = -1
            If MemberConstReceiverPath(NodeId, Candidates(CandidateSlot).ProcedureId, _
               CallOwners(), WorkLeft, FailureText) = 0 Then
                If Len(FailureText) Then Exit For
                Candidates(CandidateSlot).UnsafeUse = -1
            End If
        Next NodeId
    End If
    SemanticNativeActionsReset Actions
    If Len(FailureText) Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    Dim As FormalSpanFinding Pending(Any)
    Dim As String Messages(Any)
    ReDim Pending(0 To 31): ReDim Messages(0 To 31)
    Dim As LongInt PendingCount
    For CandidateSlot = 0 To CandidateCount - 1
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "member const publication budget exceeded": Exit For
        With Candidates(CandidateSlot)
            If .ReceiverUsed = 0 OrElse .UnsafeUse Then Continue For
            If PendingCount >= FBLINT_MAX_SEMANTIC_PROCEDURE_SPANS Then _
                FailureText = "member const finding count exceeded": Exit For
            If PendingCount > UBound(Pending) Then
                ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2)
                ReDim Preserve Messages(0 To UBound(Pending))
            End If
            Dim As LongInt SiteLine, SiteColumn
            If MemberConstSite(.DefinitionRow, .ProcedureId, Pending(PendingCount).Path, _
               SiteLine, SiteColumn, _
               WorkLeft, FailureText) = 0 Then
                If Len(FailureText) Then Exit For
                Continue For
            End If
            If SiteLine < 1 OrElse SiteLine > &h7FFFFFFF OrElse _
               SiteColumn < 1 OrElse SiteColumn > &h7FFFFFFF Then
                FailureText = "member const source location exceeds supported coordinates"
                Exit For
            End If
            Pending(PendingCount).LineNumber = CInt(SiteLine)
            Pending(PendingCount).ColumnNumber = CInt(SiteColumn)
            Dim As String ProcedureName = ContractSymbols(.ProcedureId).NameText
            Pending(PendingCount).NameText = UCase(ProcedureName)
            Messages(PendingCount) = "Compiler-owned receiver paths show that " + _
                ProcedureName + " only reads const-safe state or calls public Const methods; " + _
                "consider declaring both its TYPE prototype and definition Const."
            PendingCount += 1
        End With
    Next CandidateSlot
    If Len(FailureText) Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    Dim As String RuleId = "FBL-METH-009", CategoryText = "method"
    For CandidateSlot = 0 To PendingCount - 1
        ConstantReportAt Pending(CandidateSlot).Path, Pending(CandidateSlot).LineNumber, _
            Pending(CandidateSlot).ColumnNumber, RuleId, Messages(CandidateSlot), CategoryText
    Next CandidateSlot
End Sub

#EndIf
' end of fb_linter_member_const.bi
