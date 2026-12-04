' Project: fb-linter self-assignment path analysis
' File: fb_linter_cxx_self_assignment_rules.bi
' Purpose: Expose concrete pointer-lifetime faults in copy Operator Let bodies.
' Responsibilities: Bind This and the copy source to one abstract object, follow
' native evaluation and control flow, and report release/use ordering defects.
' This file intentionally does NOT warn merely because a guard is absent, infer
' object identity from names, execute user code or rewrite assignment operators.
#Ifndef FB_LINTER_CXX_SELF_ASSIGNMENT_RULES_BI
#Define FB_LINTER_CXX_SELF_ASSIGNMENT_RULES_BI

Const CXX_SELF_ASSIGNMENT_RULE_ID As String = "FBL-ASSIGN-009"
Const CXX_SELF_ASSIGNMENT_RULE_CATEGORY As String = "assign"

Const CXX_SELF_ASSIGNMENT_VALID As UByte = &H01
Const CXX_SELF_ASSIGNMENT_RELEASED As UByte = &H02
Const CXX_SELF_ASSIGNMENT_UNKNOWN As UByte = &H04
Const CXX_SELF_ASSIGNMENT_FINDING_LIMIT As LongInt = 4096
Const CXX_SELF_ASSIGNMENT_CONDITION_LIMIT As Integer = 63
Const CXX_SELF_ASSIGNMENT_PATH_LIMIT As Integer = 32
Const CXX_SELF_ASSIGNMENT_PHASE_BLOCK_LIMIT As LongInt = 16384

Type CxxSelfAssignmentContext
    Blocks(Any) As CompilerControlBlock
    Heads(Any) As LongInt
    NextEdges(Any) As LongInt
    IIfConditions(Any) As UByte
    EligibleFields(Any) As UByte
    EligibleProcedures(Any) As UByte
    UnsafeProcedures(Any) As UByte
    Receivers(Any) As LongInt
    Sources(Any) As LongInt
    ProcedurePhases(Any) As LongInt
    FirstBlocks(Any) As LongInt
    NextBlocks(Any) As LongInt
    BlockOrdinals(Any) As LongInt
    ProcedureBlockCounts(Any) As LongInt
    UnsafePhases(Any) As UByte
    ConditionBits(Any) As ULongInt
    ConditionTrueValues(Any) As UByte
    NodeBindings(Any) As LongInt
    NodeFields(Any) As LongInt
    NodeBases(Any) As UByte
    BindingSymbols(Any) As LongInt
    BindingProcedures(Any) As LongInt
    BindingRoles(Any) As UByte
    ReleaseFields(Any) As LongInt
    ReleaseBindings(Any) As LongInt
    Incoming(Any) As UByte
    Queued(Any) As UByte
    Queue(Any) As LongInt
    FindingReasons(Any) As UByte
    FindingCount As LongInt
End Type

Private Sub CxxSelfAssignmentFailure(ByRef MessageText As String)
    RecordAnalysisFailure MessageText
End Sub

' -------------------------------------------------------------------------
' Exact copy operators, fields and direct member storage
' -------------------------------------------------------------------------

