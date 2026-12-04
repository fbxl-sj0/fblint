' Project: fb-linter late initialization policy
' File: fb_linter_late_init_inputs.bi
' Purpose: Establish declaration, first-use and trivial-lifetime identities.
' Responsibilities: Bound access roles, scope ancestry and selected assignments.
' This file intentionally does NOT parse source declarations or infer aliases.
#Ifndef FB_LINTER_LATE_INIT_INPUTS_BI
#Define FB_LINTER_LATE_INIT_INPUTS_BI

Const LATE_INIT_WORK_LIMIT As LongInt = 64000000
Const LATE_INIT_MEMORY_LIMIT As LongInt = 256 * 1024 * 1024
Const LATE_INIT_FINDING_LIMIT As LongInt = 100000
' Required 1.20.4 core/fbint.bi FB_TOKEN identities. They remain valid after
' OPTION NOKEYWORD removes a name from the mutable keyword symbol table.
Const LATE_INIT_GOTO_TOKEN As LongInt = 395
Const LATE_INIT_GOSUB_TOKEN As LongInt = 396
Const LATE_INIT_RETURN_TOKEN As LongInt = 394
Const LATE_INIT_ON_TOKEN As LongInt = 500
Const LATE_INIT_RESUME_TOKEN As LongInt = 504

Type LateInitContext
    HasErrorControl As Integer
    TypeStates(Any) As UByte
    TypeHooks(Any) As UByte
    OpaqueProcedures(Any) As UByte
    Candidates(Any) As UByte
    UnsafeSymbols(Any) As UByte
    Declarations(Any) As Long
    ProcedureOwners(Any) As Long
    DeclarationBindings(Any) As Long
    FirstUses(Any) As Long
    ReferenceHeads(Any) As Long
    ReferenceNext(Any) As Long
    BindingRows(Any) As Long
    BindingStatements(Any) As Long
    BindingRoles(Any) As UByte
    AssignmentSlots(Any) As Long
    ArmHeads(Any) As Long
    ArmNext(Any) As Long
    Claims(Any) As Long
    LifetimeRanks(Any) As Long
    ScopeBlocks(Any) As Long
    ConditionCleanup(Any) As UByte
End Type

' Managed descriptors share cleanup ordering; pointer forms are ordinary
' scalar values. The wire datatype IDs are validated by the shared reader.
Private Function LateInitManagedStringType(ByVal Dtype As LongInt) As Integer
    Select Case Dtype And &H1FF
    Case 17, 26: Return -1
    End Select
    Return 0
End Function

Private Function LateInitSymbolModule(ByVal SymbolId As LongInt) As LongInt
    Dim As LongInt SymbolRow = Schema27Find("S", LTrim(Str(SymbolId)))
    If SymbolRow = 0 Then Return 0
    Return Schema27Rows(SymbolRow).ModuleOrdinal
End Function

