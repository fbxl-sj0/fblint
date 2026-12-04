''
'' Project: fb-linter significant destructor lifetime analysis
'' File: fb_linter_significant_drop.bi
'' Purpose: Find configured resource objects retained past their final use.
'' Responsibilities: Exact destructor types, source uses, lexical scopes and CFG proof.
'' This file intentionally does NOT call destructors, infer resource types or rewrite scopes.
''

#Ifndef FB_LINTER_SIGNIFICANT_DROP_BI
#Define FB_LINTER_SIGNIFICANT_DROP_BI
#Include Once "fb_linter_native_lifetime.bi"

Const SIGNIFICANT_DROP_RULE As String = "FBL-LIFE-005"
Const SIGNIFICANT_DROP_WORK_LIMIT As LongInt = 96 * 1000 * 1000
Const SIGNIFICANT_DROP_SITE_LIMIT As LongInt = 30000

Type SignificantDropContext
    Candidates(Any) As UByte
    UnsafeSymbols(Any) As UByte
    DirectTypes(Any) As UByte
    TypeStates(Any) As UByte
    CleanupCalls(Any) As UByte
    ProcedureOwners(Any) As Long
    DeclarationBindings(Any) As Long
    DeclarationStatements(Any) As Long
    ReferenceHeads(Any) As Long
    ReferenceNext(Any) As Long
    ReferenceStatements(Any) As Long
    ReferenceRoles(Any) As UByte
    StatementRanks(Any) As Long
    NextDirectStatement(Any) As Long
    FirstDirectStatement(Any) As Long
    LastDirectStatement(Any) As Long
    ContainsExpensiveWork(Any) As UByte
    LaterExpensiveStamp(Any) As Long
    Blocks(Any) As CompilerControlBlock
    BlockCount As LongInt
End Type

Type SignificantDropFinding
    Site As FormalSpanFinding
    MessageText As String
End Type

'' -------------------------------------------------------------------------
'' Configured destructor-bearing type closure
'' -------------------------------------------------------------------------