Private Function CxxSelfAssignmentIndexOperators( _
    ByRef Context As CxxSelfAssignmentContext, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer

    For OwnerId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "operator indexing budget exceeded": Return 0
        If ContractSymbols(OwnerId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT OrElse _
           ContractSymbols(OwnerId).OriginText <> "source" Then Continue For

        Dim As LongInt FieldCount, SuspiciousCount
        If UnhandledSelfAssignmentFields(OwnerId, FieldCount, SuspiciousCount, _
           WorkLeft, FailureText) = 0 Then Return 0
        For Ordinal As LongInt = 1 To FieldCount
            WorkLeft -= 1
            Dim As LongInt FieldId = AggregateDeclaredFieldId(OwnerId, Ordinal)
            If WorkLeft < 0 OrElse FieldId < 1 OrElse FieldId > UBound(ContractSymbols) Then _
                FailureText = "pointer field list is invalid": Return 0
            If (ContractSymbols(FieldId).DataTypeId And &H1E0) <> 0 AndAlso _
               ContractSymbols(FieldId).FieldArrayRank = 0 Then Context.EligibleFields(FieldId) = 1
        Next Ordinal

        For Variant As Integer = 0 To 1
            Dim As LongInt ProcedureId = ContractSymbols(OwnerId).CopyAssignmentId
            If Variant Then ProcedureId = ContractSymbols(OwnerId).ConstCopyAssignmentId
            If ProcedureId = 0 OrElse _
               (Variant AndAlso ProcedureId = ContractSymbols(OwnerId).CopyAssignmentId) Then Continue For
            Dim As LongInt ReceiverId, SourceId
            If UnhandledSelfAssignmentProcedure(OwnerId, ProcedureId, _
               ReceiverId, SourceId) = 0 Then Continue For
            Context.EligibleProcedures(ProcedureId) = 1
            Context.Receivers(ProcedureId) = ReceiverId
            Context.Sources(ProcedureId) = SourceId
            If ContractSymbols(ProcedureId).BodyHasOpaqueCode Then
                Context.UnsafeProcedures(ProcedureId) = 1
                TraceLog "self-assignment unsafe opaque body procedure=" + _
                    LTrim(Str(ProcedureId))
            End If
        Next Variant
    Next OwnerId

    Dim As LongInt RowIndex = Schema27First("PH")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "operator phase indexing budget exceeded": Return 0
        Dim As LongInt ProcedureId = Schema27Number(RowIndex, 2)
        If ProcedureId > 0 AndAlso ProcedureId <= UBound(Context.EligibleProcedures) AndAlso _
           Context.EligibleProcedures(ProcedureId) AndAlso _
           Schema27Number(RowIndex, 4) = 1 Then
            If Context.ProcedurePhases(ProcedureId) <> 0 Then _
                FailureText = "copy operator has multiple active phases": Return 0
            Context.ProcedurePhases(ProcedureId) = RowIndex
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    For ProcedureId As LongInt = 1 To UBound(Context.EligibleProcedures)
        If Context.EligibleProcedures(ProcedureId) = 0 Then Continue For
        If Context.ProcedurePhases(ProcedureId) = 0 Then _
            FailureText = "copy operator phase is incomplete": Return 0
        If ObjectInitializationCapabilities(Context.ProcedurePhases(ProcedureId)) = 0 Then _
            FailureText = "copy operator semantic capabilities are incomplete": Return 0
    Next ProcedureId
    Return -1
End Function

Private Function CxxSelfAssignmentMemberBase(ByVal NodeId As LongInt, _
    ByVal ProcedureId As LongInt, ByRef Context As CxxSelfAssignmentContext, _
    ByRef WorkLeft As LongInt) As UByte

    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse _
       ProcedureId < 1 OrElse ProcedureId > UBound(Context.Receivers) OrElse _
       ContractNodes(NodeId).ClassId <> 19 Then Return 0
    Dim As LongInt CurrentId = ContractNodes(NodeId).LeftId
    Dim As Integer Depth
    Do While CurrentId > 0 AndAlso CurrentId <= UBound(ContractNodes)
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then _
            WorkLeft = -1: Return 0
        With ContractNodes(CurrentId)
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
                If .SymbolId = Context.Receivers(ProcedureId) Then Return 1
                If .SymbolId = Context.Sources(ProcedureId) Then Return 2
                Return 0
            End If
            If (.ClassId <> FBLINT_SEMANTIC_NODE_CLASS_DEREF AndAlso _
                .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CONV) OrElse _
               .RightId <> 0 Then Return 0
            CurrentId = .LeftId
        End With
    Loop
    Return 0
End Function

Private Function CxxSelfAssignmentFindMember(ByVal NodeId As LongInt, _
    ByVal ProcedureId As LongInt, ByRef Context As CxxSelfAssignmentContext, _
    ByRef FieldId As LongInt, ByRef BaseKind As UByte, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As Integer

    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then _
        WorkLeft = -1: Return 0
    If ContractNodes(NodeId).ClassId = 19 Then
        Dim As LongInt Candidate = ContractNodes(NodeId).SymbolId
        If Candidate > 0 AndAlso Candidate <= UBound(Context.EligibleFields) AndAlso _
           Context.EligibleFields(Candidate) Then
            Dim As UByte CandidateBase = CxxSelfAssignmentMemberBase( _
                NodeId, ProcedureId, Context, WorkLeft)
            If CandidateBase > 0 Then
                FieldId = Candidate: BaseKind = CandidateBase
                Return -1
            End If
        End If
    End If

    Dim As LongInt FoundField, CandidateField
    Dim As UByte FoundBase, CandidateBase
    If ContractNodes(NodeId).LeftId > 0 Then
        If CxxSelfAssignmentFindMember(ContractNodes(NodeId).LeftId, ProcedureId, _
           Context, FoundField, FoundBase, WorkLeft, Depth + 1) Then
            CandidateField = FoundField: CandidateBase = FoundBase
        End If
    End If
    If ContractNodes(NodeId).RightId > 0 Then
        FoundField = 0: FoundBase = 0
        If CxxSelfAssignmentFindMember(ContractNodes(NodeId).RightId, ProcedureId, _
           Context, FoundField, FoundBase, WorkLeft, Depth + 1) Then
            If CandidateField > 0 AndAlso _
               (CandidateField <> FoundField OrElse CandidateBase <> FoundBase) Then Return 0
            CandidateField = FoundField: CandidateBase = FoundBase
        End If
    End If
    FieldId = CandidateField: BaseKind = CandidateBase
    Return (FieldId > 0)
End Function

' -------------------------------------------------------------------------
' Bindings, releases and evaluation graph
' -------------------------------------------------------------------------

Private Function CxxSelfAssignmentIndexEvaluation( _
    ByRef Context As CxxSelfAssignmentContext, ByRef WorkLeft As LongInt) As Integer

    Dim As LongInt Tails()
    ReDim Tails(0 To UBound(ContractNodes))
    Dim As LongInt RowIndex = Schema27First("EV")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt ParentId = Schema27Number(RowIndex, 1)
        Dim As LongInt ChildId = Schema27Number(RowIndex, 2)
        If ParentId < 1 OrElse ParentId > UBound(Context.Heads) OrElse _
           ChildId < 1 OrElse ChildId > UBound(ContractNodes) Then Return 0
        If Context.Heads(ParentId) = 0 Then
            Context.Heads(ParentId) = RowIndex
        Else
            Context.NextEdges(Tails(ParentId)) = RowIndex
        End If
        Tails(ParentId) = RowIndex
        If Schema27Value(RowIndex, 4) = "condition" AndAlso _
           ContractNodes(ParentId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_IIF Then _
            Context.IIfConditions(ChildId) = 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Private Function CxxSelfAssignmentIndexBindings( _
    ByRef Context As CxxSelfAssignmentContext, ByVal BindingCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    Dim As LongInt RowIndex = Schema27First("B"), BindingId
    Do While RowIndex > 0
        WorkLeft -= 1: BindingId += 1
        If WorkLeft < 0 OrElse BindingId > BindingCount Then _
            FailureText = "binding indexing budget exceeded": Return 0
        Context.BindingSymbols(BindingId) = Schema27Number(RowIndex, 1)
        Context.BindingProcedures(BindingId) = _
            ObjectInitializationBindingProcedure(BindingId)
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If BindingId <> BindingCount Then _
        FailureText = "binding count is incomplete": Return 0

    RowIndex = Schema27First("ACC")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "access-role budget exceeded": Return 0
        BindingId = Schema27Number(RowIndex, 1)
        If BindingId < 1 OrElse BindingId > BindingCount Then _
            FailureText = "access-role binding is invalid": Return 0
        Dim As UByte RoleCode = ObjectInitializationAccessCode( _
            Schema27Value(RowIndex, 2))
        If Context.BindingRoles(BindingId) = 0 Then
            Context.BindingRoles(BindingId) = RoleCode
        ElseIf Context.BindingRoles(BindingId) <> RoleCode Then
            Context.BindingRoles(BindingId) = OBJECT_INITIALIZATION_ACCESS_INVALID
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "binding-link budget exceeded": Return 0
        If Schema27Value(RowIndex, 1) = "node" AndAlso _
           Schema27Value(RowIndex, 3) = "binding" AndAlso _
           Schema27Value(RowIndex, 5) = "source-binding" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            BindingId = Schema27Number(RowIndex, 4)
            If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse _
               BindingId < 1 OrElse BindingId > BindingCount Then _
                FailureText = "source binding link is invalid": Return 0
            Dim As LongInt ProcedureId = Context.BindingProcedures(BindingId)
            Dim As LongInt SymbolId = Context.BindingSymbols(BindingId)
            If ProcedureId > 0 AndAlso ProcedureId <= UBound(Context.EligibleProcedures) AndAlso _
               Context.EligibleProcedures(ProcedureId) AndAlso _
               SymbolId > 0 AndAlso SymbolId <= UBound(Context.EligibleFields) AndAlso _
               Context.EligibleFields(SymbolId) Then
                If ContractNodes(NodeId).ClassId <> 19 OrElse _
                   ContractNodes(NodeId).SymbolId <> SymbolId OrElse _
                   Context.BindingRoles(BindingId) = 0 OrElse _
                   Context.BindingRoles(BindingId) = OBJECT_INITIALIZATION_ACCESS_INVALID Then _
                    FailureText = "pointer-field binding is incomplete": Return 0
                Dim As UByte BaseKind = CxxSelfAssignmentMemberBase( _
                    NodeId, ProcedureId, Context, WorkLeft)
                If BaseKind > 0 Then
                    If Context.NodeBindings(NodeId) <> 0 AndAlso _
                       Context.NodeBindings(NodeId) <> BindingId Then _
                        FailureText = "pointer-field node has conflicting bindings": Return 0
                    Context.NodeBindings(NodeId) = BindingId
                    Context.NodeFields(NodeId) = SymbolId
                    Context.NodeBases(NodeId) = BaseKind
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Private Function CxxSelfAssignmentSetRelease(ByVal RootId As LongInt, _
    ByVal FieldId As LongInt, ByVal BindingId As LongInt, _
    ByRef Context As CxxSelfAssignmentContext, _
    ByRef FailureText As String) As Integer

    If RootId < 1 OrElse RootId > UBound(Context.ReleaseFields) OrElse _
       FieldId < 1 OrElse BindingId < 1 Then _
        FailureText = "release identity is invalid": Return 0
    If Context.ReleaseFields(RootId) <> 0 AndAlso _
       (Context.ReleaseFields(RootId) <> FieldId OrElse _
        Context.ReleaseBindings(RootId) <> BindingId) Then _
        FailureText = "release root contains conflicting fields": Return 0
    Context.ReleaseFields(RootId) = FieldId
    Context.ReleaseBindings(RootId) = BindingId
    Return -1
End Function

Private Function CxxSelfAssignmentIndexReleases( _
    ByRef Context As CxxSelfAssignmentContext, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer

    Dim As UByte ReleaseExpressions()
    ReDim ReleaseExpressions(0 To FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES)
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "release-property budget exceeded": Return 0
        If Schema27Value(RowIndex, 1) = "expression" AndAlso _
           Schema27Value(RowIndex, 3) = "memory-release-kind" Then
            Dim As LongInt ExpressionId = Schema27Number(RowIndex, 2)
            If ExpressionId < 1 OrElse ExpressionId > UBound(ReleaseExpressions) Then _
                FailureText = "release expression identity is invalid": Return 0
            ReleaseExpressions(ExpressionId) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "release-link budget exceeded": Return 0
        If Schema27Value(RowIndex, 1) = "node" AndAlso _
           Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            Dim As LongInt ExpressionId = Schema27Number(RowIndex, 4)
            If ExpressionId > 0 AndAlso ExpressionId <= UBound(ReleaseExpressions) AndAlso _
               ReleaseExpressions(ExpressionId) AndAlso NodeId > 0 AndAlso _
               NodeId <= UBound(Context.NodeFields) AndAlso _
               Context.NodeFields(NodeId) > 0 Then
                Dim As LongInt RootId = ContractNodes(NodeId).RootId
                If CxxSelfAssignmentSetRelease(RootId, Context.NodeFields(NodeId), _
                   Context.NodeBindings(NodeId), Context, FailureText) = 0 Then Return 0
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "raw-release budget exceeded": Return 0
        If MemorySemanticCall(NodeId) <> 2 Then Continue For
        Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
        Dim As LongInt ProcedureId = Schema27Number(PhaseRow, 2)
        If ProcedureId < 1 OrElse ProcedureId > UBound(Context.EligibleProcedures) OrElse _
           Context.EligibleProcedures(ProcedureId) = 0 Then Continue For
        Dim As LongInt ArgumentId = MemorySizeArgument(NodeId, 0, WorkLeft)
        Dim As LongInt FieldId
        Dim As UByte BaseKind
        If CxxSelfAssignmentFindMember(ArgumentId, ProcedureId, Context, _
           FieldId, BaseKind, WorkLeft) = 0 Then
            Context.UnsafeProcedures(ProcedureId) = 1
            Continue For
        End If
        Dim As LongInt BindingId = Context.NodeBindings(ArgumentId)
        If BindingId = 0 Then
            Dim As LongInt SearchId = ArgumentId
            Do While SearchId > 0 AndAlso SearchId <= UBound(ContractNodes)
                If Context.NodeBindings(SearchId) > 0 Then _
                    BindingId = Context.NodeBindings(SearchId): Exit Do
                SearchId = ContractNodes(SearchId).LeftId
            Loop
        End If
        If BindingId = 0 OrElse _
           CxxSelfAssignmentSetRelease(ContractNodes(NodeId).RootId, FieldId, _
               BindingId, Context, FailureText) = 0 Then Return 0
    Next NodeId
    Return -1
End Function

' -------------------------------------------------------------------------
' Self-alias condition and path-state evaluation
' -------------------------------------------------------------------------

Private Function CxxSelfAssignmentObjectIdentity(ByVal NodeId As LongInt, _
    ByVal ProcedureId As LongInt, ByRef Context As CxxSelfAssignmentContext, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As UByte

    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then _
        WorkLeft = -1: Return 0
    With ContractNodes(NodeId)
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
            If .SymbolId = Context.Receivers(ProcedureId) Then Return 1
            If .SymbolId = Context.Sources(ProcedureId) Then Return 2
            Return 0
        End If
        If .RightId <> 0 Then Return 0
        Select Case .ClassId
        Case FBLINT_SEMANTIC_NODE_CLASS_CONV, _
             FBLINT_SEMANTIC_NODE_CLASS_ADDROF, _
             FBLINT_SEMANTIC_NODE_CLASS_DEREF, _
             FBLINT_SEMANTIC_NODE_CLASS_UOP
            Return CxxSelfAssignmentObjectIdentity(.LeftId, ProcedureId, _
                Context, WorkLeft, Depth + 1)
        End Select
    End With
    Return 0
End Function

Private Function CxxSelfAssignmentAliasTruth(ByVal NodeId As LongInt, _
    ByVal ProcedureId As LongInt, ByRef Context As CxxSelfAssignmentContext, _
    ByRef WorkLeft As LongInt) As Integer

    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse _
       ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_BOP Then Return 0
    Dim As String OperatorText = ContractNodes(NodeId).OperatorText
    If OperatorText <> "equal" AndAlso OperatorText <> "not-equal" Then Return 0
    Dim As UByte LeftObject = CxxSelfAssignmentObjectIdentity( _
        ContractNodes(NodeId).LeftId, ProcedureId, Context, WorkLeft)
    Dim As UByte RightObject = CxxSelfAssignmentObjectIdentity( _
        ContractNodes(NodeId).RightId, ProcedureId, Context, WorkLeft)
    If Not ((LeftObject = 1 AndAlso RightObject = 2) OrElse _
            (LeftObject = 2 AndAlso RightObject = 1)) Then Return 0
    If OperatorText = "equal" Then Return 1
    Return 2
End Function

Private Sub CxxSelfAssignmentStage(ByVal BindingId As LongInt, _
    ByVal Reason As UByte, ByRef Context As CxxSelfAssignmentContext, _
    ByRef WorkLeft As LongInt)

    WorkLeft -= 1
    If WorkLeft < 0 OrElse BindingId < 1 OrElse _
       BindingId > UBound(Context.FindingReasons) Then WorkLeft = -1: Exit Sub
    If Context.FindingReasons(BindingId) = 0 Then
        Context.FindingReasons(BindingId) = Reason
        Context.FindingCount += 1
        If Context.FindingCount > CXX_SELF_ASSIGNMENT_FINDING_LIMIT Then WorkLeft = -1
    End If
End Sub

Private Function CxxSelfAssignmentApplyNode(ByVal NodeId As LongInt, _
    ByVal TargetFieldId As LongInt, ByVal Incoming As UByte, _
    ByRef Context As CxxSelfAssignmentContext, ByRef WorkLeft As LongInt) As UByte

    If NodeId < 1 OrElse NodeId > UBound(Context.NodeFields) Then _
        WorkLeft = -1: Return 0
    If Context.NodeFields(NodeId) <> TargetFieldId OrElse _
       Context.NodeBases(NodeId) = 0 Then Return Incoming
    Dim As LongInt BindingId = Context.NodeBindings(NodeId)
    Select Case Context.BindingRoles(BindingId)
    Case OBJECT_INITIALIZATION_ACCESS_READ
        If Incoming And CXX_SELF_ASSIGNMENT_RELEASED Then _
            CxxSelfAssignmentStage BindingId, 1, Context, WorkLeft
        Return Incoming
    Case OBJECT_INITIALIZATION_ACCESS_WRITE
        Return CXX_SELF_ASSIGNMENT_VALID
    Case OBJECT_INITIALIZATION_ACCESS_READ_WRITE
        If Incoming And CXX_SELF_ASSIGNMENT_RELEASED Then _
            CxxSelfAssignmentStage BindingId, 1, Context, WorkLeft
        Return CXX_SELF_ASSIGNMENT_UNKNOWN
    Case OBJECT_INITIALIZATION_ACCESS_ADDRESS, OBJECT_INITIALIZATION_ACCESS_BYREF
        Return CXX_SELF_ASSIGNMENT_UNKNOWN
    End Select
    WorkLeft = -1
    Return 0
End Function

Private Function CxxSelfAssignmentEvaluate(ByVal NodeId As LongInt, _
    ByVal TargetFieldId As LongInt, ByVal ProcedureId As LongInt, _
    ByVal Incoming As UByte, ByRef Context As CxxSelfAssignmentContext, _
    ByRef TrueStates As UByte, ByRef FalseStates As UByte, _
    ByVal KnownTrueMask As ULongInt, ByVal KnownFalseMask As ULongInt, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As UByte

    TrueStates = Incoming: FalseStates = Incoming
    If Incoming = 0 Then Return 0
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then _
        WorkLeft = -1: Return 0
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then _
        WorkLeft = -1: Return 0

    If NodeId = ContractNodes(NodeId).RootId AndAlso _
       Context.ReleaseFields(NodeId) = TargetFieldId Then
        If Incoming And CXX_SELF_ASSIGNMENT_RELEASED Then _
            CxxSelfAssignmentStage Context.ReleaseBindings(NodeId), 2, Context, WorkLeft
        TrueStates = CXX_SELF_ASSIGNMENT_RELEASED
        FalseStates = CXX_SELF_ASSIGNMENT_RELEASED
        Return CXX_SELF_ASSIGNMENT_RELEASED
    End If

    Dim As UByte State = Incoming, ChildTrue, ChildFalse
    Dim As LongInt EdgeRow = Context.Heads(NodeId)
    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_IIF Then
        Dim As LongInt ConditionId, TrueId, FalseId
        Do While EdgeRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Return 0
            Select Case Schema27Value(EdgeRow, 4)
            Case "condition": ConditionId = Schema27Number(EdgeRow, 2)
            Case "true": TrueId = Schema27Number(EdgeRow, 2)
            Case "false": FalseId = Schema27Number(EdgeRow, 2)
            End Select
            EdgeRow = Context.NextEdges(EdgeRow)
        Loop
        If ConditionId < 1 OrElse TrueId < 1 OrElse FalseId < 1 Then _
            WorkLeft = -1: Return 0
        State = CxxSelfAssignmentEvaluate(ConditionId, TargetFieldId, _
            ProcedureId, State, Context, ChildTrue, ChildFalse, _
            KnownTrueMask, KnownFalseMask, WorkLeft, Depth + 1)
        ' IIF lowers its condition as a branch to the false arm. Keep the
        ' source truth alternatives aligned with the true and false EV arms.
        Dim As UByte TrueInput = State, FalseInput = State
        If ContractNodes(ConditionId).BranchTargetId > 0 AndAlso _
           ContractNodes(ConditionId).BranchTargetId = _
           ContractNodes(NodeId).ConditionalFalseTargetId Then
            TrueInput = ChildFalse: FalseInput = ChildTrue
        End If
        Dim As ULongInt TrueKnownTrue = KnownTrueMask
        Dim As ULongInt TrueKnownFalse = KnownFalseMask
        Dim As ULongInt FalseKnownTrue = KnownTrueMask
        Dim As ULongInt FalseKnownFalse = KnownFalseMask
        Dim As ULongInt ConditionBit = Context.ConditionBits(ConditionId)
        If ConditionBit <> 0 Then
            Dim As Integer TruePredicate = _
                Context.ConditionTrueValues(ConditionId)
            If ContractNodes(ConditionId).BranchTargetId > 0 AndAlso _
               ContractNodes(ConditionId).BranchTargetId = _
               ContractNodes(NodeId).ConditionalFalseTargetId Then _
                TruePredicate = Not TruePredicate
            If TruePredicate Then
                If TrueKnownFalse And ConditionBit Then TrueInput = 0
                TrueKnownTrue Or= ConditionBit
                If FalseKnownTrue And ConditionBit Then FalseInput = 0
                FalseKnownFalse Or= ConditionBit
            Else
                If TrueKnownTrue And ConditionBit Then TrueInput = 0
                TrueKnownFalse Or= ConditionBit
                If FalseKnownFalse And ConditionBit Then FalseInput = 0
                FalseKnownTrue Or= ConditionBit
            End If
        End If
        Dim As UByte TrueOutput = CxxSelfAssignmentEvaluate(TrueId, _
            TargetFieldId, ProcedureId, TrueInput, Context, TrueStates, _
            FalseStates, TrueKnownTrue, TrueKnownFalse, WorkLeft, Depth + 1)
        Dim As UByte SavedTrue = TrueStates, SavedFalse = FalseStates
        Dim As UByte FalseTrue, FalseFalse
        Dim As UByte FalseOutput = CxxSelfAssignmentEvaluate(FalseId, _
            TargetFieldId, ProcedureId, FalseInput, Context, FalseTrue, _
            FalseFalse, FalseKnownTrue, FalseKnownFalse, WorkLeft, Depth + 1)
        TrueStates = SavedTrue Or FalseTrue
        FalseStates = SavedFalse Or FalseFalse
        Return TrueOutput Or FalseOutput
    End If

    Do While EdgeRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        State = CxxSelfAssignmentEvaluate(Schema27Number(EdgeRow, 2), _
            TargetFieldId, ProcedureId, State, Context, ChildTrue, _
            ChildFalse, KnownTrueMask, KnownFalseMask, WorkLeft, Depth + 1)
        EdgeRow = Context.NextEdges(EdgeRow)
    Loop
    State = CxxSelfAssignmentApplyNode(NodeId, TargetFieldId, State, Context, WorkLeft)
    TrueStates = State: FalseStates = State

    Dim As Integer AliasTruth = CxxSelfAssignmentAliasTruth( _
        NodeId, ProcedureId, Context, WorkLeft)
    If AliasTruth = 1 Then
        FalseStates = 0
    ElseIf AliasTruth = 2 Then
        TrueStates = 0
    Else
        Dim As ULongInt Magnitude
        Dim As Integer NegativeValue
        If MemorySizeInteger(NodeId, Magnitude, NegativeValue) Then
            If Magnitude = 0 Then TrueStates = 0 Else FalseStates = 0
        End If
    End If
    Return State
End Function

Private Function CxxSelfAssignmentConditionVariable(ByVal NodeId As LongInt, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As LongInt

    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then _
        WorkLeft = -1: Return 0
    With ContractNodes(NodeId)
        If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR Then Return .SymbolId
        If .RightId <> 0 OrElse .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CONV Then Return 0
        Return CxxSelfAssignmentConditionVariable(.LeftId, WorkLeft, Depth + 1)
    End With
End Function

Private Function CxxSelfAssignmentIndexConditionNode(ByVal NodeId As LongInt, _
    ByVal ProcedureId As LongInt, ByRef Context As CxxSelfAssignmentContext, _
    Symbols() As LongInt, Magnitudes() As ULongInt, Negatives() As UByte, _
    ByRef ConditionCount As Integer, ByRef WorkLeft As LongInt) As Integer

    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse _
       ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_BOP OrElse _
       (ContractNodes(NodeId).OperatorText <> "equal" AndAlso _
        ContractNodes(NodeId).OperatorText <> "not-equal") Then Return 0
    Dim As LongInt SymbolId = CxxSelfAssignmentConditionVariable( _
        ContractNodes(NodeId).LeftId, WorkLeft)
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If SymbolId > 0 Then
        If MemorySizeInteger(ContractNodes(NodeId).RightId, _
           Magnitude, NegativeValue) = 0 Then SymbolId = 0
    Else
        SymbolId = CxxSelfAssignmentConditionVariable( _
            ContractNodes(NodeId).RightId, WorkLeft)
        If SymbolId > 0 AndAlso _
           MemorySizeInteger(ContractNodes(NodeId).LeftId, _
               Magnitude, NegativeValue) = 0 Then SymbolId = 0
    End If
    If WorkLeft < 0 OrElse SymbolId = 0 Then Return 0
    Dim As Integer ConditionIndex
    Do While ConditionIndex < ConditionCount
        If Symbols(ConditionIndex) = SymbolId AndAlso _
           Magnitudes(ConditionIndex) = Magnitude AndAlso _
           Negatives(ConditionIndex) = Abs(NegativeValue <> 0) Then Exit Do
        ConditionIndex += 1
    Loop
    If ConditionIndex = ConditionCount Then
        If ConditionCount >= CXX_SELF_ASSIGNMENT_CONDITION_LIMIT Then
            Context.UnsafeProcedures(ProcedureId) = 1
            Return -1
        End If
        Symbols(ConditionIndex) = SymbolId
        Magnitudes(ConditionIndex) = Magnitude
        Negatives(ConditionIndex) = Abs(NegativeValue <> 0)
        ConditionCount += 1
    End If
    Context.ConditionBits(NodeId) = CULngInt(1) Shl ConditionIndex
    Context.ConditionTrueValues(NodeId) = _
        Abs(ContractNodes(NodeId).OperatorText = "equal")
    Return 1
End Function

Private Sub CxxSelfAssignmentIndexConditions(ByVal ProcedureId As LongInt, _
    ByRef Context As CxxSelfAssignmentContext, ByRef WorkLeft As LongInt)

    Dim As LongInt Symbols(0 To CXX_SELF_ASSIGNMENT_CONDITION_LIMIT - 1)
    Dim As ULongInt Magnitudes(0 To CXX_SELF_ASSIGNMENT_CONDITION_LIMIT - 1)
    Dim As UByte Negatives(0 To CXX_SELF_ASSIGNMENT_CONDITION_LIMIT - 1)
    Dim As Integer ConditionCount, UnsupportedCount, IndexResult
    Dim As LongInt PhaseRow = Context.ProcedurePhases(ProcedureId)
    Dim As LongInt Slot = Context.FirstBlocks(PhaseRow)
    Do While Slot > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Dim As LongInt NodeId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
        If NodeId > 0 AndAlso NodeId <= UBound(ContractNodes) AndAlso _
           ContractNodes(NodeId).BranchTargetId > 0 Then
            IndexResult = CxxSelfAssignmentIndexConditionNode(NodeId, _
                ProcedureId, Context, Symbols(), Magnitudes(), Negatives(), _
                ConditionCount, WorkLeft)
            If IndexResult < 0 Then Exit Sub
            If IndexResult = 0 Then UnsupportedCount += 1
        End If
        Slot = Context.NextBlocks(Slot)
    Loop
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        If Context.IIfConditions(NodeId) = 0 OrElse _
           Context.ConditionBits(NodeId) <> 0 Then Continue For
        Dim As LongInt NodePhase = MemorySemanticPhase(NodeId)
        If NodePhase = 0 OrElse Schema27Number(NodePhase, 2) <> ProcedureId Then _
            Continue For
        IndexResult = CxxSelfAssignmentIndexConditionNode(NodeId, _
            ProcedureId, Context, Symbols(), Magnitudes(), Negatives(), _
            ConditionCount, WorkLeft)
        If IndexResult < 0 Then Exit Sub
        If IndexResult = 0 Then UnsupportedCount += 1
    Next NodeId
    ' One unmodeled choice is still represented by both CFG arms. Two such
    ' choices could be correlated in a way this finite domain cannot disprove.
    If UnsupportedCount > 1 Then Context.UnsafeProcedures(ProcedureId) = 1
End Sub

Private Sub CxxSelfAssignmentQueuePath(ByVal TargetSlot As LongInt, _
    ByVal State As UByte, ByVal TrueMask As ULongInt, _
    ByVal FalseMask As ULongInt, PathCounts() As UByte, _
    PathStates() As UByte, PathTrueMasks() As ULongInt, _
    PathFalseMasks() As ULongInt, ByRef Context As CxxSelfAssignmentContext, _
    ByRef WriteIndex As LongInt, ByRef QueueCount As LongInt, _
    ByRef WorkLeft As LongInt)

    If State = 0 OrElse (TrueMask And FalseMask) <> 0 Then Exit Sub
    If TargetSlot < 1 OrElse TargetSlot > UBound(Context.BlockOrdinals) Then _
        WorkLeft = -1: Exit Sub
    Dim As LongInt BlockOrdinal = Context.BlockOrdinals(TargetSlot)
    If BlockOrdinal < 1 OrElse BlockOrdinal > UBound(PathCounts) Then _
        WorkLeft = -1: Exit Sub
    Dim As LongInt BaseIndex = _
        (BlockOrdinal - 1) * CXX_SELF_ASSIGNMENT_PATH_LIMIT
    Dim As UByte StateBit = CXX_SELF_ASSIGNMENT_VALID
    Do While StateBit <= CXX_SELF_ASSIGNMENT_UNKNOWN
        If State And StateBit Then
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit Sub
            Dim As Integer PathIndex
            Do While PathIndex < PathCounts(BlockOrdinal)
                Dim As LongInt StorageIndex = BaseIndex + PathIndex
                If PathStates(StorageIndex) = StateBit AndAlso _
                   PathTrueMasks(StorageIndex) = TrueMask AndAlso _
                   PathFalseMasks(StorageIndex) = FalseMask Then Exit Do
                PathIndex += 1
            Loop
            If PathIndex = PathCounts(BlockOrdinal) Then
                If PathIndex >= CXX_SELF_ASSIGNMENT_PATH_LIMIT Then _
                    WorkLeft = -1: Exit Sub
                Dim As LongInt StorageIndex = BaseIndex + PathIndex
                PathStates(StorageIndex) = StateBit
                PathTrueMasks(StorageIndex) = TrueMask
                PathFalseMasks(StorageIndex) = FalseMask
                PathCounts(BlockOrdinal) += 1
                If Context.Queued(TargetSlot) = 0 Then
                    If QueueCount > UBound(Context.Queue) Then _
                        WorkLeft = -1: Exit Sub
                    Context.Queue(WriteIndex) = TargetSlot
                    WriteIndex = (WriteIndex + 1) Mod (UBound(Context.Queue) + 1)
                    QueueCount += 1: Context.Queued(TargetSlot) = 1
                End If
            End If
        End If
        StateBit Shl= 1
    Loop
End Sub

Private Sub CxxSelfAssignmentFollowEdges(ByVal Slot As LongInt, _
    ByVal State As UByte, ByVal TrueStates As UByte, _
    ByVal FalseStates As UByte, ByVal TrueMask As ULongInt, _
    ByVal FalseMask As ULongInt, PathCounts() As UByte, _
    PathStates() As UByte, PathTrueMasks() As ULongInt, _
    PathFalseMasks() As ULongInt, ByRef Context As CxxSelfAssignmentContext, _
    ByRef WriteIndex As LongInt, ByRef QueueCount As LongInt, _
    ByRef WorkLeft As LongInt)

    If Context.Blocks(Slot).Terminates Then Exit Sub
    Dim As LongInt RootId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
    Dim As LongInt EdgeRow = Context.Blocks(Slot).FirstEdge
    Do While EdgeRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Dim As String KindText = Schema27Value(EdgeRow, 4)
        Dim As UByte EdgeState = State
        Dim As ULongInt EdgeTrueMask = TrueMask, EdgeFalseMask = FalseMask
        If ContractNodes(RootId).BranchTargetId > 0 Then
            If KindText = "conditional-label" Then EdgeState = TrueStates
            If KindText = "fallthrough" Then EdgeState = FalseStates
            Dim As ULongInt ConditionBit = Context.ConditionBits(RootId)
            If ConditionBit <> 0 AndAlso _
               (KindText = "conditional-label" OrElse KindText = "fallthrough") Then
                Dim As Integer PredicateValue = Abs(KindText = "conditional-label")
                If Context.ConditionTrueValues(RootId) = 0 Then PredicateValue = Not PredicateValue
                If PredicateValue Then
                    If EdgeFalseMask And ConditionBit Then EdgeState = 0
                    EdgeTrueMask Or= ConditionBit
                Else
                    If EdgeTrueMask And ConditionBit Then EdgeState = 0
                    EdgeFalseMask Or= ConditionBit
                End If
            End If
        End If
        If Schema20Choice(KindText, _
           "|label|conditional-label|fallthrough|case-label|default-label|") <> 0 Then _
            CxxSelfAssignmentQueuePath Schema27Rows(EdgeRow).WorkValue, EdgeState, _
                EdgeTrueMask, EdgeFalseMask, PathCounts(), PathStates(), _
                PathTrueMasks(), PathFalseMasks(), Context, WriteIndex, _
                QueueCount, WorkLeft
        EdgeRow = Schema27Rows(EdgeRow).WorkCount
    Loop
End Sub

Private Function CxxSelfAssignmentModeledReleaseFlow(ByVal Slot As LongInt, _
    ByRef Context As CxxSelfAssignmentContext) As Integer

    If Slot < 1 OrElse Slot > UBound(Context.Blocks) Then Return 0
    With Context.Blocks(Slot)
        Dim As LongInt RootId = Schema27Number(.NodeRow, 1)
        If .HasOpaqueFlow = 0 OrElse .HasEmbeddedAssembly <> 0 OrElse _
           .EmbeddedTable <> 0 OrElse .EmbeddedFlows <> 1 OrElse _
           .EmbeddedBound < 1 OrElse .KindText <> "sequence" Then Return 0
        If RootId < 1 OrElse RootId > UBound(Context.ReleaseFields) OrElse _
           Context.ReleaseFields(RootId) = 0 OrElse _
           Context.ReleaseBindings(RootId) = 0 Then Return 0
        Dim As LongInt BoundId = Schema27Number(.EmbeddedBound, 1)
        If BoundId < 1 OrElse BoundId > UBound(ContractNodes) OrElse _
           ContractNodes(BoundId).RootId <> RootId OrElse _
           ContractNodes(BoundId).BranchTargetId = 0 Then Return 0
    End With
    Return -1
End Function

' A primitive scalar NEW contains one compiler null test around initialization.
' Its successful allocation path evaluates the original initializer before the
' final field write. Treat that exact private guard as modeled flow, while
' leaving user transfers, constructor bodies and array loops opaque.
Private Function CxxSelfAssignmentModeledNewFlow(ByVal Slot As LongInt, _
    ByRef Context As CxxSelfAssignmentContext, ByRef WorkLeft As LongInt) As Integer

    WorkLeft -= 1
    If WorkLeft < 0 OrElse Slot < 1 OrElse Slot > UBound(Context.Blocks) Then Return 0
    With Context.Blocks(Slot)
        If .HasOpaqueFlow = 0 OrElse .HasEmbeddedAssembly <> 0 OrElse _
           .EmbeddedTable <> 0 OrElse .EmbeddedFlows <> 1 OrElse _
           .EmbeddedBound < 1 OrElse _
           (.KindText <> "sequence" AndAlso .KindText <> "assignment") Then Return 0
        Dim As LongInt RootId = Schema27Number(.NodeRow, 1)
        Dim As LongInt BoundId = Schema27Number(.EmbeddedBound, 1)
        If BoundId < 1 OrElse BoundId > UBound(ContractNodes) Then Return 0
        With ContractNodes(BoundId)
            If .RootId <> RootId OrElse .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_BOP OrElse _
               .OperatorText <> "equal" OrElse .BranchTargetId < 1 OrElse _
               .LeftId < 1 OrElse .LeftId > UBound(ContractNodes) OrElse _
               .RightId < 1 OrElse .RightId > UBound(ContractNodes) Then Return 0
            ' MemorySemanticVariable deliberately accepts source locals only.
            ' This guard belongs to NEW's compiler temporary, so inspect the
            ' exact zero-offset variable without changing that shared contract.
            Dim As LongInt TemporaryNode = MemorySemanticUnwrap(.LeftId, WorkLeft)
            If TemporaryNode < 1 OrElse TemporaryNode > UBound(ContractNodes) Then Return 0
            If ContractNodes(TemporaryNode).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse _
               ContractNodes(TemporaryNode).ByteOffset <> 0 Then Return 0
            Dim As LongInt TemporaryId = ContractNodes(TemporaryNode).SymbolId
            If TemporaryId < 1 OrElse TemporaryId > UBound(ContractSymbols) Then Return 0
            If ContractSymbols(TemporaryId).OriginText <> "compiler" OrElse _
               ContractSymbols(TemporaryId).StorageText <> "local" OrElse _
               ContractSymbols(TemporaryId).OwnerId <> .OwnerId OrElse _
               (ContractSymbols(TemporaryId).Attributes And CONTRACT_SYMBOL_ATTRIB_REF) OrElse _
               ContractNodes(.RightId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CONST OrElse _
               Schema20Choice(ContractNodes(.RightId).ConstantKey, "|signed:0|unsigned:0|") = 0 Then Return 0
            Dim As LongInt TargetRow = Schema27Find("T", LTrim(Str(.BranchTargetId)))
            If TargetRow = 0 OrElse Schema27Value(TargetRow, 3) <> "label" OrElse _
               Schema27Value(TargetRow, 18) <> "compiler" OrElse _
               Schema27Number(TargetRow, 8) <> .OwnerId Then Return 0
            Dim As String TemporaryText = LTrim(Str(TemporaryId))
            If Schema27Value(Schema27Find("K", "symbol", TemporaryText, "memory-new-kind"), 4) <> "scalar" OrElse _
               Schema27Value(Schema27Find("K", "symbol", TemporaryText, "memory-new-placement"), 4) <> "0" OrElse _
               Schema27Value(Schema27Find("K", "symbol", TemporaryText, "memory-new-elements"), 4) <> "1" OrElse _
               Schema27Value(Schema27Find("K", "symbol", TemporaryText, "memory-new-subtype"), 4) <> "0" Then Return 0
            Dim As LongInt Dtype = Schema27Number(Schema27Find("K", "symbol", TemporaryText, "memory-new-dtype"), 4)
            If ExpressionReceiptNumericType(Dtype, Schema27Rows(Context.Blocks(Slot).NodeRow).ModuleOrdinal) = 0 OrElse _
               (ContractSymbols(TemporaryId).DataTypeId And &H1FF) <> Dtype + &H20 Then Return 0
        End With
    End With
    Return -1
End Function

' -------------------------------------------------------------------------
' Complete indexing, analysis and atomic publication
' -------------------------------------------------------------------------

Private Function CxxSelfAssignmentIndex(ByRef Context As CxxSelfAssignmentContext, _
    ByRef RootPath As String, ByRef WorkLeft As LongInt) As Integer

    Dim As LongInt BlockCount, FlowWork, BindingCount
    Dim As String FailureText
    If IndexCompilerControlFlow(Context.Blocks(), BlockCount, FlowWork, _
       FailureText) = 0 Then
        CxxSelfAssignmentFailure "fb-linter: self-assignment " + FailureText + " for " + RootPath
        Return 0
    End If
    WorkLeft = MEMORY_SEMANTIC_WORK_LIMIT - (CONTROL_FLOW_WORK_LIMIT - FlowWork)
    PointerFlowConditionalBlocks Context.Blocks(), BlockCount, WorkLeft
    Dim As LongInt Reachable()
    Dim As UByte UnknownPhases(), NoReturnProcedures()
    If ApplyCompilerNoReturnCalls(Context.Blocks(), BlockCount, Reachable(), _
       UnknownPhases(), NoReturnProcedures(), WorkLeft) = 0 Then
        CxxSelfAssignmentFailure "fb-linter: self-assignment reachability is incomplete for " + RootPath
        Return 0
    End If
    BindingCount = Schema27Count("B")
    If BindingCount < 0 OrElse BindingCount > FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES Then
        CxxSelfAssignmentFailure "fb-linter: self-assignment binding count is invalid for " + RootPath
        Return 0
    End If

    ReDim Context.Heads(0 To UBound(ContractNodes))
    ReDim Context.NextEdges(0 To Schema27RowCount)
    ReDim Context.IIfConditions(0 To UBound(ContractNodes))
    ReDim Context.EligibleFields(0 To UBound(ContractSymbols))
    ReDim Context.EligibleProcedures(0 To UBound(ContractSymbols))
    ReDim Context.UnsafeProcedures(0 To UBound(ContractSymbols))
    ReDim Context.Receivers(0 To UBound(ContractSymbols))
    ReDim Context.Sources(0 To UBound(ContractSymbols))
    ReDim Context.ProcedurePhases(0 To UBound(ContractSymbols))
    ReDim Context.FirstBlocks(0 To Schema27RowCount)
    ReDim Context.NextBlocks(0 To BlockCount)
    ReDim Context.BlockOrdinals(0 To BlockCount)
    ReDim Context.ProcedureBlockCounts(0 To UBound(ContractSymbols))
    ReDim Context.UnsafePhases(0 To Schema27RowCount)
    ReDim Context.ConditionBits(0 To UBound(ContractNodes))
    ReDim Context.ConditionTrueValues(0 To UBound(ContractNodes))
    Dim As UByte ModeledEmbeddedPhases()
    ReDim ModeledEmbeddedPhases(0 To Schema27RowCount)
    ReDim Context.NodeBindings(0 To UBound(ContractNodes))
    ReDim Context.NodeFields(0 To UBound(ContractNodes))
    ReDim Context.NodeBases(0 To UBound(ContractNodes))
    ReDim Context.BindingSymbols(0 To BindingCount)
    ReDim Context.BindingProcedures(0 To BindingCount)
    ReDim Context.BindingRoles(0 To BindingCount)
    ReDim Context.ReleaseFields(0 To UBound(ContractNodes))
    ReDim Context.ReleaseBindings(0 To UBound(ContractNodes))
    ReDim Context.Incoming(0 To BlockCount)
    ReDim Context.Queued(0 To BlockCount)
    ReDim Context.Queue(0 To BlockCount)
    ReDim Context.FindingReasons(0 To BindingCount)

    If CxxSelfAssignmentIndexOperators(Context, WorkLeft, FailureText) = 0 OrElse _
       CxxSelfAssignmentIndexEvaluation(Context, WorkLeft) = 0 OrElse _
       CxxSelfAssignmentIndexBindings(Context, BindingCount, WorkLeft, FailureText) = 0 OrElse _
       CxxSelfAssignmentIndexReleases(Context, WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then FailureText = "indexing budget exceeded"
        CxxSelfAssignmentFailure "fb-linter: self-assignment " + FailureText + " for " + RootPath
        Return 0
    End If

    For Slot As LongInt = 1 To BlockCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "control-flow indexing budget exceeded": Exit For
        Dim As LongInt PhaseRow = Context.Blocks(Slot).PhaseRow
        If PhaseRow < 1 OrElse PhaseRow > UBound(Context.FirstBlocks) Then _
            FailureText = "control-flow phase is invalid": Exit For
        Context.NextBlocks(Slot) = Context.FirstBlocks(PhaseRow)
        Context.FirstBlocks(PhaseRow) = Slot
        Dim As LongInt BlockProcedure = Schema27Number(PhaseRow, 2)
        If BlockProcedure < 1 OrElse _
           BlockProcedure > UBound(Context.ProcedureBlockCounts) Then _
            FailureText = "control-flow procedure is invalid": Exit For
        Context.ProcedureBlockCounts(BlockProcedure) += 1
        Context.BlockOrdinals(Slot) = _
            Context.ProcedureBlockCounts(BlockProcedure)
        Dim As Integer ModeledFlow = CxxSelfAssignmentModeledReleaseFlow(Slot, Context)
        If ModeledFlow = 0 Then ModeledFlow = CxxSelfAssignmentModeledNewFlow(Slot, Context, WorkLeft)
        If ModeledFlow Then ModeledEmbeddedPhases(PhaseRow) = 1
        If Context.Blocks(Slot).HasEmbeddedAssembly OrElse _
           (Context.Blocks(Slot).HasOpaqueFlow AndAlso _
            ModeledFlow = 0) Then Context.UnsafePhases(PhaseRow) = 1
        Dim As LongInt EdgeRow = Context.Blocks(Slot).FirstEdge
        Do While EdgeRow > 0
            If Schema20Choice(Schema27Value(EdgeRow, 4), _
               "|unknown-indirect|unknown-assembly|subroutine-call|subroutine-return|") <> 0 Then _
                Context.UnsafePhases(PhaseRow) = 1
            EdgeRow = Schema27Rows(EdgeRow).WorkCount
        Loop
    Next Slot
    If Len(FailureText) Then
        CxxSelfAssignmentFailure "fb-linter: self-assignment " + FailureText + " for " + RootPath
        Return 0
    End If
    ' ON ERROR, RESUME and GOSUB have runtime-managed transfers that the
    ' ordinary CE graph cannot prove. A modeled DELETE branch does not make
    ' those unrelated source transfers safe.
    Dim As String KeywordNames()
    If EmptyBodyKeywordNames(KeywordNames()) = 0 Then
        CxxSelfAssignmentFailure "fb-linter: self-assignment keyword index is incomplete for " + RootPath
        Return 0
    End If
    Dim As LongInt StatementRow = Schema27First("ST")
    Do While StatementRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then
            CxxSelfAssignmentFailure "fb-linter: self-assignment statement budget exceeded for " + RootPath
            Return 0
        End If
        If Schema20Choice(EmptyBodyKeyword(StatementRow, KeywordNames()), _
           "|ON|RESUME|GOSUB|") <> 0 Then
            Dim As LongInt StatementProcedure = Schema27Number(StatementRow, 4)
            If StatementProcedure > 0 AndAlso _
               StatementProcedure <= UBound(Context.UnsafeProcedures) Then _
                Context.UnsafeProcedures(StatementProcedure) = 1
        End If
        StatementRow = Schema27Rows(StatementRow).NextTag
    Loop
    For ProcedureId As LongInt = 1 To UBound(Context.EligibleProcedures)
        If Context.EligibleProcedures(ProcedureId) Then _
            CxxSelfAssignmentIndexConditions ProcedureId, Context, WorkLeft
        If WorkLeft < 0 Then
            CxxSelfAssignmentFailure "fb-linter: self-assignment condition budget exceeded for " + RootPath
            Return 0
        End If
    Next ProcedureId
    For ProcedureId As LongInt = 1 To UBound(Context.EligibleProcedures)
        If Context.EligibleProcedures(ProcedureId) AndAlso _
           (Context.UnsafePhases(Context.ProcedurePhases(ProcedureId)) OrElse _
            (UnknownPhases(Context.ProcedurePhases(ProcedureId)) AndAlso _
             ModeledEmbeddedPhases(Context.ProcedurePhases(ProcedureId)) = 0)) Then
            Context.UnsafeProcedures(ProcedureId) = 1
            If TraceEnabled() Then TraceLog "self-assignment skipped opaque phase procedure=" + LTrim(Str(ProcedureId))
        End If
    Next ProcedureId
    Return -1
End Function

Private Sub CxxSelfAssignmentAnalyzeField(ByVal FieldId As LongInt, _
    ByVal ProcedureId As LongInt, ByRef Context As CxxSelfAssignmentContext, _
    ByRef WorkLeft As LongInt)

    Dim As LongInt PhaseRow = Context.ProcedurePhases(ProcedureId)
    Dim As LongInt EntryRow = Schema27Alias(Schema27Key("block-ordinal", _
        Schema27Value(PhaseRow, 1), "0"))
    Dim As LongInt EntrySlot = Schema27Rows(EntryRow).WorkOrdinal
    If EntrySlot < 1 OrElse EntrySlot > UBound(Context.Blocks) Then _
        WorkLeft = -1: Exit Sub
    Dim As LongInt PhaseBlockCount = Context.ProcedureBlockCounts(ProcedureId)
    If PhaseBlockCount < 1 OrElse _
       PhaseBlockCount > CXX_SELF_ASSIGNMENT_PHASE_BLOCK_LIMIT Then _
        Context.UnsafeProcedures(ProcedureId) = 1: Exit Sub
    Dim As UByte PathCounts(), PathStates()
    Dim As ULongInt PathTrueMasks(), PathFalseMasks()
    ReDim PathCounts(0 To PhaseBlockCount)
    ReDim PathStates(0 To PhaseBlockCount * CXX_SELF_ASSIGNMENT_PATH_LIMIT - 1)
    ReDim PathTrueMasks(0 To UBound(PathStates))
    ReDim PathFalseMasks(0 To UBound(PathStates))
    Dim As LongInt Slot = Context.FirstBlocks(PhaseRow)
    Do While Slot > 0
        Context.Queued(Slot) = 0
        Slot = Context.NextBlocks(Slot)
    Loop
    Dim As LongInt EntryOrdinal = Context.BlockOrdinals(EntrySlot)
    If EntryOrdinal < 1 OrElse EntryOrdinal > PhaseBlockCount Then _
        WorkLeft = -1: Exit Sub
    PathCounts(EntryOrdinal) = 1
    PathStates((EntryOrdinal - 1) * CXX_SELF_ASSIGNMENT_PATH_LIMIT) = _
        CXX_SELF_ASSIGNMENT_VALID
    Context.Queue(0) = EntrySlot: Context.Queued(EntrySlot) = 1
    Dim As LongInt ReadIndex, WriteIndex = 1, QueueCount = 1
    Do While QueueCount > 0 AndAlso WorkLeft >= 0
        Slot = Context.Queue(ReadIndex)
        ReadIndex = (ReadIndex + 1) Mod (UBound(Context.Queue) + 1)
        QueueCount -= 1: Context.Queued(Slot) = 0
        Dim As LongInt NodeId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
        Dim As LongInt BlockOrdinal = Context.BlockOrdinals(Slot)
        If BlockOrdinal < 1 OrElse BlockOrdinal > PhaseBlockCount Then _
            WorkLeft = -1: Exit Do
        Dim As LongInt BaseIndex = _
            (BlockOrdinal - 1) * CXX_SELF_ASSIGNMENT_PATH_LIMIT
        For PathIndex As Integer = 0 To PathCounts(BlockOrdinal) - 1
            Dim As LongInt StorageIndex = BaseIndex + PathIndex
            Dim As UByte TrueStates, FalseStates
            Dim As UByte State = CxxSelfAssignmentEvaluate(NodeId, FieldId, _
                ProcedureId, PathStates(StorageIndex), Context, TrueStates, _
                FalseStates, PathTrueMasks(StorageIndex), _
                PathFalseMasks(StorageIndex), WorkLeft)
            CxxSelfAssignmentFollowEdges Slot, State, TrueStates, FalseStates, _
                PathTrueMasks(StorageIndex), PathFalseMasks(StorageIndex), _
                PathCounts(), PathStates(), PathTrueMasks(), PathFalseMasks(), _
                Context, WriteIndex, QueueCount, WorkLeft
            If WorkLeft < 0 Then Exit For
        Next PathIndex
    Loop
End Sub

Private Function CxxSelfAssignmentFindingLocation(ByVal BindingId As LongInt, _
    ByRef SitePath As String, ByRef LineValue As LongInt, _
    ByRef ColumnValue As LongInt) As Integer

    Dim As LongInt LocationRow = Schema27Find("LOC", "binding", _
        LTrim(Str(BindingId)), "range")
    If LocationRow = 0 OrElse Schema27Value(LocationRow, 11) <> "mapped" Then Return 0
    Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
    LineValue = Schema27Number(LocationRow, 5)
    ColumnValue = Schema27Number(LocationRow, 6) + 1
    If FileRow = 0 OrElse LineValue < 1 OrElse _
       LineValue > CONSTRUCT_METRIC_POSITION_LIMIT OrElse ColumnValue < 1 OrElse _
       ColumnValue > CONSTRUCT_METRIC_POSITION_LIMIT Then Return 0
    SitePath = Schema27Value(FileRow, 2)
    Return (Len(SitePath) > 0)
End Function

Sub RunCxxSelfAssignmentChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled(CXX_SELF_ASSIGNMENT_RULE_ID, _
           CXX_SELF_ASSIGNMENT_RULE_CATEGORY) = 0 OrElse _
       Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then Exit Sub

    ' Records left in a partial export do not prove that their family is
    ' complete. Require each source contract before building alias paths.
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If ExpressionReceiptCapability(ModuleOrdinal, "aggregate-field-order") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "procedure-typing-inputs") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "statement-control-operations") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "source-memory-applications") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "parsed-storage-families") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "parsed-expression-origins") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "original-iif-inputs") = 0 Then
            CxxSelfAssignmentFailure "fb-linter: self-assignment inputs are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal

    Dim As LongInt SourceWorkLeft = MEMORY_SEMANTIC_WORK_LIMIT
    Dim As String SourceFailure
    If SemanticVerifySourceInputs(SourceWorkLeft, SourceFailure) = 0 Then
        RecordAnalysisFailure "fb-linter: " + SourceFailure + " for " + RootPath
        Exit Sub
    End If
    Dim As CxxSelfAssignmentContext Context
    Dim As LongInt WorkLeft
    If CxxSelfAssignmentIndex(Context, RootPath, WorkLeft) = 0 Then Exit Sub
    For ProcedureId As LongInt = 1 To UBound(Context.EligibleProcedures)
        If Context.EligibleProcedures(ProcedureId) = 0 OrElse _
           Context.UnsafeProcedures(ProcedureId) Then Continue For
        Dim As LongInt OwnerId = ContractSymbols(ProcedureId).OwnerId
        For Ordinal As LongInt = 1 To ContractSymbols(OwnerId).DeclaredFieldCount
            WorkLeft -= 1
            Dim As LongInt FieldId = AggregateDeclaredFieldId(OwnerId, Ordinal)
            If WorkLeft < 0 OrElse FieldId < 1 OrElse FieldId > UBound(Context.EligibleFields) Then
                WorkLeft = -1: Exit For
            End If
            If Context.EligibleFields(FieldId) Then _
                CxxSelfAssignmentAnalyzeField FieldId, ProcedureId, Context, WorkLeft
        Next Ordinal
        If WorkLeft < 0 Then Exit For
    Next ProcedureId
    If WorkLeft < 0 Then
        CxxSelfAssignmentFailure "fb-linter: self-assignment analysis budget exceeded for " + RootPath
        Exit Sub
    End If

    Dim As String Paths(), Messages()
    Dim As LongInt Lines(), Columns(), Bindings(), PendingCount
    ReDim Paths(0 To Context.FindingCount)
    ReDim Messages(0 To Context.FindingCount)
    ReDim Lines(0 To Context.FindingCount)
    ReDim Columns(0 To Context.FindingCount)
    ReDim Bindings(0 To Context.FindingCount)
    For BindingId As LongInt = 1 To UBound(Context.FindingReasons)
        If Context.FindingReasons(BindingId) = 0 Then Continue For
        Dim As String SitePath
        Dim As LongInt LineValue, ColumnValue
        If CxxSelfAssignmentFindingLocation(BindingId, SitePath, _
           LineValue, ColumnValue) = 0 Then
            CxxSelfAssignmentFailure "fb-linter: self-assignment finding location is incomplete for " + RootPath
            Exit Sub
        End If
        Dim As LongInt FieldId = Context.BindingSymbols(BindingId)
        Dim As LongInt OwnerId = ContractSymbols(FieldId).OwnerId
        Dim As String SubjectText = ContractSymbols(OwnerId).NameText + "." + _
            ContractSymbols(FieldId).NameText
        Paths(PendingCount) = SitePath
        Lines(PendingCount) = LineValue
        Columns(PendingCount) = ColumnValue
        Bindings(PendingCount) = BindingId
        If Context.FindingReasons(BindingId) = 2 Then
            Messages(PendingCount) = "assuming the copy source aliases This, pointer field " + _
                SubjectText + " is released again after its value was already released."
        Else
            Messages(PendingCount) = "assuming the copy source aliases This, pointer field " + _
                SubjectText + " is read after the same field was released."
        End If
        PendingCount += 1
    Next BindingId

    BeginFindingPublicationPlan WorkLeft
    For Index As LongInt = 0 To PendingCount - 1
        If PlanFindingPublication(Paths(Index), Lines(Index), Columns(Index), _
           CXX_SELF_ASSIGNMENT_RULE_ID, Messages(Index)) = 0 Then Exit For
    Next Index
    If FinishFindingPublicationPlan() = 0 Then
        CxxSelfAssignmentFailure "fb-linter: self-assignment publication budget exceeded for " + RootPath
        Exit Sub
    End If
    ConstantInitializeReporting
    For Index As LongInt = 0 To PendingCount - 1
        ConstantReportAt Paths(Index), Lines(Index), Columns(Index), _
            CXX_SELF_ASSIGNMENT_RULE_ID, Messages(Index), _
            CXX_SELF_ASSIGNMENT_RULE_CATEGORY, SEVERITY_WARNING
    Next Index
End Sub

#EndIf
' end of fb_linter_cxx_self_assignment_rules.bi
