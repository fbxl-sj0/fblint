' Project: fb-linter
' File: fb_linter_malloc_sizeof.bi
' Purpose: Compare raw allocation results with their SizeOf operand types.
' Responsibilities: Exact allocator identity, type compatibility and reporting.
' This file intentionally does NOT infer types from source spelling or byte size.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: RunMallocSizeofChecks is registered by the shared check dispatch.

#Ifndef FB_LINTER_MALLOC_SIZEOF_BI
#Define FB_LINTER_MALLOC_SIZEOF_BI

#Include Once "fb_linter_semantic_native_calls.bi"

Const MALLOC_SIZEOF_WORK_LIMIT As LongInt = _
    16 * FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES
Const MALLOC_SIZEOF_DEPTH_LIMIT As Integer = 128

Type MallocSizeofFinding
    Path As String
    LineNumber As LongInt
    ColumnNumber As LongInt
    CallName As String
    ArgumentOrdinal As Integer
    ReceiverDtype As LongInt
    ReceiverSubtype As LongInt
    QueryDtype As LongInt
    QuerySubtype As LongInt
    QueryInputKind As String
End Type

' Rebuilt for each accepted model. A call can own several H relations, so a
' bounded sweep is both cheaper and less ambiguous than repeated keyed probes.
Dim Shared MallocSizeofCallExpressionIds() As LongInt
' Validated imported C calls are indexed once per accepted model. Keeping the
' small kind array avoids rebuilding native-call projections in each type walk.
Dim Shared MallocSizeofExternalCallKinds() As UByte

' -------------------------------------------------------------------------
' Rule identity and required compiler facts
' -------------------------------------------------------------------------

Function MallocSizeofRuleId() As String
    Return "FBL-PTR-048"
End Function

Function MallocSizeofCapabilities(ByRef RootPath As String) As Integer
    Dim Required(0 To 3) As String = { _
        "size-query-inputs", _
        "selected-call-argument-inputs", _
        "parsed-expression-origins", _
        "macro-reference-origins" _
    }
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For CapabilityIndex As Integer = 0 To UBound(Required)
            If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), _
               Required(CapabilityIndex)), 3) <> "available" Then
                RecordAnalysisFailure "fb-linter: malloc SizeOf " + _
                    Required(CapabilityIndex) + " are unavailable for " + RootPath
                Return 0
            End If
        Next CapabilityIndex
    Next ModuleOrdinal
    Return -1
End Function

' -------------------------------------------------------------------------
' Canonical allocation and type identities
' -------------------------------------------------------------------------