' Compare a scalar value with the compiler-owned aggregate symbol, rather
' than assuming its datatype number is stable between compiler versions.
Private Function SignificantDropValueType(ByVal DataTypeId As LongInt, _
    ByVal SubTypeId As LongInt) As Integer
    If SubTypeId < 1 OrElse SubTypeId > UBound(ContractSymbols) Then Return 0
    Dim As LongInt TypeId = ContractSymbols(SubTypeId).CanonicalId
    If TypeId < 1 OrElse TypeId > UBound(ContractSymbols) OrElse _
       ContractSymbols(TypeId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT Then Return 0
    Return ((DataTypeId And NATIVE_LIFETIME_TYPE_AND_POINTER_MASK) = _
        (ContractSymbols(TypeId).DataTypeId And NATIVE_LIFETIME_TYPE_AND_POINTER_MASK))
End Function

Private Function SignificantDropType(ByVal TypeId As LongInt, _
    ByRef Context As SignificantDropContext, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String, ByVal Depth As Integer = 0) As Integer

    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then
        FailureText = "significant-drop type traversal budget exceeded": Return 0
    End If
    TypeId = EnumCanonicalSymbolId(TypeId)
    If TypeId < 1 OrElse TypeId > UBound(Context.TypeStates) OrElse _
       ContractSymbols(TypeId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT OrElse _
       Schema27Find("U", LTrim(Str(TypeId))) = 0 Then
        FailureText = "significant-drop type observation is missing": Return 0
    End If
    Select Case Context.TypeStates(TypeId)
    Case 1: FailureText = "significant-drop value type graph is cyclic": Return 0
    Case 2: Return 0
    Case 3: Return -1
    End Select

    Context.TypeStates(TypeId) = 1
    Dim As Integer Significant = Context.DirectTypes(TypeId)
    With ContractSymbols(TypeId)
        Dim As LongInt FieldId = .FirstField
        Do While Significant = 0 AndAlso FieldId > 0
            WorkLeft -= 1
            If WorkLeft < 0 OrElse FieldId > UBound(ContractSymbols) Then
                FailureText = "significant-drop field traversal budget exceeded": Return 0
            End If
            With ContractSymbols(FieldId)
                If SignificantDropValueType(.DataTypeId, .SubTypeId) Then _
                    Significant = SignificantDropType(.SubTypeId, Context, WorkLeft, FailureText, Depth + 1)
                FieldId = .NextField
            End With
            If Len(FailureText) Then Return 0
        Loop
        If Significant = 0 AndAlso .BaseTypeId > 0 Then
            Significant = SignificantDropType(.BaseTypeId, Context, WorkLeft, FailureText, Depth + 1)
            If Len(FailureText) Then Return 0
        End If
        If Significant Then
            If .DestructorId = 0 Then
                Significant = 0
            Else
                Dim As String RoleText = "destructor"
                If NativeLifetimeSelectedProcedure(TypeId, .DestructorId, RoleText, _
                   WorkLeft, FailureText) = 0 Then Return 0
            End If
        End If
    End With
    Context.TypeStates(TypeId) = IIf(Significant, 3, 2)
    Return Significant
End Function

Private Function SignificantDropConfigureTypes(ByRef Context As SignificantDropContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    Dim As String PolicyText = ";" + UCase(Options.SignificantDropTypes) + ";"
    For TypeId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "significant-drop type-name budget exceeded": Return 0
        If ContractSymbols(TypeId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT Then Continue For
        Dim As String QualifiedName
        If AncestorQualifiedName(TypeId, QualifiedName, WorkLeft, -1) = 0 Then
            FailureText = "significant-drop type ownership is unavailable": Return 0
        End If
        WorkLeft -= Len(QualifiedName) + Len(PolicyText)
        If WorkLeft < 0 Then FailureText = "significant-drop type-name budget exceeded": Return 0
        If InStr(PolicyText, ";" + UCase(QualifiedName) + ";") Then Context.DirectTypes(TypeId) = 1
    Next TypeId
    Return -1
End Function

Private Function SignificantDropProcedureOwner(ByVal SymbolId As LongInt, _
    ByRef WorkLeft As LongInt) As LongInt

    Dim As LongInt OwnerId = ContractSymbols(SymbolId).OwnerId
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse OwnerId < 1 OrElse OwnerId > UBound(ContractSymbols) Then Return 0
        Select Case ContractSymbols(OwnerId).ClassId
        Case FBLINT_SEMANTIC_SYMBOL_CLASS_PROC: Return OwnerId
        Case 15: OwnerId = ContractSymbols(OwnerId).OwnerId
        Case Else: Return 0
        End Select
    Next Depth
    WorkLeft = -1
    Return 0
End Function

Private Function SignificantDropCandidate(ByVal SymbolId As LongInt, _
    ByRef Context As SignificantDropContext, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer

    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse .OriginText <> "source" OrElse _
           .StorageText <> "local" OrElse .ArrayRank <> 0 OrElse _
           SignificantDropValueType(.DataTypeId, .SubTypeId) = 0 Then Return 0
        Dim As LongInt Rejected = FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC
        If (.Attributes And Rejected) OrElse (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) = 0 Then Return 0
        Dim As LongInt ProcedureId = SignificantDropProcedureOwner(SymbolId, WorkLeft)
        If ProcedureId < 1 Then Return 0
        If ContractSymbols(ProcedureId).OriginText <> "source" OrElse _
           ContractSymbols(ProcedureId).BodyHasOpaqueCode Then Return 0
        If SignificantDropType(.SubTypeId, Context, WorkLeft, FailureText) = 0 Then Return 0
        Context.ProcedureOwners(SymbolId) = CLng(ProcedureId)
    End With
    Return (Len(FailureText) = 0)
End Function

'' -------------------------------------------------------------------------
'' Written declarations, references and selected cleanup
'' -------------------------------------------------------------------------

Private Function SignificantDropIndexBindings(ByRef Context As SignificantDropContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    Dim As LongInt BindingCount = Schema27Count("B"), BindingId, RowIndex = Schema27First("B")
    ReDim Context.ReferenceNext(0 To BindingCount)
    ReDim Context.ReferenceStatements(0 To BindingCount)
    ReDim Context.ReferenceRoles(0 To BindingCount)
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        BindingId += 1
        Dim As LongInt SymbolId = EnumCanonicalSymbolId(Schema27Number(RowIndex, 1))
        If SymbolId > 0 AndAlso SymbolId <= UBound(Context.Candidates) AndAlso Context.Candidates(SymbolId) Then
            Dim As String BindingKind = Schema27Value(RowIndex, 2)
            Dim As LongInt OwnerRow = Schema27Find("OWN", "binding", LTrim(Str(BindingId)))
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(OwnerRow, 3))
            If OwnerRow = 0 OrElse StatementRow = 0 Then
                FailureText = "significant-drop binding ownership is missing": Return 0
            End If
            If Schema27Number(StatementRow, 4) <> Context.ProcedureOwners(SymbolId) Then _
                Context.UnsafeSymbols(SymbolId) = 1
            Select Case BindingKind
            Case "declaration"
                If Context.DeclarationBindings(SymbolId) Then Context.UnsafeSymbols(SymbolId) = 1
                Context.DeclarationBindings(SymbolId) = CLng(BindingId)
                Context.DeclarationStatements(SymbolId) = CLng(StatementRow)
            Case "reference"
                Context.ReferenceStatements(BindingId) = CLng(StatementRow)
                Context.ReferenceNext(BindingId) = Context.ReferenceHeads(SymbolId)
                Context.ReferenceHeads(SymbolId) = CLng(BindingId)
            Case Else
                Context.UnsafeSymbols(SymbolId) = 1
            End Select
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If BindingId <> BindingCount Then FailureText = "significant-drop binding count is inconsistent": Return 0

    RowIndex = Schema27First("ACC")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        BindingId = Schema27Number(RowIndex, 1)
        If BindingId < 1 OrElse BindingId > BindingCount Then
            FailureText = "significant-drop access identity is invalid": Return 0
        End If
        Dim As UByte RoleCode = IIf(Schema27Value(RowIndex, 2) = "read", 1, 2)
        If Context.ReferenceRoles(BindingId) AndAlso Context.ReferenceRoles(BindingId) <> RoleCode Then RoleCode = 2
        Context.ReferenceRoles(BindingId) = RoleCode
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    RowIndex = Schema27First("I")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 4) = "destructor-call" Then
            Dim As LongInt SymbolId = EnumCanonicalSymbolId(Schema27Number(RowIndex, 1))
            If SymbolId > 0 AndAlso SymbolId <= UBound(Context.CleanupCalls) AndAlso Context.Candidates(SymbolId) Then
                Dim As LongInt TypeId = EnumCanonicalSymbolId(Schema27Number(RowIndex, 3))
                If TypeId = EnumCanonicalSymbolId(ContractSymbols(SymbolId).SubTypeId) AndAlso _
                   EnumCanonicalSymbolId(Schema27Number(RowIndex, 2)) = _
                       EnumCanonicalSymbolId(ContractSymbols(TypeId).DestructorId) Then Context.CleanupCalls(SymbolId) = 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    For SymbolId As LongInt = 1 To UBound(Context.Candidates)
        If Context.Candidates(SymbolId) = 0 Then Continue For
        If Context.DeclarationBindings(SymbolId) = 0 OrElse Context.CleanupCalls(SymbolId) = 0 Then _
            Context.UnsafeSymbols(SymbolId) = 1
        BindingId = Context.ReferenceHeads(SymbolId)
        Do While BindingId > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Return 0
            If Context.ReferenceRoles(BindingId) <> 1 Then Context.UnsafeSymbols(SymbolId) = 1
            BindingId = Context.ReferenceNext(BindingId)
        Loop
    Next SymbolId
    Return -1
End Function

'' -------------------------------------------------------------------------
'' Lexical statement ownership and later-work classification
'' -------------------------------------------------------------------------

Private Function SignificantDropTopStatement(ByVal StatementRow As LongInt, _
    ByVal TargetBlock As LongInt, ByRef WorkLeft As LongInt) As LongInt

    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse StatementRow < 1 Then Return 0
        Dim As LongInt ParentId = Schema27Number(StatementRow, 2)
        If ParentId > 0 Then
            StatementRow = Schema27Find("ST", LTrim(Str(ParentId)))
            Continue For
        End If
        Dim As LongInt BlockId = Schema27Number(StatementRow, 3)
        If BlockId = TargetBlock Then Return StatementRow
        Dim As LongInt BlockRow = Schema27Find("BLK", LTrim(Str(BlockId)))
        If BlockRow = 0 OrElse Schema27Number(BlockRow, 2) = 0 Then Return 0
        Dim As LongInt HeaderRow = Schema27Find("ST", Schema27Value(BlockRow, 3))
        If HeaderRow = StatementRow Then Return 0
        StatementRow = HeaderRow
    Next Depth
    WorkLeft = -1
    Return 0
End Function

Private Function SignificantDropCheapNode(ByVal NodeId As LongInt, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As Integer

    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT OrElse _
       NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        Dim As String KindText = Schema27NodeKind(.ClassId)
        Select Case KindText
        Case "constant", "variable", "nop", "debug", "label", "declaration", _
             "scope-begin", "scope-end", "scope-exit"
            Return -1
        Case "load", "conversion"
            If .LeftId = 0 Then Return -1
            Return SignificantDropCheapNode(.LeftId, WorkLeft, Depth + 1)
        Case "sequence"
            If .LeftId > 0 AndAlso SignificantDropCheapNode(.LeftId, WorkLeft, Depth + 1) = 0 Then Return 0
            If .RightId > 0 AndAlso SignificantDropCheapNode(.RightId, WorkLeft, Depth + 1) = 0 Then Return 0
            Return -1
        Case "assignment"
            If .InitializationFlag = 0 OrElse .LeftId < 1 OrElse .RightId < 1 OrElse _
               ContractNodes(.LeftId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR Then Return 0
            Return SignificantDropCheapNode(.RightId, WorkLeft, Depth + 1)
        End Select
    End With
    Return 0
End Function

Private Function SignificantDropMarkExpensive(ByVal StatementRow As LongInt, _
    ByRef Context As SignificantDropContext, ByRef WorkLeft As LongInt) As Integer

    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse StatementRow < 1 OrElse StatementRow > Schema27RowCount Then Return 0
        Context.ContainsExpensiveWork(StatementRow) = 1
        Dim As LongInt ParentId = Schema27Number(StatementRow, 2)
        If ParentId > 0 Then
            StatementRow = Schema27Find("ST", LTrim(Str(ParentId)))
        Else
            Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(StatementRow, 3))
            If BlockRow = 0 OrElse Schema27Number(BlockRow, 2) = 0 Then Return -1
            Dim As LongInt HeaderRow = Schema27Find("ST", Schema27Value(BlockRow, 3))
            If HeaderRow = 0 OrElse HeaderRow = StatementRow Then Return -1
            StatementRow = HeaderRow
        End If
    Next Depth
    WorkLeft = -1
    Return 0
End Function

Private Function SignificantDropIndexStatements(ByRef Context As SignificantDropContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    Dim As LongInt Rank, RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        WorkLeft -= 1: Rank += 1
        If WorkLeft < 0 Then Return 0
        Context.StatementRanks(RowIndex) = CLng(Rank)
        If Schema27Number(RowIndex, 2) = 0 Then
            Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(RowIndex, 3))
            ' Module-level declarations have no executable lexical BLK. They
            ' cannot own an automatic candidate and are outside this index.
            If BlockRow > 0 Then
                Dim As LongInt Previous = Context.LastDirectStatement(BlockRow)
                If Previous > 0 Then Context.NextDirectStatement(Previous) = CLng(RowIndex) _
                    Else Context.FirstDirectStatement(BlockRow) = CLng(RowIndex)
                Context.LastDirectStatement(BlockRow) = CLng(RowIndex)
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    For Slot As LongInt = 1 To Context.BlockCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        With Context.Blocks(Slot)
            If .OwnerRow = 0 Then Continue For
            Dim As LongInt NodeId = Schema27Number(.NodeRow, 1)
            If SignificantDropCheapNode(NodeId, WorkLeft) = 0 Then
                If WorkLeft < 0 OrElse SignificantDropMarkExpensive(.OwnerRow, Context, WorkLeft) = 0 Then Return 0
            End If
        End With
    Next Slot
    Return -1
End Function

'' -------------------------------------------------------------------------
'' Control-flow proof from the last source use to later meaningful work
'' -------------------------------------------------------------------------

Private Function SignificantDropPhaseSafe(ByVal PhaseRow As LongInt, _
    ByRef Context As SignificantDropContext, ByRef WorkLeft As LongInt) As Integer

    For Slot As LongInt = 1 To Context.BlockCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Context.Blocks(Slot).PhaseRow <> PhaseRow Then Continue For
        With Context.Blocks(Slot)
            If .HasOpaqueFlow OrElse .HasEmbeddedAssembly Then Return 0
            Dim As LongInt EdgeRow = .FirstEdge
            Do While EdgeRow > 0
                WorkLeft -= 1
                If WorkLeft < 0 Then Return 0
                If Schema20Choice(Schema27Value(EdgeRow, 4), _
                   "|unknown-indirect|unknown-assembly|subroutine-return|subroutine-call|") Then Return 0
                EdgeRow = Schema27Rows(EdgeRow).WorkCount
            Loop
        End With
    Next Slot
    Return -1
End Function

Private Function SignificantDropIncomingSafe(ByVal PhaseRow As LongInt, _
    ByVal ScopeBlock As LongInt, ByVal DeclarationTop As LongInt, _
    ByVal LastTop As LongInt, ByRef Context As SignificantDropContext, _
    ByRef WorkLeft As LongInt) As Integer

    Dim As LongInt FirstRank = Context.StatementRanks(DeclarationTop)
    Dim As LongInt LastRank = Context.StatementRanks(LastTop)
    For Slot As LongInt = 1 To Context.BlockCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Context.Blocks(Slot).PhaseRow <> PhaseRow Then Continue For
        Dim As LongInt SourceTop = SignificantDropTopStatement(Context.Blocks(Slot).OwnerRow, ScopeBlock, WorkLeft)
        Dim As LongInt SourceRank = IIf(SourceTop > 0, Context.StatementRanks(SourceTop), 0)
        Dim As LongInt EdgeRow = Context.Blocks(Slot).FirstEdge
        Do While EdgeRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Return 0
            Dim As LongInt TargetSlot = Schema27Rows(EdgeRow).WorkValue
            If TargetSlot > 0 AndAlso TargetSlot <= Context.BlockCount Then
                Dim As LongInt TargetTop = SignificantDropTopStatement( _
                    Context.Blocks(TargetSlot).OwnerRow, ScopeBlock, WorkLeft)
                Dim As LongInt TargetRank = IIf(TargetTop > 0, Context.StatementRanks(TargetTop), 0)
                If TargetRank > FirstRank AndAlso TargetRank <= LastRank AndAlso _
                   SourceRank > 0 AndAlso (SourceRank < FirstRank OrElse SourceRank > LastRank) Then Return 0
            End If
            EdgeRow = Schema27Rows(EdgeRow).WorkCount
        Loop
    Next Slot
    Return -1
End Function

Private Function SignificantDropReachesLaterWork(ByVal PhaseRow As LongInt, _
    ByVal ScopeBlock As LongInt, ByVal LastTop As LongInt, ByVal Stamp As LongInt, _
    ByRef Context As SignificantDropContext, Queue() As LongInt, Marks() As LongInt, _
    ByRef WorkLeft As LongInt) As Integer

    Dim As LongInt Count, ReadIndex
    For Slot As LongInt = 1 To Context.BlockCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Context.Blocks(Slot).PhaseRow = PhaseRow AndAlso _
           SignificantDropTopStatement(Context.Blocks(Slot).OwnerRow, ScopeBlock, WorkLeft) = LastTop Then _
            ControlFlowQueue Slot, Queue(), Marks(), Stamp, Count, WorkLeft
    Next Slot
    If Count = 0 OrElse WorkLeft < 0 Then Return 0
    Dim As Integer HasUnknown
    Do While ReadIndex < Count
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt Slot = Queue(ReadIndex): ReadIndex += 1
        Dim As LongInt TopRow = SignificantDropTopStatement(Context.Blocks(Slot).OwnerRow, ScopeBlock, WorkLeft)
        If TopRow > 0 AndAlso Context.LaterExpensiveStamp(TopRow) = Stamp Then Return -1
        If QueueCompilerControlSuccessors(Context.Blocks(), Slot, Queue(), Marks(), Stamp, _
           Count, HasUnknown, WorkLeft) = 0 Then Return 0
    Loop
    Return 0
End Function

'' -------------------------------------------------------------------------
'' Candidate proof and atomic publication
'' -------------------------------------------------------------------------

Private Function SignificantDropStage(ByVal SymbolId As LongInt, _
    ByVal Stamp As LongInt, ByRef Context As SignificantDropContext, _
    Queue() As LongInt, Marks() As LongInt, ByRef FindingValue As SignificantDropFinding, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    If Context.UnsafeSymbols(SymbolId) OrElse Context.ReferenceHeads(SymbolId) = 0 Then Return 0
    Dim As LongInt DeclarationRow = Context.DeclarationStatements(SymbolId)
    Dim As LongInt ScopeBlock = Schema27Number(DeclarationRow, 3)
    Dim As LongInt ScopeRow = Schema27Find("BLK", LTrim(Str(ScopeBlock)))
    Dim As LongInt EndRow = Schema27Find("BEND", LTrim(Str(ScopeBlock)))
    If DeclarationRow = 0 OrElse ScopeRow = 0 OrElse EndRow = 0 Then
        FailureText = "significant-drop cleanup scope is incomplete": Return 0
    End If
    Dim As LongInt DeclarationTop = SignificantDropTopStatement(DeclarationRow, ScopeBlock, WorkLeft)
    If DeclarationTop = 0 Then Return 0
    Dim As LongInt DeclarationRank = Context.StatementRanks(DeclarationTop), LastTop, LastRank
    Dim As LongInt BindingId = Context.ReferenceHeads(SymbolId)
    Do While BindingId > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt TopRow = SignificantDropTopStatement( _
            Context.ReferenceStatements(BindingId), ScopeBlock, WorkLeft)
        If TopRow = 0 OrElse Context.StatementRanks(TopRow) < DeclarationRank Then Return 0
        If Context.StatementRanks(TopRow) > LastRank Then LastTop = TopRow: LastRank = Context.StatementRanks(TopRow)
        BindingId = Context.ReferenceNext(BindingId)
    Loop
    If LastTop = 0 Then Return 0

    Dim As LongInt EndStatementId = Schema27Number(EndRow, 2)
    Dim As LongInt RowIndex = Context.NextDirectStatement(LastTop), LaterCount
    Do While RowIndex > 0 AndAlso Schema27Number(RowIndex, 1) <> EndStatementId
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Context.ContainsExpensiveWork(RowIndex) Then
            Context.LaterExpensiveStamp(RowIndex) = CLng(Stamp): LaterCount += 1
        End If
        RowIndex = Context.NextDirectStatement(RowIndex)
    Loop
    If RowIndex = 0 Then FailureText = "significant-drop scope end is not in statement order": Return 0
    If LaterCount = 0 Then Return 0

    Dim As LongInt ProcedureId = Context.ProcedureOwners(SymbolId), PhaseRow
    RowIndex = Schema27First("PH")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema27Number(RowIndex, 2) = ProcedureId AndAlso Schema27Number(RowIndex, 4) = 1 Then
            If PhaseRow Then FailureText = "significant-drop procedure phase is ambiguous": Return 0
            PhaseRow = RowIndex
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If PhaseRow = 0 Then FailureText = "significant-drop procedure phase is unavailable": Return 0
    If SignificantDropPhaseSafe(PhaseRow, Context, WorkLeft) = 0 OrElse _
       SignificantDropIncomingSafe(PhaseRow, ScopeBlock, DeclarationTop, LastTop, Context, WorkLeft) = 0 OrElse _
       SignificantDropReachesLaterWork(PhaseRow, ScopeBlock, LastTop, Stamp, Context, _
           Queue(), Marks(), WorkLeft) = 0 Then Return 0

    Dim As LongInt BindingRow = Schema27Find("B", LTrim(Str(Context.DeclarationBindings(SymbolId))))
    Dim As LongInt LineValue = Schema27Number(BindingRow, 5), ColumnValue = Schema27Number(BindingRow, 6)
    If BindingRow = 0 OrElse Schema27Number(BindingRow, 3) <> 1 OrElse _
       LineValue < 1 OrElse ColumnValue < 0 Then
        FailureText = "significant-drop declaration location is invalid": Return 0
    End If
    FindingValue.Site.Path = Schema27Value(BindingRow, 4)
    FindingValue.Site.LineNumber = CInt(LineValue): FindingValue.Site.ColumnNumber = CInt(ColumnValue + 1)
    Dim As LongInt TypeId = EnumCanonicalSymbolId(ContractSymbols(SymbolId).SubTypeId)
    Dim As String TypeName
    If AncestorQualifiedName(TypeId, TypeName, WorkLeft, -1) = 0 Then
        FailureText = "significant-drop finding type name is unavailable": Return 0
    End If
    FindingValue.MessageText = "Local object '" + ContractSymbols(SymbolId).NameText + _
        "' of configured significant-drop type '" + TypeName + _
        "' remains alive after its final source use while later work executes in the same lexical block. " + _
        "Narrow the lexical Scope around the declaration and all uses so destruction occurs before that work; " + _
        "do not call the destructor manually. No automatic rewrite is offered."
    WorkLeft -= Len(FindingValue.Site.Path) + Len(FindingValue.MessageText) + SizeOf(SignificantDropFinding)
    If WorkLeft < 0 Then FailureText = "significant-drop finding storage budget exceeded": Return 0
    Return -1
End Function

Sub RunSignificantDropChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled(SIGNIFICANT_DROP_RULE, "lifecycle") = 0 OrElse _
       Len(Options.SignificantDropTypes) = 0 Then Exit Sub
    Dim As String FailureText
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        RecordAnalysisFailure "fb-linter: significant-drop tightening requires a complete compiler model for " + RootPath
        Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String Required(0 To 2) = {"symbol-identities", "declaration-typing-inputs", "macro-reference-origins"}
        For Slot As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Slot)) = 0 Then
                FailureText = "significant-drop source and type observations are unavailable": Exit For
            End If
        Next Slot
        If Len(FailureText) Then Exit For
    Next ModuleOrdinal

    Dim As SignificantDropContext Context
    Dim As LongInt SymbolBound = UBound(ContractSymbols), WorkLeft = SIGNIFICANT_DROP_WORK_LIMIT
    ReDim Context.Candidates(0 To SymbolBound): ReDim Context.UnsafeSymbols(0 To SymbolBound)
    ReDim Context.DirectTypes(0 To SymbolBound): ReDim Context.TypeStates(0 To SymbolBound)
    ReDim Context.CleanupCalls(0 To SymbolBound): ReDim Context.ProcedureOwners(0 To SymbolBound)
    ReDim Context.DeclarationBindings(0 To SymbolBound): ReDim Context.DeclarationStatements(0 To SymbolBound)
    ReDim Context.ReferenceHeads(0 To SymbolBound)
    ReDim Context.StatementRanks(0 To Schema27RowCount): ReDim Context.NextDirectStatement(0 To Schema27RowCount)
    ReDim Context.FirstDirectStatement(0 To Schema27RowCount): ReDim Context.LastDirectStatement(0 To Schema27RowCount)
    ReDim Context.ContainsExpensiveWork(0 To Schema27RowCount): ReDim Context.LaterExpensiveStamp(0 To Schema27RowCount)
    If Len(FailureText) = 0 Then SignificantDropConfigureTypes Context, WorkLeft, FailureText
    If Len(FailureText) = 0 Then
        For SymbolId As LongInt = 1 To SymbolBound
            WorkLeft -= 1
            If WorkLeft < 0 Then Exit For
            Context.Candidates(SymbolId) = Abs(SignificantDropCandidate(SymbolId, Context, WorkLeft, FailureText))
            If Len(FailureText) Then Exit For
        Next SymbolId
    End If
    If Len(FailureText) = 0 AndAlso WorkLeft >= 0 Then _
        If SignificantDropIndexBindings(Context, WorkLeft, FailureText) = 0 AndAlso Len(FailureText) = 0 Then _
            FailureText = "significant-drop binding budget exceeded"
    If Len(FailureText) = 0 AndAlso WorkLeft >= 0 Then
        Dim As LongInt FlowWork
        If IndexCompilerControlFlow(Context.Blocks(), Context.BlockCount, FlowWork, FailureText) = 0 Then
            If Len(FailureText) = 0 Then FailureText = "significant-drop control flow is unavailable"
        Else
            WorkLeft -= CONTROL_FLOW_WORK_LIMIT - FlowWork
        End If
    End If
    If Len(FailureText) = 0 AndAlso WorkLeft >= 0 Then _
        If SignificantDropIndexStatements(Context, WorkLeft, FailureText) = 0 AndAlso Len(FailureText) = 0 Then _
            FailureText = "significant-drop statement budget exceeded"

    Dim As SignificantDropFinding Pending(Any)
    ReDim Pending(0 To 31)
    Dim As LongInt PendingCount, Stamp, Queue(Any), Marks(Any)
    ReDim Queue(0 To Context.BlockCount): ReDim Marks(0 To Context.BlockCount)
    If Len(FailureText) = 0 Then
        For SymbolId As LongInt = 1 To SymbolBound
            WorkLeft -= 1
            If WorkLeft < 0 OrElse Len(FailureText) Then Exit For
            If Context.Candidates(SymbolId) = 0 Then Continue For
            Stamp += 1
            If Stamp <= 0 Then FailureText = "significant-drop traversal stamp overflow": Exit For
            Dim As SignificantDropFinding FindingValue
            If SignificantDropStage(SymbolId, Stamp, Context, Queue(), Marks(), FindingValue, _
               WorkLeft, FailureText) = 0 Then Continue For
            If PendingCount >= SIGNIFICANT_DROP_SITE_LIMIT Then
                FailureText = "significant-drop site limit exceeded": Exit For
            End If
            If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
            Pending(PendingCount) = FindingValue: PendingCount += 1
        Next SymbolId
    End If
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "significant-drop analysis budget exceeded"
    If Len(FailureText) Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    If PendingCount Then
        BeginFindingPublicationPlan WorkLeft
        For Slot As LongInt = 0 To PendingCount - 1
            With Pending(Slot)
                If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, _
                   SIGNIFICANT_DROP_RULE, .MessageText) = 0 Then Exit For
            End With
        Next Slot
        If FinishFindingPublicationPlan() = 0 Then
            RecordAnalysisFailure "fb-linter: significant-drop publication budget exceeded for " + RootPath
            Exit Sub
        End If
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, _
                SIGNIFICANT_DROP_RULE, .MessageText, "lifecycle"
        End With
    Next Slot
End Sub

#EndIf
'' end of fb_linter_significant_drop.bi
