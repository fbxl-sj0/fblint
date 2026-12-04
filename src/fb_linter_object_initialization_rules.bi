' Project: fb-linter
' File: fb_linter_object_initialization_rules.bi
' Purpose: Find scalar = Any fields left uninitialized by user constructors.
' Responsibilities: Native field selection, receiver-aware writes, bounded
' constructor control flow and clang-compatible non-pedantic path reporting.
' This file intentionally does NOT infer through unions, inheritance, nested
' aggregates, opaque receiver escapes, assembly or incomplete semantic facts.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_OBJECT_INITIALIZATION_RULES_BI
#Define FB_LINTER_OBJECT_INITIALIZATION_RULES_BI

Const OBJECT_INITIALIZATION_STATUS_DONTINIT As LongInt = &H800
Const OBJECT_INITIALIZATION_FIELD_LIMIT As LongInt = 64
Const OBJECT_INITIALIZATION_FINDING_LIMIT As LongInt = 4096

' Each bit is one possible path state for the field currently being checked.
' The second half records whether another field is definitely initialized on
' that same path. This is required for the upstream checker's default mode:
' an object with no initialized field is presumed intentionally untouched.
Const OBJECT_INITIALIZATION_UNSET_ALONE As UByte = &H01
Const OBJECT_INITIALIZATION_UNSET_WITH_OTHER As UByte = &H02
Const OBJECT_INITIALIZATION_SET_ALONE As UByte = &H04
Const OBJECT_INITIALIZATION_SET_WITH_OTHER As UByte = &H08
Const OBJECT_INITIALIZATION_UNKNOWN_ALONE As UByte = &H10
Const OBJECT_INITIALIZATION_UNKNOWN_WITH_OTHER As UByte = &H20

Const OBJECT_INITIALIZATION_ACCESS_READ As UByte = 1
Const OBJECT_INITIALIZATION_ACCESS_WRITE As UByte = 2
Const OBJECT_INITIALIZATION_ACCESS_READ_WRITE As UByte = 3
Const OBJECT_INITIALIZATION_ACCESS_ADDRESS As UByte = 4
Const OBJECT_INITIALIZATION_ACCESS_BYREF As UByte = 5
Const OBJECT_INITIALIZATION_ACCESS_INVALID As UByte = &HFF

Type ObjectInitializationContext
    ' The strict constructor policy can include fixed arrays. The default
    ' analyzer predicate keeps its upstream non-pedantic array exemption.
    IncludeArrayFields As Integer
    Blocks(Any) As CompilerControlBlock
    Heads(Any) As LongInt
    NextEdges(Any) As LongInt
    IIfConditions(Any) As UByte
    NodeBindings(Any) As LongInt
    BindingRows(Any) As LongInt
    BindingSymbols(Any) As LongInt
    BindingProcedures(Any) As LongInt
    BindingRoles(Any) As UByte
    BindingMapped(Any) As UByte
    CandidateFields(Any) As UByte
    CandidateTypes(Any) As UByte
    EligibleProcedures(Any) As UByte
    UnsafeProcedures(Any) As UByte
    ProcedurePhases(Any) As LongInt
    ProcedureDefinitionRows(Any) As LongInt
    TypeHasInitializedField(Any) As UByte
    TypeCandidateCounts(Any) As UByte
    Reachable(Any) As LongInt
    UnknownPhases(Any) As UByte
    UnsafePhases(Any) As UByte
    FirstBlocks(Any) As LongInt
    NextBlocks(Any) As LongInt
    Incoming(Any) As UByte
    Queued(Any) As UByte
    Queue(Any) As LongInt
    PendingProcedures(Any) As LongInt
    PendingMessages(Any) As String
    PendingCount As LongInt
End Type

' -------------------------------------------------------------------------
' Compiler-confirmed types, fields and constructors
' -------------------------------------------------------------------------

Function ObjectInitializationScalarField(ByVal SymbolId As LongInt, _
    ByVal AllowArray As Integer = 0) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD OrElse _
           .OriginText <> "source" OrElse .ElementBytes < 1 OrElse _
           .HasFieldArrayRank = 0 OrElse (AllowArray = 0 AndAlso .FieldArrayRank <> 0) Then Return 0

        ' Pointer storage is scalar even when its pointee is an aggregate.
        If (.DataTypeId And &H1E0) <> 0 OrElse (.DataTypeId And 31) = 24 Then Return -1
        Select Case CInt(.DataTypeId And 31)
        Case 1 To 3, 5, 6, 8 To 16
            Return -1
        End Select
    End With
    Return 0
End Function

Function ObjectInitializationFixedArrayField(ByVal FieldId As LongInt, _
    ByRef WorkLeft As LongInt) As Integer

    If ObjectInitializationScalarField(FieldId, -1) = 0 OrElse _
       ContractSymbols(FieldId).FieldArrayRank < 1 Then Return 0
    Dim As LongInt RowIndex = Schema27First("A")
    Dim As Integer Found
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema27Number(RowIndex, 1) = FieldId Then
            If Schema27Value(RowIndex, 4) <> "fixed" Then Return 0
            Found = -1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return Found
End Function

Function ObjectInitializationLayoutFinal(ByVal TypeId As LongInt) As Integer
    Dim As LongInt RowIndex = Schema27Find("K", "symbol", LTrim(Str(TypeId)), _
        "layout-finalized")
    Return (RowIndex > 0 AndAlso Schema27Value(RowIndex, 4) = "1")
End Function