Function MallocSizeofExternalKind(ByRef Calls As SemanticCallIndex, _
    ByVal Slot As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer

    Dim As LongInt CallRow = Calls.Nodes(Slot).RowIndex
    If Schema27Number(CallRow, 4) <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then Return 0
    Dim As LongInt ProcedureId = Schema27Number(CallRow, 9)
    Dim As String AliasText = Schema27Value(Schema27Find("T", _
        LTrim(Str(ProcedureId))), 15)
    Dim As Integer Kind
    Select Case AliasText
    Case "malloc": Kind = 1
    Case "calloc": Kind = 2
    Case "realloc": Kind = 3
    Case Else: Return 0
    End Select
    If SemanticCallExternalAlias(Calls, Slot, WorkLeft, FailureText) <> AliasText Then Return 0
    Dim As LongInt ProcedureRow = Schema27Find("F", LTrim(Str(ProcedureId)))
    Dim As Integer WantedCount = IIf(Kind = 1, 1, 2)
    If Schema27Number(ProcedureRow, 4) <> WantedCount OrElse _
       Schema27Find("G", LTrim(Str(ProcedureId)), LTrim(Str(WantedCount))) <> 0 Then Return 0
    Dim As LongInt ReturnRow = Schema27Find("NT", "symbol", LTrim(Str(ProcedureId)), "value")
    Dim As LongInt TargetRow = Schema27Find("Q", LTrim(Str(Schema27Rows(CallRow).ModuleOrdinal)))
    If ReturnRow = 0 OrElse Schema27Number(ReturnRow, 6) <> 1 OrElse _
       Schema27Number(ReturnRow, 9) <> Schema27Number(TargetRow, 6) Then Return 0
    If Kind = 3 Then
        If SemanticCallFormal(ProcedureId, 0, "ptr") = 0 Then Return 0
    Else
        If SemanticCallFormal(ProcedureId, 0, "size") = 0 Then Return 0
    End If
    If Kind <> 1 AndAlso SemanticCallFormal(ProcedureId, 1, "size") = 0 Then Return 0
    Return Kind
End Function

Function MallocSizeofIndexExternalCalls(ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer

    ReDim MallocSizeofExternalCallKinds(0 To UBound(ContractNodes))
    Dim As Integer HasCandidate
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "allocator identity budget exceeded": Return 0
        If ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL OrElse _
           ContractNodes(NodeId).CallKind = "runtime" Then Continue For
        Dim As LongInt ProcedureId = ContractNodes(NodeId).SymbolId
        If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then Continue For
        Select Case ContractSymbols(ProcedureId).AliasText
        Case "malloc", "calloc", "realloc": HasCandidate = -1: Exit For
        End Select
    Next NodeId
    If HasCandidate = 0 Then Return -1
    Dim As SemanticCallIndex Calls
    If SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 Then Return 0
    For Slot As LongInt = 1 To Calls.NodeCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "allocator identity budget exceeded": Return 0
        Dim As Integer Kind = MallocSizeofExternalKind(Calls, Slot, WorkLeft, FailureText)
        If Len(FailureText) Then Return 0
        If Kind = 0 Then Continue For
        Dim As LongInt NodeId = Schema27Number(Calls.Nodes(Slot).RowIndex, 1)
        If NodeId < 1 OrElse NodeId > UBound(MallocSizeofExternalCallKinds) Then
            FailureText = "allocator call identity is outside the accepted model": Return 0
        End If
        MallocSizeofExternalCallKinds(NodeId) = CByte(Kind)
    Next Slot
    Return -1
End Function

Function MallocSizeofCall(ByVal NodeId As LongInt, _
    ByRef ArgumentCount As Integer, ByRef CallName As String) As Integer

    ArgumentCount = 0
    CallName = ""
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL Then Return 0
        If .CallKind <> "runtime" Then
            If NodeId > UBound(MallocSizeofExternalCallKinds) Then Return 0
            Select Case MallocSizeofExternalCallKinds(NodeId)
            Case 1: ArgumentCount = 1: CallName = "malloc"
            Case 2: ArgumentCount = 2: CallName = "calloc"
            Case 3: ArgumentCount = 2: CallName = "realloc"
            Case Else: Return 0
            End Select
            Return -1
        End If
        Dim As LongInt ProcedureId = .SymbolId
        If ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then Return 0
        With ContractSymbols(ProcedureId)
            If .OriginText <> "runtime" Then Return 0
            If .NameText = "ALLOCATE" AndAlso .AliasText = "malloc" Then
                ArgumentCount = 1
            ElseIf .NameText = "CALLOCATE" AndAlso .AliasText = "calloc" Then
                ArgumentCount = 2
            ElseIf .NameText = "REALLOCATE" AndAlso .AliasText = "realloc" Then
                ArgumentCount = 2
            Else
                Return 0
            End If
            CallName = .NameText
        End With
    End With
    Return -1
End Function

Function MallocSizeofTypeValid(ByVal Dtype As LongInt, _
    ByVal Subtype As LongInt) As Integer

    Dim As LongInt PointerDepth = (Dtype And &H1E0) Shr 5
    If Dtype < 0 OrElse PointerDepth > SCHEMA27_NATIVE_POINTER_DEPTH_LIMIT Then Return 0
    Dim As LongInt BaseType = Dtype And 31
    If BaseType < 0 OrElse BaseType > 28 Then Return 0
    If BaseType = 20 OrElse BaseType = 10 Then
        If Subtype < 1 OrElse Subtype > UBound(ContractSymbols) Then Return 0
        If ContractSymbols(Subtype).CanonicalId <> Subtype Then Return 0
    ElseIf Subtype <> 0 Then
        Return 0
    End If
    Return -1
End Function

Function MallocSizeofPointeeType(ByVal PointerDtype As LongInt, _
    ByRef PointeeDtype As LongInt) As Integer

    Dim As LongInt PointerDepth = (PointerDtype And &H1E0) Shr 5
    If PointerDepth < 1 Then Return 0
    PointeeDtype = PointerDtype - &H20
    Return -1
End Function

Declare Function MallocSizeofTypesCompatible(ByVal LeftDtype As LongInt, _
    ByVal LeftSubtype As LongInt, ByVal RightDtype As LongInt, _
    ByVal RightSubtype As LongInt) As Integer

Function MallocSizeofWrapperCompatible(ByVal RecordSubtype As LongInt, _
    ByVal ScalarDtype As LongInt, ByVal ScalarSubtype As LongInt) As Integer

    If RecordSubtype < 1 OrElse RecordSubtype > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(RecordSubtype)
        If (.ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT AndAlso _
            .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_CLASS) OrElse _
           .IsUnion OrElse .BaseTypeId <> 0 OrElse .VirtualTableElements <> 0 OrElse _
           .HasDeclaredFieldCount = 0 OrElse .DeclaredFieldCount <> 1 OrElse _
           .FirstField < 1 OrElse .FirstField > UBound(ContractSymbols) Then Return 0
        Dim As LongInt FieldId = .FirstField
        With ContractSymbols(FieldId)
            If .NextField <> 0 OrElse .ArrayRank <> 0 OrElse .ArrayIsRuntime OrElse _
               .ElementBytes < 1 OrElse _
               ContractSymbols(RecordSubtype).ElementBytes <> .ElementBytes Then Return 0
            Return MallocSizeofTypesCompatible(.DataTypeId, .SubTypeId, _
                ScalarDtype, ScalarSubtype)
        End With
    End With
End Function

' Clang recursively compares pointer layers and treats void pointer storage as
' compatible with any other pointer storage. FreeBASIC Any Ptr is that ABI
' boundary. Const flags do not change allocation size compatibility.
Function MallocSizeofTypesCompatible(ByVal LeftDtype As LongInt, _
    ByVal LeftSubtype As LongInt, ByVal RightDtype As LongInt, _
    ByVal RightSubtype As LongInt) As Integer

    If MallocSizeofTypeValid(LeftDtype, LeftSubtype) = 0 OrElse _
       MallocSizeofTypeValid(RightDtype, RightSubtype) = 0 Then Return 0

    Dim As LongInt LeftDepth = (LeftDtype And &H1E0) Shr 5
    Dim As LongInt RightDepth = (RightDtype And &H1E0) Shr 5
    Dim As LongInt LeftBase = LeftDtype And 31
    Dim As LongInt RightBase = RightDtype And 31

    Do
        If LeftDepth = 1 AndAlso LeftBase = 0 AndAlso RightDepth > 0 Then Return -1
        If RightDepth = 1 AndAlso RightBase = 0 AndAlso LeftDepth > 0 Then Return -1
        If LeftDepth = 0 OrElse RightDepth = 0 Then Exit Do
        LeftDepth -= 1
        RightDepth -= 1
    Loop

    If LeftDepth <> RightDepth Then Return 0
    If LeftBase <> RightBase Then
        If LeftDepth = 0 AndAlso LeftBase = 20 AndAlso RightBase <> 20 Then _
            Return MallocSizeofWrapperCompatible(LeftSubtype, RightDtype, RightSubtype)
        If RightDepth = 0 AndAlso RightBase = 20 AndAlso LeftBase <> 20 Then _
            Return MallocSizeofWrapperCompatible(RightSubtype, LeftDtype, LeftSubtype)
        Return 0
    End If
    If LeftBase = 20 OrElse LeftBase = 10 Then Return (LeftSubtype = RightSubtype)
    Return -1
End Function

Function MallocSizeofTypeText(ByVal Dtype As LongInt, _
    ByVal Subtype As LongInt) As String

    Dim As LongInt BaseType = Dtype And 31
    Dim As String Result
    If (BaseType = 20 OrElse BaseType = 10) AndAlso _
       Subtype > 0 AndAlso Subtype <= UBound(ContractSymbols) Then
        Result = ContractSymbols(Subtype).NameText
    Else
        Result = Schema20PrimitiveName(CInt(BaseType))
    End If
    If Len(Result) = 0 Then Result = "dtype " + LTrim(Str(BaseType))
    Dim As LongInt PointerDepth = (Dtype And &H1E0) Shr 5
    For Level As LongInt = 1 To PointerDepth
        Result += " Ptr"
    Next Level
    Return Result
End Function

' -------------------------------------------------------------------------
' Original SizeOf expression traversal
' -------------------------------------------------------------------------

Function MallocSizeofCollectQueries(ByVal ExpressionId As LongInt, _
    QueryIds() As LongInt, ByRef QueryCount As Integer, _
    Visited() As LongInt, ByVal VisitGeneration As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String, _
    ByVal Depth As Integer = 0) As Integer

    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MALLOC_SIZEOF_DEPTH_LIMIT Then
        FailureText = "malloc SizeOf expression traversal budget exceeded"
        Return 0
    End If
    If ExpressionId < 1 OrElse ExpressionId > UBound(Visited) Then
        FailureText = "malloc SizeOf expression identity is outside the accepted model"
        Return 0
    End If
    If Visited(ExpressionId) = VisitGeneration Then Return -1
    Visited(ExpressionId) = VisitGeneration

    Dim As SemanticExpressionFact Fact
    If SemanticExpressionRead(ExpressionId, Fact) = 0 Then
        FailureText = "malloc SizeOf expression fact is incomplete"
        Return 0
    End If

    Dim As String IdentityText = LTrim(Str(ExpressionId))
    If Schema27Find("K", "expression", IdentityText, "size-query-kind") > 0 Then
        Dim As SemanticSizeQuery Query
        If SemanticExpressionGetSizeQuery(Fact, Query) = 0 OrElse _
           Query.Kind <> "sizeof" OrElse _
           (Query.InputKind <> "type" AndAlso Query.InputKind <> "expression" AndAlso _
            Query.InputKind <> "array") OrElse _
           (Query.InputKind = "type" AndAlso Query.HasOperand) OrElse _
           (Query.InputKind <> "type" AndAlso Query.HasOperand = 0) OrElse _
           MallocSizeofTypeValid(Query.InputDtype, Query.InputSubtype) = 0 Then
            FailureText = "malloc SizeOf query contract is incomplete"
            Return 0
        End If
        If QueryCount < 2 Then QueryIds(QueryCount) = ExpressionId
        QueryCount += 1
        Return -1
    End If

    Dim As LongInt OriginRow = MemorySizeOriginHeads(ExpressionId)
    Do While OriginRow > 0 AndAlso QueryCount < 2
        WorkLeft -= 1
        If WorkLeft < 0 Then
            FailureText = "malloc SizeOf provenance budget exceeded"
            Return 0
        End If
        If Schema27Value(OriginRow, 1) <> "expression" OrElse _
           Schema27Value(OriginRow, 3) <> "expression" OrElse _
           Schema27Value(OriginRow, 5) <> "size-query-source" Then
            FailureText = "malloc SizeOf provenance contract is malformed"
            Return 0
        End If
        If MallocSizeofCollectQueries(Schema27Number(OriginRow, 4), _
           QueryIds(), QueryCount, Visited(), VisitGeneration, WorkLeft, _
           FailureText, Depth + 1) = 0 Then Return 0
        OriginRow = MemorySizeOriginNext(OriginRow)
    Loop
    If QueryCount >= 2 OrElse Fact.OperatorRow = 0 Then Return -1

    Dim As String FamilyText = Schema27Value(Fact.OperatorRow, 2)
    Dim As String OperatorText = Schema27Value(Fact.OperatorRow, 3)
    If FamilyText = "group" AndAlso OperatorText = "parentheses" Then
        Return MallocSizeofCollectQueries(Schema27Number(Fact.OperatorRow, 4), _
            QueryIds(), QueryCount, Visited(), VisitGeneration, WorkLeft, _
            FailureText, Depth + 1)
    End If
    If FamilyText <> "binary" OrElse OperatorText <> "multiply" Then Return -1

    If MallocSizeofCollectQueries(Schema27Number(Fact.OperatorRow, 4), _
       QueryIds(), QueryCount, Visited(), VisitGeneration, WorkLeft, _
       FailureText, Depth + 1) = 0 Then Return 0
    If QueryCount < 2 Then
        If MallocSizeofCollectQueries(Schema27Number(Fact.OperatorRow, 5), _
           QueryIds(), QueryCount, Visited(), VisitGeneration, WorkLeft, _
           FailureText, Depth + 1) = 0 Then Return 0
    End If
    Return -1
End Function

' -------------------------------------------------------------------------
' Receiver selection and physical reporting sites
' -------------------------------------------------------------------------

Function MallocSizeofIndexCallExpressions(ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer

    ReDim MallocSizeofCallExpressionIds(0 To UBound(ContractNodes))
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then
            FailureText = "malloc SizeOf call-expression index budget exceeded"
            Return 0
        End If
        If Schema27Value(RowIndex, 1) = "node" AndAlso _
           Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            Dim As LongInt ExpressionId = Schema27Number(RowIndex, 4)
            If NodeId < 1 OrElse NodeId > UBound(MallocSizeofCallExpressionIds) OrElse _
               ExpressionId < 1 Then
                FailureText = "malloc SizeOf call-expression relation is invalid"
                Return 0
            End If
            ' A normal call can have several source expressions after lowering.
            ' Only allocator relations are needed to locate a SizeOf argument;
            ' ambiguity in an unrelated call does not invalidate this check.
            Dim As Integer ArgumentCount
            Dim As String CallName
            If MallocSizeofCall(NodeId, ArgumentCount, CallName) Then
                If MallocSizeofCallExpressionIds(NodeId) <> 0 AndAlso _
                   MallocSizeofCallExpressionIds(NodeId) <> ExpressionId Then
                    FailureText = "malloc SizeOf call-expression relation is ambiguous"
                    Return 0
                End If
                MallocSizeofCallExpressionIds(NodeId) = ExpressionId
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Function MallocSizeofAssignmentCall(ByVal AssignmentId As LongInt, _
    ByRef CallId As LongInt, ByRef ReceiverDtype As LongInt, _
    ByRef ReceiverSubtype As LongInt, ByRef WorkLeft As LongInt) As Integer

    CallId = 0
    If AssignmentId < 1 OrElse AssignmentId > UBound(ContractNodes) OrElse _
       ContractNodes(AssignmentId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then Return 0
    Dim As LongInt TargetId = ContractNodes(AssignmentId).LeftId
    Dim As LongInt CurrentId = ContractNodes(AssignmentId).RightId
    If TargetId < 1 OrElse TargetId > UBound(ContractNodes) Then Return 0
    ReceiverDtype = ContractNodes(TargetId).DataTypeId
    ReceiverSubtype = ContractNodes(TargetId).SubTypeId

    Dim As Integer Depth
    Do While CurrentId > 0 AndAlso CurrentId <= UBound(ContractNodes) AndAlso _
             ContractNodes(CurrentId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV
        WorkLeft -= 1
        Depth += 1
        If WorkLeft < 0 OrElse Depth > MALLOC_SIZEOF_DEPTH_LIMIT Then Return 0
        If (ContractNodes(CurrentId).DataTypeId And &H1E0) <> 0 Then
            ReceiverDtype = ContractNodes(CurrentId).DataTypeId
            ReceiverSubtype = ContractNodes(CurrentId).SubTypeId
        End If
        CurrentId = ContractNodes(CurrentId).LeftId
    Loop
    Dim As Integer ArgumentCount
    Dim As String CallName
    If MallocSizeofCall(CurrentId, ArgumentCount, CallName) = 0 Then Return 0
    CallId = CurrentId
    Return -1
End Function

Function MallocSizeofConvertedCall(ByVal CandidateCall As LongInt, _
    ByRef ReceiverDtype As LongInt, ByRef ReceiverSubtype As LongInt, _
    ByRef WorkLeft As LongInt) As Integer

    Dim As LongInt ParentId = ContractNodes(CandidateCall).ParentId
    Dim As Integer FoundPointer, Depth
    Do While ParentId > 0 AndAlso ParentId <= UBound(ContractNodes) AndAlso _
             ContractNodes(ParentId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CONV
        WorkLeft -= 1
        Depth += 1
        If WorkLeft < 0 OrElse Depth > MALLOC_SIZEOF_DEPTH_LIMIT Then Return 0
        If (ContractNodes(ParentId).DataTypeId And &H1E0) <> 0 Then
            ReceiverDtype = ContractNodes(ParentId).DataTypeId
            ReceiverSubtype = ContractNodes(ParentId).SubTypeId
            FoundPointer = -1
        End If
        ParentId = ContractNodes(ParentId).ParentId
    Loop
    Return FoundPointer
End Function

Function MallocSizeofCallSite(ByVal CallId As LongInt, _
    ByRef SitePath As String, ByRef SiteLine As LongInt, _
    ByRef SiteColumn As LongInt, ByRef WorkLeft As LongInt) As Integer

    If CallId < 1 OrElse CallId > UBound(MallocSizeofCallExpressionIds) OrElse _
       MallocSizeofCallExpressionIds(CallId) < 1 Then Return 0
    Dim As SemanticExpressionFact Fact
    If SemanticExpressionRead(MallocSizeofCallExpressionIds(CallId), Fact) = 0 Then Return 0
    Dim As SemanticExpressionOrigin Origin
    If SemanticExpressionGetOrigin(Fact, Origin, WorkLeft) = 0 Then Return 0
    SitePath = Origin.Path
    SiteLine = Origin.LineNumber
    SiteColumn = Origin.ColumnNumber
    Return (Len(SitePath) > 0 AndAlso SiteLine > 0 AndAlso SiteColumn > 0)
End Function

Sub MallocSizeofAddFinding(Pending() As MallocSizeofFinding, _
    ByRef PendingCount As LongInt, ByRef SitePath As String, _
    ByVal SiteLine As LongInt, ByVal SiteColumn As LongInt, _
    ByRef CallName As String, ByVal ArgumentOrdinal As Integer, _
    ByVal ReceiverDtype As LongInt, ByVal ReceiverSubtype As LongInt, _
    ByVal QueryDtype As LongInt, ByVal QuerySubtype As LongInt, _
    ByRef QueryInputKind As String)

    If PendingCount > UBound(Pending) Then
        ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
    End If
    With Pending(PendingCount)
        .Path = SitePath
        .LineNumber = SiteLine
        .ColumnNumber = SiteColumn
        .CallName = CallName
        .ArgumentOrdinal = ArgumentOrdinal
        .ReceiverDtype = ReceiverDtype
        .ReceiverSubtype = ReceiverSubtype
        .QueryDtype = QueryDtype
        .QuerySubtype = QuerySubtype
        .QueryInputKind = QueryInputKind
    End With
    PendingCount += 1
End Sub

Function MallocSizeofAnalyzeCall(ByVal CallId As LongInt, _
    ByVal ReceiverDtype As LongInt, ByVal ReceiverSubtype As LongInt, _
    Pending() As MallocSizeofFinding, ByRef PendingCount As LongInt, _
    Visited() As LongInt, ByRef VisitGeneration As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    Dim As Integer ArgumentCount
    Dim As String CallName
    If MallocSizeofCall(CallId, ArgumentCount, CallName) = 0 Then Return -1
    Dim As LongInt ReceiverPointee
    If MallocSizeofPointeeType(ReceiverDtype, ReceiverPointee) = 0 OrElse _
       MallocSizeofTypeValid(ReceiverPointee, ReceiverSubtype) = 0 Then
        FailureText = "malloc SizeOf receiving pointer type is incomplete"
        Return 0
    End If

    Dim As LongInt ReceiverBase = ReceiverPointee And 31
    Dim As LongInt ReceiverDepth = (ReceiverPointee And &H1E0) Shr 5
    If ReceiverDepth = 0 AndAlso ReceiverBase = 0 Then Return -1
    ' Byte pointers are FreeBASIC's conventional raw-storage view. Their
    ' SizeOf operand intentionally describes payload, not a Byte element.
    If ReceiverDepth = 0 AndAlso (ReceiverBase = 2 OrElse ReceiverBase = 3) Then Return -1

    Dim As String SitePath
    Dim As LongInt SiteLine, SiteColumn
    If MallocSizeofCallSite(CallId, SitePath, SiteLine, SiteColumn, WorkLeft) = 0 Then
        FailureText = "malloc SizeOf allocation source location is unavailable"
        Return 0
    End If

    For Ordinal As Integer = 0 To ArgumentCount - 1
        Dim As LongInt ExpressionRow = _
            MemorySemanticArgumentExpression(CallId, Ordinal, WorkLeft)
        If ExpressionRow = 0 Then
            FailureText = "malloc SizeOf call argument input is unavailable"
            Return 0
        End If
        Dim As SemanticExpressionFact ArgumentFact
        If SemanticExpressionRead(Schema27Number(ExpressionRow, 1), _
           ArgumentFact) = 0 Then
            FailureText = "malloc SizeOf call argument expression is incomplete"
            Return 0
        End If
        If SemanticExpressionIsInteger(ArgumentFact) = 0 Then Continue For

        VisitGeneration += 1
        If VisitGeneration < 1 Then
            For ClearIndex As LongInt = 0 To UBound(Visited)
                Visited(ClearIndex) = 0
            Next ClearIndex
            VisitGeneration = 1
        End If
        Dim QueryIds(0 To 1) As LongInt
        Dim As Integer QueryCount
        If MallocSizeofCollectQueries(ArgumentFact.Identity, QueryIds(), _
           QueryCount, Visited(), VisitGeneration, WorkLeft, FailureText) = 0 Then _
            Return 0
        If QueryCount <> 1 Then Continue For

        Dim As SemanticExpressionFact QueryFact
        Dim As SemanticSizeQuery Query
        If SemanticExpressionRead(QueryIds(0), QueryFact) = 0 OrElse _
           SemanticExpressionGetSizeQuery(QueryFact, Query) = 0 Then
            FailureText = "malloc SizeOf selected query is incomplete"
            Return 0
        End If
        If MallocSizeofTypesCompatible(ReceiverPointee, ReceiverSubtype, _
           Query.InputDtype, Query.InputSubtype) Then Continue For
        MallocSizeofAddFinding Pending(), PendingCount, SitePath, SiteLine, _
            SiteColumn, CallName, Ordinal + 1, ReceiverPointee, _
            ReceiverSubtype, Query.InputDtype, Query.InputSubtype, Query.InputKind
    Next Ordinal
    Return -1
End Function

' -------------------------------------------------------------------------
' Whole-model analysis and atomic publication
' -------------------------------------------------------------------------

Sub RunMallocSizeofChecks(ByRef RootPath As String)
    Dim As String RuleId = MallocSizeofRuleId()
    If SelectedRuleCount = 0 OrElse Options.SemanticAnalysis = 0 OrElse _
       RuleIsEnabled(RuleId, "ptr") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse _
       ContractFactsComplete = 0 Then Exit Sub
    If MallocSizeofCapabilities(RootPath) = 0 Then Exit Sub

    Dim As LongInt WorkLeft = MALLOC_SIZEOF_WORK_LIMIT
    Dim Expressions() As LongInt, ExistingQueries() As LongInt
    MemorySizeExpressionIndex Expressions(), ExistingQueries(), WorkLeft
    If WorkLeft < 0 Then
        RecordAnalysisFailure "fb-linter: malloc SizeOf expression index budget exceeded for " + RootPath
        Exit Sub
    End If
    Dim As String FailureText
    If MallocSizeofIndexExternalCalls(WorkLeft, FailureText) = 0 OrElse _
       MallocSizeofIndexCallExpressions(WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If
    Dim Visited() As LongInt
    ReDim Visited(0 To UBound(MemorySizeOriginHeads))
    Dim ReceiverDtypes() As LongInt, ReceiverSubtypes() As LongInt
    Dim HasReceivers() As UByte
    ReDim ReceiverDtypes(0 To UBound(ContractNodes))
    ReDim ReceiverSubtypes(0 To UBound(ContractNodes))
    ReDim HasReceivers(0 To UBound(ContractNodes))
    Dim As MallocSizeofFinding Pending()
    ReDim Pending(0 To INITIAL_ARRAY_CAPACITY - 1)
    Dim As LongInt PendingCount, VisitGeneration

    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        If ContractNodes(NodeId).ClassId <> _
           FBLINT_SEMANTIC_NODE_CLASS_ASSIGN Then Continue For
        Dim As LongInt CallId, ReceiverDtype, ReceiverSubtype
        If MallocSizeofAssignmentCall(NodeId, CallId, ReceiverDtype, _
           ReceiverSubtype, WorkLeft) = 0 Then Continue For
        If HasReceivers(CallId) AndAlso _
           (ReceiverDtypes(CallId) <> ReceiverDtype OrElse _
            ReceiverSubtypes(CallId) <> ReceiverSubtype) Then
            FailureText = "malloc SizeOf receiving type is ambiguous"
            Exit For
        End If
        ReceiverDtypes(CallId) = ReceiverDtype
        ReceiverSubtypes(CallId) = ReceiverSubtype
        HasReceivers(CallId) = 1
    Next NodeId

    ' Analyze compiler calls once in their stable model order. An explicit or
    ' implicit pointer conversion can establish the type when no assignment
    ' owns the result, as with return values and typed call arguments.
    If Len(FailureText) = 0 AndAlso WorkLeft >= 0 Then
        For CallId As LongInt = 1 To UBound(ContractNodes)
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit For
            Dim As Integer ArgumentCount
            Dim As String CallName
            If MallocSizeofCall(CallId, ArgumentCount, CallName) = 0 Then Continue For
            Dim As LongInt ReceiverDtype = ReceiverDtypes(CallId)
            Dim As LongInt ReceiverSubtype = ReceiverSubtypes(CallId)
            If HasReceivers(CallId) = 0 Then
                If MallocSizeofConvertedCall(CallId, ReceiverDtype, _
                   ReceiverSubtype, WorkLeft) = 0 Then Continue For
            End If
            Dim As LongInt PhaseRow = MemorySemanticPhase(CallId)
            If PhaseRow = 0 OrElse Schema27Number(PhaseRow, 4) <> 1 Then Continue For
            If MallocSizeofAnalyzeCall(CallId, ReceiverDtype, ReceiverSubtype, _
               Pending(), PendingCount, Visited(), VisitGeneration, WorkLeft, _
               FailureText) = 0 Then Exit For
        Next CallId
    End If

    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then _
        FailureText = "malloc SizeOf work budget exceeded"
    If Len(FailureText) Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    BeginFindingPublicationPlan WorkLeft
    For FindingIndex As LongInt = 0 To PendingCount - 1
        With Pending(FindingIndex)
            Dim As String MessageText = "Result of compiler-selected '" + _
                .CallName + "' is converted to pointee type '" + _
                MallocSizeofTypeText(.ReceiverDtype, .ReceiverSubtype) + _
                "', which is incompatible with SizeOf operand type '" + _
                MallocSizeofTypeText(.QueryDtype, .QuerySubtype) + _
                "' in argument " + LTrim(Str(.ArgumentOrdinal)) + _
                ". Preserve the intended element type and count; no automatic rewrite."
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, _
               RuleId, MessageText) = 0 Then Exit For
        End With
    Next FindingIndex
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: malloc SizeOf publication budget exceeded for " + RootPath
        Exit Sub
    End If

    ConstantInitializeReporting
    For FindingIndex As LongInt = 0 To PendingCount - 1
        With Pending(FindingIndex)
            Dim As String MessageText = "Result of compiler-selected '" + _
                .CallName + "' is converted to pointee type '" + _
                MallocSizeofTypeText(.ReceiverDtype, .ReceiverSubtype) + _
                "', which is incompatible with SizeOf operand type '" + _
                MallocSizeofTypeText(.QueryDtype, .QuerySubtype) + _
                "' in argument " + LTrim(Str(.ArgumentOrdinal)) + _
                ". Preserve the intended element type and count; no automatic rewrite."
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, _
                MessageText, "ptr", SEVERITY_WARNING
        End With
    Next FindingIndex
End Sub

#EndIf
' end of fb_linter_malloc_sizeof.bi