Private Function LateInitValueType(ByVal Dtype As LongInt, ByVal SubtypeId As LongInt, ByVal ModuleOrdinal As LongInt, ByVal AllowString As Integer, _
    ByRef Context As LateInitContext, ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > NUMERIC_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    If (Dtype And &H1E0) <> 0 Then Return -1
    Select Case Dtype And 31
    Case 1 To 16, 18
        Return -1
    Case 17, 26
        Return AllowString
    Case 27, 28
        ' Wide scalar values have no user-defined lifetime. Reuse the
        ' shared type-layout guard without requiring a 128-bit value carrier.
        Return Schema27WideIntegerType(Dtype, ModuleOrdinal)
    Case 20, 23
    Case Else: Return 0
    End Select
    Dim As LongInt TypeId = EnumCanonicalSymbolId(SubtypeId)
    If TypeId < 1 Then Return 0
    If Context.TypeStates(TypeId) = 2 Then Return -1
    If Context.TypeStates(TypeId) <> 0 Then Return 0
    Context.TypeStates(TypeId) = 1
    With ContractSymbols(TypeId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT OrElse .HasDeclaredFieldCount = 0 OrElse _
           .BaseTypeId > 0 OrElse .VirtualTableElements > 0 OrElse .VirtualTableId > 0 OrElse _
           .DefaultConstructorId > 0 OrElse .DestructorId > 0 OrElse .CopyConstructorId > 0 OrElse _
           .ConstCopyConstructorId > 0 OrElse .CopyAssignmentId > 0 OrElse .ConstCopyAssignmentId > 0 OrElse _
           Context.TypeHooks(TypeId) Then Context.TypeStates(TypeId) = 3: Return 0
        Dim As LongInt FieldId = .FirstField, FieldCount
        Do While FieldId > 0
            WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
            FieldCount += 1
            If FieldCount > .DeclaredFieldCount OrElse ContractSymbols(FieldId).OwnerId <> TypeId OrElse _
               ContractSymbols(FieldId).ArrayIsRuntime OrElse ContractSymbols(FieldId).FieldArrayRank < 0 OrElse _
               LateInitValueType(ContractSymbols(FieldId).DataTypeId, ContractSymbols(FieldId).SubTypeId, _
                   LateInitSymbolModule(FieldId), 0, Context, WorkLeft, Depth + 1) = 0 Then
                Context.TypeStates(TypeId) = 3: Return 0
            End If
            FieldId = ContractSymbols(FieldId).NextField
        Loop
        If WorkLeft < 0 OrElse FieldCount <> .DeclaredFieldCount Then Context.TypeStates(TypeId) = 3: Return 0
    End With
    Context.TypeStates(TypeId) = 2
    Return -1
End Function

Private Function LateInitProcedureOwner(ByVal SymbolId As LongInt, ByRef WorkLeft As LongInt) As LongInt
    Dim As LongInt OwnerId = ContractSymbols(SymbolId).OwnerId
    For Depth As Integer = 0 To NUMERIC_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1: If WorkLeft < 0 OrElse OwnerId < 1 Then Return 0
        If ContractSymbols(OwnerId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then Return OwnerId
        OwnerId = ContractSymbols(OwnerId).OwnerId
    Next Depth
    WorkLeft = -1: Return 0
End Function

Private Function LateInitCandidate(ByVal SymbolId As LongInt, ByRef Context As LateInitContext, ByRef WorkLeft As LongInt) As Integer
    If Context.HasErrorControl Then Return 0
    With ContractSymbols(SymbolId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse .OriginText <> "source" OrElse _
           .StorageText <> "local" OrElse .ArrayRank <> 0 OrElse .OwnerId < 1 Then Return 0
        Dim As LongInt ProcedureId = LateInitProcedureOwner(SymbolId, WorkLeft)
        If ProcedureId < 1 Then Return 0
        If ContractSymbols(ProcedureId).OriginText <> "source" OrElse Context.OpaqueProcedures(ProcedureId) Then Return 0
        Context.ProcedureOwners(SymbolId) = CLng(ProcedureId)
        Dim As LongInt Rejected = FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC
        If (.Attributes And Rejected) OrElse (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) = 0 Then Return 0
        Return LateInitValueType(.DataTypeId, .SubTypeId, LateInitSymbolModule(SymbolId), -1, Context, WorkLeft)
    End With
End Function

Private Function LateInitTopStatement(ByVal StatementRow As LongInt, ByVal BlockId As LongInt, ByRef WorkLeft As LongInt) As LongInt
    For Depth As Integer = 0 To NUMERIC_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1: If WorkLeft < 0 OrElse StatementRow < 1 Then Return 0
        If Schema27Number(StatementRow, 2) > 0 Then
            StatementRow = Schema27Find("ST", Schema27Value(StatementRow, 2))
            Continue For
        End If
        Dim As LongInt CurrentBlock = Schema27Number(StatementRow, 3)
        If CurrentBlock = BlockId Then Return StatementRow
        Dim As LongInt BlockRow = Schema27Find("BLK", LTrim(Str(CurrentBlock)))
        If BlockRow = 0 OrElse Schema27Number(BlockRow, 2) = 0 Then Return 0
        Dim As LongInt HeaderRow = Schema27Find("ST", Schema27Value(BlockRow, 3))
        If HeaderRow = StatementRow Then Return 0
        StatementRow = HeaderRow
    Next Depth
    WorkLeft = -1: Return 0
End Function

Private Function LateInitSingleStatement(ByVal StatementRow As LongInt, ByRef Context As LateInitContext, ByRef WorkLeft As LongInt) As LongInt
    For Depth As Integer = 0 To NUMERIC_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt ScopeRow = Context.ScopeBlocks(StatementRow), RowIndex
        If ScopeRow = 0 Then Return StatementRow
        Dim As LongInt EndStatement = Schema27Number(Schema27Find("BEND", Schema27Value(ScopeRow, 1)), 2), OnlyStatement
        RowIndex = Schema27Rows(StatementRow).NextTag
        Do While RowIndex > 0 AndAlso Schema27Number(RowIndex, 1) <> EndStatement
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            If Schema27Value(RowIndex, 3) = Schema27Value(ScopeRow, 1) AndAlso Schema27Number(RowIndex, 2) = 0 Then
                If OnlyStatement > 0 Then Return 0
                OnlyStatement = RowIndex
            End If
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
        If RowIndex = 0 OrElse OnlyStatement = 0 Then Return 0
        StatementRow = OnlyStatement
    Next Depth
    WorkLeft = -1: Return 0
End Function

Private Function LateInitAssignment(ByVal StatementRow As LongInt, ByVal SymbolId As LongInt, Assignments() As AssignmentInput, _
    ByRef Context As LateInitContext, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt Slot = Context.AssignmentSlots(StatementRow)
    If Slot < 1 Then Return 0
    With Assignments(Slot)
        If Schema27Value(.CountRow, 4) <> "1" OrElse .TargetRow > 0 OrElse .MacroOriginRow > 0 Then Return 0
        Dim As String Payload = Schema27Value(.PropertyRow, 4)
        If FblintTsvField(Payload, 2) <> "copy" OrElse FblintTsvField(Payload, 4) <> "builtin" Then Return 0
        Dim As SemanticExpressionFact LeftValue
        If SemanticExpressionRead(Schema27Number(.LeftRow, 1), LeftValue) = 0 Then FailureText = "late initialization destination is missing": Return 0
        If LeftValue.ClassId <> 17 OrElse EnumCanonicalSymbolId(LeftValue.SymbolId) <> SymbolId Then Return 0
        If .LocationRow = 0 OrElse Schema27Value(.LocationRow, 11) <> "mapped" Then
            FailureText = "late initialization assignment origin is missing": Return 0
        End If
    End With
    Context.Claims(StatementRow) = CLng(SymbolId)
    Return -1
End Function

Private Function LateInitIndexBindings(ByRef Context As LateInitContext, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt BindingCount = Schema27Count("B"), BindingId, RowIndex = Schema27First("B")
    ReDim Context.BindingRows(0 To BindingCount): ReDim Context.BindingStatements(0 To BindingCount)
    ReDim Context.BindingRoles(0 To BindingCount): ReDim Context.ReferenceNext(0 To BindingCount)
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        BindingId += 1: Context.BindingRows(BindingId) = CLng(RowIndex)
        Dim As LongInt SymbolId = EnumCanonicalSymbolId(Schema27Number(RowIndex, 1))
        If SymbolId > 0 AndAlso Context.Candidates(SymbolId) Then
            Dim As String RoleText = Schema27Value(RowIndex, 2)
            If RoleText = "declaration" Then
                If Context.DeclarationBindings(SymbolId) Then Context.UnsafeSymbols(SymbolId) = 1
                Context.DeclarationBindings(SymbolId) = CLng(BindingId)
            ElseIf RoleText = "reference" Then
                Dim As LongInt OwnerRow = Schema27Find("OWN", "binding", LTrim(Str(BindingId)))
                Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(OwnerRow, 3))
                If StatementRow = 0 Then FailureText = "late initialization binding owner is missing": Return 0
                If Schema27Number(StatementRow, 4) <> Context.ProcedureOwners(SymbolId) Then Context.UnsafeSymbols(SymbolId) = 1
                Context.BindingStatements(BindingId) = CLng(StatementRow)
                If Context.FirstUses(SymbolId) = 0 Then Context.FirstUses(SymbolId) = CLng(BindingId)
                Context.ReferenceNext(BindingId) = Context.ReferenceHeads(SymbolId): Context.ReferenceHeads(SymbolId) = CLng(BindingId)
            Else
                Context.UnsafeSymbols(SymbolId) = 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("ACC")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        BindingId = Schema27Number(RowIndex, 1)
        If BindingId < 1 OrElse BindingId > BindingCount Then FailureText = "late initialization access identity is invalid": Return 0
        Dim As UByte AccessCode
        Select Case Schema27Value(RowIndex, 2)
        Case "read": AccessCode = 1
        Case "write": AccessCode = 2
        Case "read-write": AccessCode = 3
        Case Else: AccessCode = 4
        End Select
        If Context.BindingRoles(BindingId) AndAlso Context.BindingRoles(BindingId) <> AccessCode Then AccessCode = 4
        Context.BindingRoles(BindingId) = AccessCode
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For BindingId = 1 To BindingCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        RowIndex = Context.BindingRows(BindingId)
        Dim As LongInt SymbolId = EnumCanonicalSymbolId(Schema27Number(RowIndex, 1))
        If SymbolId > 0 AndAlso Context.Candidates(SymbolId) AndAlso Schema27Value(RowIndex, 2) = "reference" Then
            ' An escaped local can be observed indirectly across repeated
            ' scope entry. Unknown source access also blocks the entire local.
            If Context.BindingRoles(BindingId) = 0 OrElse Context.BindingRoles(BindingId) = 4 Then Context.UnsafeSymbols(SymbolId) = 1
        End If
    Next BindingId
    Return -1
End Function

#EndIf
' end of fb_linter_late_init_inputs.bi