Function ObjectInitializationIndexTypes(ByRef Context As ObjectInitializationContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    Dim As LongInt TypeId, FieldId, FieldCount, CandidateCount, Ordinal
    For TypeId = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "type indexing budget exceeded": Return 0
        With ContractSymbols(TypeId)
            If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT OrElse _
               .OriginText <> "source" OrElse .IsUnion OrElse .BaseTypeId <> 0 OrElse _
               .VirtualTableElements <> 0 OrElse .HasDeclaredFieldCount = 0 OrElse _
               ObjectInitializationLayoutFinal(TypeId) = 0 Then Continue For
            FieldCount = .DeclaredFieldCount
        End With
        CandidateCount = 0
        Dim As String TypeText = LTrim(Str(TypeId))
        Dim As Integer Supported = -1, HasInitializedField
        ' The mixed field chain also contains compiler-generated descriptors
        ' for dynamic arrays. The closure-validated declaration relations
        ' enumerate only source fields, matching DeclaredFieldCount.
        For Ordinal = 1 To FieldCount
            WorkLeft -= 1
            If WorkLeft < 0 Then FailureText = "field indexing budget exceeded": Return 0
            FieldId = Schema27Number(Schema27Find("K", "symbol", TypeText, _
                "declared-field:" + LTrim(Str(Ordinal))), 4)
            If FieldId < 1 OrElse FieldId > UBound(ContractSymbols) Then
                FailureText = "aggregate field list is inconsistent"
                Return 0
            End If
            With ContractSymbols(FieldId)
                If .OwnerId <> TypeId OrElse .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD OrElse _
                   .OriginText <> "source" OrElse .HasFieldArrayRank = 0 Then
                    Supported = 0
                ElseIf .FieldArrayRank <> 0 Then
                    If Context.IncludeArrayFields AndAlso _
                       (.StatusFlags And OBJECT_INITIALIZATION_STATUS_DONTINIT) <> 0 Then
                        If ObjectInitializationFixedArrayField(FieldId, WorkLeft) Then
                            CandidateCount += 1
                            If CandidateCount > OBJECT_INITIALIZATION_FIELD_LIMIT Then
                                FailureText = "aggregate has too many = Any fields": Return 0
                            End If
                            Context.CandidateFields(FieldId) = 2
                        Else
                            Supported = 0
                        End If
                    Else
                        ' The ordinary object analyzer deliberately exempts arrays.
                        HasInitializedField = -1
                    End If
                ElseIf (.StatusFlags And OBJECT_INITIALIZATION_STATUS_DONTINIT) = 0 Then
                    ' FBC initializes ordinary fields before the user body.
                    HasInitializedField = -1
                ElseIf ObjectInitializationScalarField(FieldId) Then
                    CandidateCount += 1
                    If CandidateCount > OBJECT_INITIALIZATION_FIELD_LIMIT Then
                        FailureText = "aggregate has more than " + _
                            LTrim(Str(OBJECT_INITIALIZATION_FIELD_LIMIT)) + " scalar = Any fields"
                        Return 0
                    End If
                    Context.CandidateFields(FieldId) = 1
                Else
                    ' Nested aggregate state needs a field-chain model. A type
                    ' is refused as a unit rather than reporting a partial set.
                    Supported = 0
                End If
            End With
        Next Ordinal
        If Supported AndAlso CandidateCount > 0 Then
            Context.CandidateTypes(TypeId) = 1
            Context.TypeHasInitializedField(TypeId) = Abs(HasInitializedField <> 0)
            Context.TypeCandidateCounts(TypeId) = CByte(CandidateCount)
        Else
            ' Remove provisional fields from an unsupported type.
            For Ordinal = 1 To FieldCount
                WorkLeft -= 1
                If WorkLeft < 0 Then FailureText = "field indexing budget exceeded": Return 0
                FieldId = Schema27Number(Schema27Find("K", "symbol", TypeText, _
                    "declared-field:" + LTrim(Str(Ordinal))), 4)
                If FieldId < 1 OrElse FieldId > UBound(ContractSymbols) Then
                    FailureText = "aggregate field list is inconsistent"
                    Return 0
                End If
                Context.CandidateFields(FieldId) = 0
            Next Ordinal
        End If
    Next TypeId
    Return -1
End Function

Function ObjectInitializationCapabilities(ByVal PhaseRow As LongInt) As Integer
    If PhaseRow < 1 OrElse PhaseRow > Schema27RowCount OrElse _
       Schema27Number(PhaseRow, 4) <> 1 Then Return 0
    Dim As String ModuleText = LTrim(Str(Schema27Rows(PhaseRow).ModuleOrdinal))
    If Schema27Value(Schema27Find("CAP", ModuleText, "symbol-identities"), 3) <> "available" OrElse _
       Schema27Value(Schema27Find("CAP", ModuleText, "lowered-ast"), 3) <> "available" OrElse _
       Schema27Value(Schema27Find("CAP", ModuleText, "direct-source-writes"), 3) <> "available" OrElse _
       Schema27Value(Schema27Find("CAP", ModuleText, "aggregate-field-order"), 3) <> "available" OrElse _
       Schema27Value(Schema27Find("CAP", ModuleText, "procedure-exit-labels"), 3) <> "available" Then Return 0
    Dim As String AccessText = Schema27Value( _
        Schema27Find("CAP", ModuleText, "source-access-roles"), 3)
    Dim As String LinkText = Schema27Value( _
        Schema27Find("CAP", ModuleText, "expression-node-links"), 3)
    Return (Schema20Choice(AccessText, "|partial|available|") <> 0 AndAlso _
        Schema20Choice(LinkText, "|partial|available|") <> 0)
End Function

Function ObjectInitializationIndexProcedures( _
    ByRef Context As ObjectInitializationContext, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer

    Dim As LongInt ProcedureId, TypeId, RowIndex
    For ProcedureId = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "constructor indexing budget exceeded": Return 0
        With ContractSymbols(ProcedureId)
            TypeId = .OwnerId
            If .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC AndAlso _
               .OriginText = "source" AndAlso .ProcedureKind = "constructor" AndAlso _
               .BodyStartLine > 0 AndAlso TypeId > 0 AndAlso _
               TypeId <= UBound(Context.CandidateTypes) AndAlso _
               Context.CandidateTypes(TypeId) Then Context.EligibleProcedures(ProcedureId) = 1
        End With
    Next ProcedureId

    RowIndex = Schema27First("DCL")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "constructor declaration indexing budget exceeded": Return 0
        ProcedureId = Schema27Number(RowIndex, 2)
        If Schema27Value(RowIndex, 3) = "procedure-definition" AndAlso _
           ProcedureId > 0 AndAlso ProcedureId <= UBound(Context.EligibleProcedures) AndAlso _
           Context.EligibleProcedures(ProcedureId) Then
            If Context.ProcedureDefinitionRows(ProcedureId) <> 0 Then
                FailureText = "constructor has multiple definition declarations"
                Return 0
            End If
            Context.ProcedureDefinitionRows(ProcedureId) = RowIndex
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    RowIndex = Schema27First("PH")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "constructor phase indexing budget exceeded": Return 0
        ProcedureId = Schema27Number(RowIndex, 2)
        If ProcedureId > 0 AndAlso ProcedureId <= UBound(Context.EligibleProcedures) AndAlso _
           Context.EligibleProcedures(ProcedureId) AndAlso Schema27Number(RowIndex, 4) = 1 Then
            If Context.ProcedurePhases(ProcedureId) <> 0 Then
                FailureText = "constructor has multiple active semantic phases"
                Return 0
            End If
            Context.ProcedurePhases(ProcedureId) = RowIndex
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    For ProcedureId = 1 To UBound(Context.EligibleProcedures)
        If Context.EligibleProcedures(ProcedureId) = 0 Then Continue For
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "constructor validation budget exceeded": Return 0
        If Context.ProcedurePhases(ProcedureId) = 0 Then
            FailureText = "constructor semantic phase is incomplete"
            Return 0
        End If
        If Context.ProcedureDefinitionRows(ProcedureId) = 0 Then
            FailureText = "constructor definition declaration is incomplete"
            Return 0
        End If
        With ContractSymbols(ProcedureId)
            If .ReceiverParameterId < 1 OrElse .ReceiverParameterId > UBound(ContractSymbols) OrElse _
               .ReceiverVariableId < 1 OrElse .ReceiverVariableId > UBound(ContractSymbols) Then
                FailureText = "constructor receiver identity is incomplete"
                Return 0
            End If
            If .BodyHasOpaqueCode Then Context.UnsafeProcedures(ProcedureId) = 1
        End With
        Dim As LongInt DefinitionRow = Context.ProcedureDefinitionRows(ProcedureId)
        Dim As LongInt LocationRow = Schema27Find("LOC", "declaration", _
            Schema27Value(DefinitionRow, 1), "range")
        Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
        Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
        If LocationRow = 0 OrElse Schema27Value(LocationRow, 11) <> "mapped" OrElse _
           SourceRow = 0 OrElse FileRow = 0 Then
            FailureText = "constructor definition location is incomplete"
            Return 0
        End If
        If ObjectInitializationCapabilities(Context.ProcedurePhases(ProcedureId)) = 0 Then
            FailureText = "constructor semantic capabilities are incomplete"
            Return 0
        End If
    Next ProcedureId
    Return -1
End Function

' -------------------------------------------------------------------------
' Source bindings and receiver ownership
' -------------------------------------------------------------------------

Function ObjectInitializationAccessCode(ByRef RoleText As String) As UByte
    Select Case RoleText
    Case "read": Return OBJECT_INITIALIZATION_ACCESS_READ
    Case "write": Return OBJECT_INITIALIZATION_ACCESS_WRITE
    Case "read-write": Return OBJECT_INITIALIZATION_ACCESS_READ_WRITE
    Case "address": Return OBJECT_INITIALIZATION_ACCESS_ADDRESS
    Case "byref": Return OBJECT_INITIALIZATION_ACCESS_BYREF
    End Select
    Return OBJECT_INITIALIZATION_ACCESS_INVALID
End Function

Function ObjectInitializationBindingProcedure(ByVal BindingId As LongInt) As LongInt
    Dim As LongInt OwnerRow = Schema27Find("OWN", "binding", LTrim(Str(BindingId)))
    If OwnerRow = 0 Then Return 0
    Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(OwnerRow, 3))
    If StatementRow = 0 Then Return 0
    Return Schema27Number(StatementRow, 4)
End Function

Function ObjectInitializationReachesRoot(ByVal NodeId As LongInt, _
    ByVal RootId As LongInt, ParentHeads() As LongInt, _
    NextParents() As LongInt, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0) As Integer

    If NodeId = RootId Then Return -1
    If NodeId < 1 OrElse NodeId > UBound(ParentHeads) Then Return 0
    If Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    Dim As LongInt EdgeRow = ParentHeads(NodeId)
    Do While EdgeRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt ParentId = Schema27Number(EdgeRow, 1)
        If ParentId > 0 AndAlso ParentId <= UBound(ContractNodes) AndAlso _
           ContractNodes(ParentId).RootId = RootId AndAlso _
           ObjectInitializationReachesRoot(ParentId, RootId, ParentHeads(), _
               NextParents(), WorkLeft, Depth + 1) Then Return -1
        EdgeRow = NextParents(EdgeRow)
    Loop
    Return 0
End Function

Function ObjectInitializationMemberOnReceiver(ByVal NodeId As LongInt, _
    ByVal ProcedureId As LongInt, ByRef WorkLeft As LongInt) As Integer

    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse _
       ProcedureId < 1 OrElse ProcedureId > UBound(ContractSymbols) Then Return 0
    If ContractNodes(NodeId).ClassId <> 19 Then Return 0
    Dim As LongInt ReceiverId = ContractSymbols(ProcedureId).ReceiverVariableId
    Dim As LongInt CurrentId = ContractNodes(NodeId).LeftId
    Dim As Integer Depth
    Do While CurrentId > 0 AndAlso CurrentId <= UBound(ContractNodes)
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then
            WorkLeft = -1
            Return 0
        End If
        With ContractNodes(CurrentId)
            If .ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR Then
                If .SymbolId = ReceiverId Then Return 1
                Return 2
            End If
            ' FBC lowers a direct member base through dereference and may add
            ' a value-preserving conversion. Other shapes are not guessed.
            If .ClassId <> 20 AndAlso .ClassId <> 5 Then Return 0
            If .RightId <> 0 Then Return 0
            CurrentId = .LeftId
        End With
    Loop
    Return 0
End Function

Function ObjectInitializationReceiverUsesSafe(ByVal ProcedureId As LongInt, _
    ByRef WorkLeft As LongInt) As Integer

    Dim As LongInt ReceiverId = ContractSymbols(ProcedureId).ReceiverVariableId
    Dim As LongInt TypeId = ContractSymbols(ProcedureId).OwnerId
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        With ContractNodes(NodeId)
            If .OwnerId <> ProcedureId OrElse .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse _
               .SymbolId <> ReceiverId Then Continue For
        End With
        Dim As LongInt ParentId = ContractNodes(NodeId).ParentId
        Dim As Integer Depth, Accepted
        Do While ParentId > 0 AndAlso ParentId <= UBound(ContractNodes)
            WorkLeft -= 1: Depth += 1
            If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then Return 0
            If ContractNodes(ParentId).ClassId = 19 Then
                Dim As LongInt MemberId = ContractNodes(ParentId).SymbolId
                If MemberId > 0 AndAlso MemberId <= UBound(ContractSymbols) AndAlso _
                   ContractSymbols(MemberId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD AndAlso _
                   ContractSymbols(MemberId).OwnerId = TypeId Then Accepted = -1
                Exit Do
            End If
            ParentId = ContractNodes(ParentId).ParentId
        Loop
        ' Whole-object reads, addresses and method receivers may transfer or
        ' mutate fields through an alias. The constructor is skipped as a unit.
        If Accepted = 0 Then Return 0
    Next NodeId
    Return -1
End Function

' -------------------------------------------------------------------------
' Evaluation-order graph and bounded control flow
' -------------------------------------------------------------------------

Function ObjectInitializationTargetWrite(ByVal State As UByte) As UByte
    Dim As UByte Result
    If State And (OBJECT_INITIALIZATION_UNSET_ALONE Or _
       OBJECT_INITIALIZATION_SET_ALONE Or OBJECT_INITIALIZATION_UNKNOWN_ALONE) Then _
        Result Or= OBJECT_INITIALIZATION_SET_ALONE
    If State And (OBJECT_INITIALIZATION_UNSET_WITH_OTHER Or _
       OBJECT_INITIALIZATION_SET_WITH_OTHER Or OBJECT_INITIALIZATION_UNKNOWN_WITH_OTHER) Then _
        Result Or= OBJECT_INITIALIZATION_SET_WITH_OTHER
    Return Result
End Function

Function ObjectInitializationOtherWrite(ByVal State As UByte) As UByte
    Dim As UByte Result = State And (OBJECT_INITIALIZATION_UNSET_WITH_OTHER Or _
        OBJECT_INITIALIZATION_SET_WITH_OTHER Or OBJECT_INITIALIZATION_UNKNOWN_WITH_OTHER)
    If State And OBJECT_INITIALIZATION_UNSET_ALONE Then _
        Result Or= OBJECT_INITIALIZATION_UNSET_WITH_OTHER
    If State And OBJECT_INITIALIZATION_SET_ALONE Then _
        Result Or= OBJECT_INITIALIZATION_SET_WITH_OTHER
    If State And OBJECT_INITIALIZATION_UNKNOWN_ALONE Then _
        Result Or= OBJECT_INITIALIZATION_UNKNOWN_WITH_OTHER
    Return Result
End Function

Function ObjectInitializationTargetUnknown(ByVal State As UByte) As UByte
    Dim As UByte Result
    If State And (OBJECT_INITIALIZATION_UNSET_ALONE Or _
       OBJECT_INITIALIZATION_SET_ALONE Or OBJECT_INITIALIZATION_UNKNOWN_ALONE) Then _
        Result Or= OBJECT_INITIALIZATION_UNKNOWN_ALONE
    If State And (OBJECT_INITIALIZATION_UNSET_WITH_OTHER Or _
       OBJECT_INITIALIZATION_SET_WITH_OTHER Or OBJECT_INITIALIZATION_UNKNOWN_WITH_OTHER) Then _
        Result Or= OBJECT_INITIALIZATION_UNKNOWN_WITH_OTHER
    Return Result
End Function

Function ObjectInitializationApplyNode(ByVal NodeId As LongInt, _
    ByVal TargetFieldId As LongInt, ByVal ProcedureId As LongInt, _
    ByVal Incoming As UByte, ByRef Context As ObjectInitializationContext, _
    ByRef WorkLeft As LongInt) As UByte

    If NodeId < 1 OrElse NodeId > UBound(Context.NodeBindings) Then
        WorkLeft = -1
        Return 0
    End If
    Dim As LongInt BindingId = Context.NodeBindings(NodeId)
    If BindingId = 0 Then Return Incoming
    If BindingId < 1 OrElse BindingId > UBound(Context.BindingSymbols) Then
        WorkLeft = -1
        Return 0
    End If
    Dim As LongInt FieldId = Context.BindingSymbols(BindingId)
    If FieldId < 1 OrElse FieldId > UBound(Context.CandidateFields) OrElse _
       Context.CandidateFields(FieldId) = 0 Then Return Incoming
    Dim As Integer ReceiverState = ObjectInitializationMemberOnReceiver( _
        NodeId, ProcedureId, WorkLeft)
    If ReceiverState = 0 Then WorkLeft = -1: Return 0
    If ReceiverState = 2 Then Return Incoming
    Select Case Context.BindingRoles(BindingId)
    Case OBJECT_INITIALIZATION_ACCESS_READ
        Return Incoming
    Case OBJECT_INITIALIZATION_ACCESS_WRITE
        ' An element write does not establish whole-array initialization. Until
        ' an element/extent proof is available, preserve it as an unknown effect.
        If FieldId = TargetFieldId AndAlso Context.CandidateFields(FieldId) = 2 Then _
            Return ObjectInitializationTargetUnknown(Incoming)
        If FieldId = TargetFieldId Then Return ObjectInitializationTargetWrite(Incoming)
        Return ObjectInitializationOtherWrite(Incoming)
    Case OBJECT_INITIALIZATION_ACCESS_READ_WRITE, _
         OBJECT_INITIALIZATION_ACCESS_ADDRESS, OBJECT_INITIALIZATION_ACCESS_BYREF
        If FieldId = TargetFieldId Then Return ObjectInitializationTargetUnknown(Incoming)
        Return Incoming
    End Select
    WorkLeft = -1
    Return 0
End Function

Function ObjectInitializationEvaluate(ByVal NodeId As LongInt, _
    ByVal TargetFieldId As LongInt, ByVal ProcedureId As LongInt, _
    ByVal Incoming As UByte, ByRef Context As ObjectInitializationContext, _
    ByRef TrueStates As UByte, ByRef FalseStates As UByte, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As UByte

    TrueStates = Incoming: FalseStates = Incoming
    If Incoming = 0 Then Return 0
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then
        WorkLeft = -1: TrueStates = 0: FalseStates = 0
        Return 0
    End If
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then
        WorkLeft = -1: TrueStates = 0: FalseStates = 0
        Return 0
    End If
    Dim As UByte State = Incoming
    Dim As UByte ChildTrue, ChildFalse, LeftTrue, LeftFalse, RightTrue, RightFalse
    Dim As LongInt EdgeRow = Context.Heads(NodeId)
    Dim As LongInt ChildId, ConditionId, TrueId, FalseId
    If ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_IIF Then
        Do While EdgeRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Return 0
            ChildId = Schema27Number(EdgeRow, 2)
            Select Case Schema27Value(EdgeRow, 4)
            Case "condition": ConditionId = ChildId
            Case "true": TrueId = ChildId
            Case "false": FalseId = ChildId
            End Select
            EdgeRow = Context.NextEdges(EdgeRow)
        Loop
        If ConditionId < 1 OrElse ConditionId > UBound(ContractNodes) OrElse _
           TrueId < 1 OrElse TrueId > UBound(ContractNodes) OrElse _
           FalseId < 1 OrElse FalseId > UBound(ContractNodes) Then
            WorkLeft = -1
            Return 0
        End If
        State = ObjectInitializationEvaluate(ConditionId, TargetFieldId, ProcedureId, _
            State, Context, ChildTrue, ChildFalse, WorkLeft, Depth + 1)
        Dim As UByte TrueInput = State, FalseInput = State
        If ContractNodes(ConditionId).BranchTargetId > 0 AndAlso _
           ContractNodes(ConditionId).BranchTargetId = _
           ContractNodes(NodeId).ConditionalFalseTargetId Then
            TrueInput = ChildFalse: FalseInput = ChildTrue
        End If
        Dim As UByte TrueOutput = ObjectInitializationEvaluate(TrueId, _
            TargetFieldId, ProcedureId, TrueInput, Context, LeftTrue, LeftFalse, _
            WorkLeft, Depth + 1)
        Dim As UByte FalseOutput = ObjectInitializationEvaluate(FalseId, _
            TargetFieldId, ProcedureId, FalseInput, Context, RightTrue, _
            RightFalse, WorkLeft, Depth + 1)
        TrueStates = LeftTrue Or RightTrue: FalseStates = LeftFalse Or RightFalse
        Return TrueOutput Or FalseOutput
    End If

    Do While EdgeRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        ChildId = Schema27Number(EdgeRow, 2)
        State = ObjectInitializationEvaluate(ChildId, TargetFieldId, ProcedureId, _
            State, Context, ChildTrue, ChildFalse, WorkLeft, Depth + 1)
        EdgeRow = Context.NextEdges(EdgeRow)
    Loop
    State = ObjectInitializationApplyNode(NodeId, TargetFieldId, ProcedureId, _
        State, Context, WorkLeft)
    TrueStates = State: FalseStates = State
    If ContractNodes(NodeId).BranchTargetId > 0 AndAlso _
       NodeId <> ContractNodes(NodeId).RootId AndAlso _
       Context.IIfConditions(NodeId) = 0 Then
        TrueStates = 0: FalseStates = 0
        Return 0
    End If
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If MemorySizeInteger(NodeId, Magnitude, NegativeValue) Then
        If Magnitude = 0 Then TrueStates = 0 Else FalseStates = 0
    End If
    Return State
End Function

Sub ObjectInitializationQueue(ByVal TargetSlot As LongInt, ByVal State As UByte, _
    ByRef Context As ObjectInitializationContext, ByRef WriteIndex As LongInt, _
    ByRef QueueCount As LongInt, ByRef WorkLeft As LongInt)

    WorkLeft -= 1
    If WorkLeft < 0 OrElse State = 0 OrElse TargetSlot < 1 OrElse _
       TargetSlot > UBound(Context.Incoming) Then Exit Sub
    Dim As UByte Joined = Context.Incoming(TargetSlot) Or State
    If Joined = Context.Incoming(TargetSlot) Then Exit Sub
    Context.Incoming(TargetSlot) = Joined
    If Context.Queued(TargetSlot) Then Exit Sub
    If QueueCount > UBound(Context.Queue) Then WorkLeft = -1: Exit Sub
    Context.Queue(WriteIndex) = TargetSlot
    WriteIndex = (WriteIndex + 1) Mod (UBound(Context.Queue) + 1)
    QueueCount += 1: Context.Queued(TargetSlot) = 1
End Sub

Sub ObjectInitializationFollowEdges(ByVal Slot As LongInt, ByVal State As UByte, _
    ByVal TrueStates As UByte, ByVal FalseStates As UByte, _
    ByRef Context As ObjectInitializationContext, ByRef WriteIndex As LongInt, _
    ByRef QueueCount As LongInt, ByRef ExitStates As UByte, _
    ByRef WorkLeft As LongInt)

    If Slot < 1 OrElse Slot > UBound(Context.Blocks) Then WorkLeft = -1: Exit Sub
    If Context.Blocks(Slot).Terminates Then Exit Sub
    Dim As LongInt RootId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
    If RootId < 1 OrElse RootId > UBound(ContractNodes) Then WorkLeft = -1: Exit Sub
    Dim As LongInt EdgeRow = Context.Blocks(Slot).FirstEdge
    Do While EdgeRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        Dim As String KindText = Schema27Value(EdgeRow, 4)
        Dim As UByte EdgeState = State
        If ContractNodes(RootId).BranchTargetId > 0 Then
            If KindText = "conditional-label" Then EdgeState = TrueStates
            If KindText = "fallthrough" Then EdgeState = FalseStates
        End If
        If KindText = "procedure-exit" Then
            ExitStates Or= EdgeState
        ElseIf Schema20Choice(KindText, _
           "|label|conditional-label|fallthrough|case-label|default-label|") <> 0 Then
            ObjectInitializationQueue Schema27Rows(EdgeRow).WorkValue, EdgeState, _
                Context, WriteIndex, QueueCount, WorkLeft
        End If
        EdgeRow = Schema27Rows(EdgeRow).WorkCount
    Loop
End Sub

' -------------------------------------------------------------------------
' Complete indexing and per-constructor analysis
' -------------------------------------------------------------------------

Function ObjectInitializationIndexEvaluation( _
    ByRef Context As ObjectInitializationContext, ParentHeads() As LongInt, _
    NextParents() As LongInt, ByRef WorkLeft As LongInt) As Integer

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
        NextParents(RowIndex) = ParentHeads(ChildId)
        ParentHeads(ChildId) = RowIndex
        If Schema27Value(RowIndex, 4) = "condition" AndAlso _
           ContractNodes(ParentId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_IIF Then _
            Context.IIfConditions(ChildId) = 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Function ObjectInitializationIndexBindings( _
    ByRef Context As ObjectInitializationContext, ParentHeads() As LongInt, _
    NextParents() As LongInt, ByVal BindingCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    Dim As LongInt RowIndex = Schema27First("B"), BindingId, SymbolId, ProcedureId
    Do While RowIndex > 0
        WorkLeft -= 1: BindingId += 1
        If WorkLeft < 0 OrElse BindingId > BindingCount Then _
            FailureText = "binding indexing budget exceeded": Return 0
        Context.BindingRows(BindingId) = RowIndex
        SymbolId = Schema27Number(RowIndex, 1)
        If SymbolId < 0 OrElse SymbolId > UBound(ContractSymbols) Then _
            FailureText = "binding symbol identity is invalid": Return 0
        Context.BindingSymbols(BindingId) = SymbolId
        Context.BindingProcedures(BindingId) = ObjectInitializationBindingProcedure(BindingId)
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If BindingId <> BindingCount Then FailureText = "binding count is incomplete": Return 0

    RowIndex = Schema27First("ACC")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "access-role indexing budget exceeded": Return 0
        BindingId = Schema27Number(RowIndex, 1)
        If BindingId < 1 OrElse BindingId > BindingCount Then _
            FailureText = "access-role binding is invalid": Return 0
        Dim As UByte RoleCode = ObjectInitializationAccessCode(Schema27Value(RowIndex, 2))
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
        If WorkLeft < 0 Then FailureText = "source-link indexing budget exceeded": Return 0
        If Schema27Value(RowIndex, 1) = "node" AndAlso _
           Schema27Value(RowIndex, 3) = "binding" AndAlso _
           Schema27Value(RowIndex, 5) = "source-binding" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            BindingId = Schema27Number(RowIndex, 4)
            If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse _
               BindingId < 1 OrElse BindingId > BindingCount Then _
                FailureText = "source binding link is invalid": Return 0
            SymbolId = Context.BindingSymbols(BindingId)
            ProcedureId = Context.BindingProcedures(BindingId)
            If SymbolId > 0 AndAlso Context.CandidateFields(SymbolId) AndAlso _
               ProcedureId > 0 AndAlso ProcedureId <= UBound(Context.EligibleProcedures) AndAlso _
               Context.EligibleProcedures(ProcedureId) Then
                If ContractNodes(NodeId).ClassId <> 19 OrElse _
                   ContractNodes(NodeId).SymbolId <> SymbolId OrElse _
                   Context.BindingRoles(BindingId) = 0 OrElse _
                   Context.BindingRoles(BindingId) = OBJECT_INITIALIZATION_ACCESS_INVALID Then
                    FailureText = "constructor field binding is incomplete"
                    Return 0
                Else
                    Dim As LongInt RootId = ContractNodes(NodeId).RootId
                    Dim As LongInt RootRow = Schema27Find("N", LTrim(Str(RootId)))
                    Dim As LongInt Slot = Schema27Rows(RootRow).WorkOrdinal
                    If ObjectInitializationReachesRoot(NodeId, RootId, ParentHeads(), _
                       NextParents(), WorkLeft) = 0 OrElse Slot < 1 OrElse _
                       Slot > UBound(Context.Blocks) OrElse _
                       Context.Blocks(Slot).NodeRow <> RootRow Then
                        FailureText = "constructor field evaluation link is incomplete"
                        Return 0
                    ElseIf Context.NodeBindings(NodeId) = 0 Then
                        Context.NodeBindings(NodeId) = BindingId
                        Context.BindingMapped(BindingId) = 1
                    ElseIf Context.NodeBindings(NodeId) <> BindingId Then
                        FailureText = "constructor field node has conflicting bindings"
                        Return 0
                    End If
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    For BindingId = 1 To BindingCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "binding validation budget exceeded": Return 0
        SymbolId = Context.BindingSymbols(BindingId)
        ProcedureId = Context.BindingProcedures(BindingId)
        If SymbolId < 1 OrElse Context.CandidateFields(SymbolId) = 0 OrElse _
           ProcedureId < 1 OrElse ProcedureId > UBound(Context.EligibleProcedures) OrElse _
           Context.EligibleProcedures(ProcedureId) = 0 OrElse _
           Schema27Value(Context.BindingRows(BindingId), 2) <> "reference" Then Continue For
        Dim As UByte RoleCode = Context.BindingRoles(BindingId)
        If RoleCode = 0 OrElse RoleCode = OBJECT_INITIALIZATION_ACCESS_INVALID Then
            FailureText = "constructor field access role is incomplete"
            Return 0
        ElseIf RoleCode <> OBJECT_INITIALIZATION_ACCESS_READ AndAlso _
               Context.BindingMapped(BindingId) = 0 Then
            FailureText = "constructor field write link is incomplete"
            Return 0
        End If
    Next BindingId
    Return -1
End Function

Function ObjectInitializationIndexBlocks( _
    ByRef Context As ObjectInitializationContext, ByVal BlockCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    For Slot As LongInt = 1 To BlockCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "control-flow indexing budget exceeded": Return 0
        Dim As LongInt PhaseRow = Context.Blocks(Slot).PhaseRow
        If PhaseRow < 1 OrElse PhaseRow > UBound(Context.FirstBlocks) Then _
            FailureText = "control-flow phase is invalid": Return 0
        Context.NextBlocks(Slot) = Context.FirstBlocks(PhaseRow)
        Context.FirstBlocks(PhaseRow) = Slot
        If Context.Blocks(Slot).HasEmbeddedAssembly OrElse _
           (Context.Blocks(Slot).HasOpaqueFlow AndAlso _
            Context.Blocks(Slot).EmbeddedBound = 0) Then Context.UnsafePhases(PhaseRow) = 1
        Dim As LongInt EdgeRow = Context.Blocks(Slot).FirstEdge
        Do While EdgeRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then FailureText = "control-flow edge budget exceeded": Return 0
            If Schema20Choice(Schema27Value(EdgeRow, 4), _
               "|unknown-indirect|unknown-assembly|subroutine-call|subroutine-return|") <> 0 Then _
                Context.UnsafePhases(PhaseRow) = 1
            EdgeRow = Schema27Rows(EdgeRow).WorkCount
        Loop
    Next Slot
    Return -1
End Function

Function ObjectInitializationIndex(ByRef Context As ObjectInitializationContext, _
    ByRef RootPath As String, ByRef WorkLeft As LongInt, _
    ByVal IncludeArrayFields As Integer = 0) As Integer

    Context.IncludeArrayFields = (IncludeArrayFields <> 0)
    Dim As LongInt BlockCount, FlowWork, BindingCount
    Dim As String FailureText
    If IndexCompilerControlFlow(Context.Blocks(), BlockCount, FlowWork, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: object-initialization " + FailureText + " for " + RootPath
        Return 0
    End If
    WorkLeft = MEMORY_SEMANTIC_WORK_LIMIT - (CONTROL_FLOW_WORK_LIMIT - FlowWork)
    PointerFlowConditionalBlocks Context.Blocks(), BlockCount, WorkLeft
    Dim As UByte NoReturnProcedures()
    If ApplyCompilerNoReturnCalls(Context.Blocks(), BlockCount, Context.Reachable(), _
       Context.UnknownPhases(), NoReturnProcedures(), WorkLeft) = 0 Then
        RecordAnalysisFailure "fb-linter: object-initialization reachability is incomplete for " + RootPath
        Return 0
    End If
    BindingCount = Schema27Count("B")
    If BindingCount < 0 OrElse BindingCount > FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES Then
        RecordAnalysisFailure "fb-linter: object-initialization binding count is invalid for " + RootPath
        Return 0
    End If

    ReDim Context.Heads(0 To UBound(ContractNodes))
    ReDim Context.NextEdges(0 To Schema27RowCount)
    ReDim Context.IIfConditions(0 To UBound(ContractNodes))
    ReDim Context.NodeBindings(0 To UBound(ContractNodes))
    ReDim Context.BindingRows(0 To BindingCount)
    ReDim Context.BindingSymbols(0 To BindingCount)
    ReDim Context.BindingProcedures(0 To BindingCount)
    ReDim Context.BindingRoles(0 To BindingCount)
    ReDim Context.BindingMapped(0 To BindingCount)
    ReDim Context.CandidateFields(0 To UBound(ContractSymbols))
    ReDim Context.CandidateTypes(0 To UBound(ContractSymbols))
    ReDim Context.EligibleProcedures(0 To UBound(ContractSymbols))
    ReDim Context.UnsafeProcedures(0 To UBound(ContractSymbols))
    ReDim Context.ProcedurePhases(0 To UBound(ContractSymbols))
    ReDim Context.ProcedureDefinitionRows(0 To UBound(ContractSymbols))
    ReDim Context.TypeHasInitializedField(0 To UBound(ContractSymbols))
    ReDim Context.TypeCandidateCounts(0 To UBound(ContractSymbols))
    ReDim Context.UnsafePhases(0 To Schema27RowCount)
    ReDim Context.FirstBlocks(0 To Schema27RowCount)
    ReDim Context.NextBlocks(0 To BlockCount)
    ReDim Context.Incoming(0 To BlockCount)
    ReDim Context.Queued(0 To BlockCount)
    ReDim Context.Queue(0 To BlockCount)
    ReDim Context.PendingProcedures(0 To 15)
    ReDim Context.PendingMessages(0 To 15)
    Dim As LongInt ParentHeads(), NextParents()
    ReDim ParentHeads(0 To UBound(ContractNodes))
    ReDim NextParents(0 To Schema27RowCount)

    If ObjectInitializationIndexTypes(Context, WorkLeft, FailureText) = 0 OrElse _
       ObjectInitializationIndexProcedures(Context, WorkLeft, FailureText) = 0 OrElse _
       ObjectInitializationIndexEvaluation(Context, ParentHeads(), NextParents(), WorkLeft) = 0 OrElse _
       ObjectInitializationIndexBindings(Context, ParentHeads(), NextParents(), _
           BindingCount, WorkLeft, FailureText) = 0 OrElse _
       ObjectInitializationIndexBlocks(Context, BlockCount, WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then FailureText = "indexing budget exceeded"
        RecordAnalysisFailure "fb-linter: object-initialization " + FailureText + " for " + RootPath
        Return 0
    End If
    For ProcedureId As LongInt = 1 To UBound(Context.EligibleProcedures)
        If Context.EligibleProcedures(ProcedureId) = 0 OrElse _
           Context.UnsafeProcedures(ProcedureId) Then Continue For
        If Context.UnknownPhases(Context.ProcedurePhases(ProcedureId)) OrElse _
           Context.UnsafePhases(Context.ProcedurePhases(ProcedureId)) OrElse _
           ObjectInitializationReceiverUsesSafe(ProcedureId, WorkLeft) = 0 Then _
            Context.UnsafeProcedures(ProcedureId) = 1
    Next ProcedureId
    If WorkLeft < 0 Then
        RecordAnalysisFailure "fb-linter: object-initialization receiver validation budget exceeded for " + RootPath
        Return 0
    End If
    Return -1
End Function

Function ObjectInitializationAnalyzeField(ByVal FieldId As LongInt, _
    ByVal ProcedureId As LongInt, ByRef Context As ObjectInitializationContext, _
    ByRef WorkLeft As LongInt) As Integer

    Dim As LongInt PhaseRow = Context.ProcedurePhases(ProcedureId)
    Dim As LongInt EntryRow = Schema27Alias(Schema27Key("block-ordinal", _
        Schema27Value(PhaseRow, 1), "0"))
    Dim As LongInt EntrySlot = Schema27Rows(EntryRow).WorkOrdinal
    If EntrySlot < 1 OrElse EntrySlot > UBound(Context.Blocks) Then Return 0
    Dim As LongInt Slot = Context.FirstBlocks(PhaseRow)
    Do While Slot > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Context.Incoming(Slot) = 0: Context.Queued(Slot) = 0
        Slot = Context.NextBlocks(Slot)
    Loop
    Dim As LongInt TypeId = ContractSymbols(ProcedureId).OwnerId
    If Context.TypeHasInitializedField(TypeId) Then
        Context.Incoming(EntrySlot) = OBJECT_INITIALIZATION_UNSET_WITH_OTHER
    Else
        Context.Incoming(EntrySlot) = OBJECT_INITIALIZATION_UNSET_ALONE
    End If
    Dim As LongInt ReadIndex, WriteIndex = 1, QueueCount = 1
    Dim As UByte ExitStates
    Context.Queue(0) = EntrySlot: Context.Queued(EntrySlot) = 1
    Do While QueueCount > 0 AndAlso WorkLeft >= 0
        Slot = Context.Queue(ReadIndex)
        ReadIndex = (ReadIndex + 1) Mod (UBound(Context.Queue) + 1)
        QueueCount -= 1: Context.Queued(Slot) = 0
        Dim As LongInt NodeId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
        Dim As UByte TrueStates, FalseStates
        Dim As UByte State = ObjectInitializationEvaluate(NodeId, FieldId, _
            ProcedureId, Context.Incoming(Slot), Context, TrueStates, _
            FalseStates, WorkLeft)
        ObjectInitializationFollowEdges Slot, State, TrueStates, FalseStates, _
            Context, WriteIndex, QueueCount, ExitStates, WorkLeft
    Loop
    Return (WorkLeft >= 0 AndAlso _
        (ExitStates And OBJECT_INITIALIZATION_UNSET_WITH_OTHER) <> 0)
End Function

Function ObjectInitializationAppendPending(ByVal ProcedureId As LongInt, _
    ByRef MessageText As String, ByRef Context As ObjectInitializationContext) As Integer

    If Context.PendingCount >= OBJECT_INITIALIZATION_FINDING_LIMIT Then Return 0
    If Context.PendingCount > UBound(Context.PendingProcedures) Then
        Dim As LongInt NewCapacity = (UBound(Context.PendingProcedures) + 1) * 2
        If NewCapacity > OBJECT_INITIALIZATION_FINDING_LIMIT Then _
            NewCapacity = OBJECT_INITIALIZATION_FINDING_LIMIT
        ReDim Preserve Context.PendingProcedures(0 To NewCapacity - 1)
        ReDim Preserve Context.PendingMessages(0 To NewCapacity - 1)
    End If
    Context.PendingProcedures(Context.PendingCount) = ProcedureId
    Context.PendingMessages(Context.PendingCount) = MessageText
    Context.PendingCount += 1
    Return -1
End Function

Function ObjectInitializationAnalyzeConstructor(ByVal ProcedureId As LongInt, _
    ByRef Context As ObjectInitializationContext, ByRef WorkLeft As LongInt) As Integer

    Dim As LongInt TypeId = ContractSymbols(ProcedureId).OwnerId
    Dim As LongInt FieldId, MissingCount, NamedCount, CandidateCount
    Dim As LongInt CandidateIds(0 To OBJECT_INITIALIZATION_FIELD_LIMIT - 1)
    Dim As String TypeText = LTrim(Str(TypeId)), NamesText
    For Ordinal As LongInt = 1 To ContractSymbols(TypeId).DeclaredFieldCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        FieldId = Schema27Number(Schema27Find("K", "symbol", TypeText, _
            "declared-field:" + LTrim(Str(Ordinal))), 4)
        If FieldId < 1 OrElse FieldId > UBound(Context.CandidateFields) Then Return 0
        If Context.CandidateFields(FieldId) Then
            If CandidateCount >= OBJECT_INITIALIZATION_FIELD_LIMIT Then Return 0
            CandidateIds(CandidateCount) = FieldId: CandidateCount += 1
        End If
    Next Ordinal
    If CandidateCount <> Context.TypeCandidateCounts(TypeId) Then Return 0
    ' The declared ordinals already follow source order, including when a
    ' dynamic array also has compiler-only descriptor fields.
    For CandidateIndex As LongInt = 0 To CandidateCount - 1
        FieldId = CandidateIds(CandidateIndex)
        If ObjectInitializationAnalyzeField(FieldId, ProcedureId, Context, WorkLeft) Then
            MissingCount += 1
            If NamedCount < 8 Then
                If Len(NamesText) > 0 Then NamesText += ", "
                NamesText += ContractSymbols(FieldId).NameText
                NamedCount += 1
            End If
        End If
    Next CandidateIndex
    If WorkLeft < 0 Then Return 0
    If MissingCount = 0 Then Return -1
    Dim As String MessageText = "constructor can return normally with explicit Any field"
    If MissingCount <> 1 Then MessageText += "s"
    MessageText += " " + NamesText
    If MissingCount > NamedCount Then MessageText += " and " + _
        LTrim(Str(MissingCount - NamedCount)) + " more"
    MessageText += " still uninitialized."
    Return ObjectInitializationAppendPending(ProcedureId, MessageText, Context)
End Function

' -------------------------------------------------------------------------
' Atomic entry point and constructor-level reporting
' -------------------------------------------------------------------------

Sub ObjectInitializationReport(ByVal ProcedureId As LongInt, _
    ByRef MessageText As String, ByRef Context As ObjectInitializationContext)

    If ProcedureId < 1 OrElse ProcedureId > UBound(Context.ProcedureDefinitionRows) Then Exit Sub
    Dim As LongInt DeclarationRow = Context.ProcedureDefinitionRows(ProcedureId)
    Dim As LongInt LocationRow = Schema27Find("LOC", "declaration", _
        Schema27Value(DeclarationRow, 1), "range")
    If LocationRow = 0 OrElse Schema27Value(LocationRow, 11) <> "mapped" Then Exit Sub
    Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
    Dim As LongInt LineValue = Schema27Number(LocationRow, 5)
    Dim As LongInt ColumnValue = Schema27Number(LocationRow, 6)
    If FileRow = 0 OrElse LineValue < 1 OrElse _
       LineValue > CONSTRUCT_METRIC_POSITION_LIMIT OrElse ColumnValue < 0 OrElse _
       ColumnValue >= CONSTRUCT_METRIC_POSITION_LIMIT Then Exit Sub
    Dim As String SitePath = Schema27Value(FileRow, 2)
    ConstantReportAt SitePath, CInt(LineValue), CInt(ColumnValue + 1), "FBL-INIT-002", _
        MessageText, "init"
End Sub

Sub RunObjectInitializationChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse _
       RuleIsEnabled("FBL-INIT-002", "init") = 0 OrElse _
       Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then Exit Sub
    Dim As ObjectInitializationContext Context
    Dim As LongInt WorkLeft
    If ObjectInitializationIndex(Context, RootPath, WorkLeft) = 0 Then Exit Sub
    For ProcedureId As LongInt = 1 To UBound(Context.EligibleProcedures)
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit For
        If Context.EligibleProcedures(ProcedureId) AndAlso _
           Context.UnsafeProcedures(ProcedureId) = 0 Then
            If ObjectInitializationAnalyzeConstructor(ProcedureId, Context, WorkLeft) = 0 Then
                If WorkLeft < 0 Then
                    RecordAnalysisFailure "fb-linter: object-initialization value-flow budget exceeded for " + RootPath
                Else
                    RecordAnalysisFailure "fb-linter: object-initialization constructor field analysis is incomplete for " + RootPath
                End If
                ' Pending findings become visible only after every eligible
                ' constructor completes, including internal consistency checks.
                Exit Sub
            End If
        End If
    Next ProcedureId
    If WorkLeft < 0 Then
        RecordAnalysisFailure "fb-linter: object-initialization value-flow budget exceeded for " + RootPath
        Exit Sub
    End If
    For PendingIndex As LongInt = 0 To Context.PendingCount - 1
        ObjectInitializationReport Context.PendingProcedures(PendingIndex), _
            Context.PendingMessages(PendingIndex), Context
    Next PendingIndex
End Sub

#EndIf
' end of fb_linter_object_initialization_rules.bi
