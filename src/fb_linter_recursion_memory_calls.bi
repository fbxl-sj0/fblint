' Project: fb-linter semantic policy
' File: fb_linter_recursion_memory_calls.bi
' Purpose: Add selected source NEW and DELETE applications to recursion analysis.
' Responsibilities: Validate occurrence closure, replay declaration contexts, and coalesce lowered calls.
' This file intentionally does NOT infer operators, callers or replay sites from source text.

' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_RECURSION_MEMORY_CALLS_BI
#Define FB_LINTER_RECURSION_MEMORY_CALLS_BI

#Include Once "fb_linter_recursion_source_calls.bi"

Const FBLINT_MEMORY_APPLICATION_PREFIX As String = "source-memory-application:"
Const FBLINT_MEMORY_APPLICATION_COUNT As String = "source-memory-application-count"

Type FblintSourceMemoryApplication
    ModuleOrdinal As LongInt
    Ordinal As LongInt
    PropertyRow As LongInt
    OperationRow As LongInt
    StatementRow As LongInt
    SourceRow As LongInt
    LocationRow As LongInt
    TargetId As LongInt
    ContextOwnerId As LongInt
    RoleText As String
    ContextText As String
    NextContext As LongInt
End Type

Type FblintMemoryExpectedCall
    CallerId As LongInt
    TargetId As LongInt
    StatementId As LongInt
    ApplicationSlot As LongInt
    RoleText As String
    NextHash As LongInt
    Matched As Integer
End Type

' -------------------------------------------------------------------------
' Identity, source and edge helpers
' -------------------------------------------------------------------------

Private Function FblintMemorySymbol(ByVal RawId As LongInt) As LongInt
    If RawId < 1 OrElse RawId > UBound(ContractSymbols) Then Return 0
    Dim As LongInt Identity = ContractSymbols(RawId).CanonicalId
    If Identity < 1 OrElse Identity > UBound(ContractSymbols) Then Return 0
    Return Identity
End Function

Private Function FblintMemoryRole(ByRef RoleText As String) As Integer
    Select Case RoleText
    Case "allocate", "allocate-array", "deallocate", "deallocate-array"
        Return -1
    End Select
    Return 0
End Function

Private Function FblintMemoryProcedureSlot(ByVal ProcedureId As LongInt, _
    ProcedureSlots() As LongInt) As LongInt
    ProcedureId = FblintMemorySymbol(ProcedureId)
    If ProcedureId < 1 OrElse ProcedureId > UBound(ProcedureSlots) Then Return 0
    Return ProcedureSlots(ProcedureId)
End Function

Private Function FblintMemorySite(ByVal LocationRow As LongInt, ByVal ModuleOrdinal As LongInt, _
    ByRef SitePath As String, ByRef SiteLine As LongInt, ByRef SiteColumn As LongInt, _
    ByRef FailureText As String) As Integer
    SitePath = "": SiteLine = 0: SiteColumn = 0
    If LocationRow = 0 OrElse Schema27Rows(LocationRow).ModuleOrdinal <> ModuleOrdinal Then
        FailureText = "source memory application location is unavailable": Return 0
    End If
    Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
    If SourceRow = 0 OrElse FileRow = 0 OrElse _
       Schema27Rows(SourceRow).ModuleOrdinal <> ModuleOrdinal Then
        FailureText = "source memory application file is unavailable": Return 0
    End If
    SitePath = Schema27Value(FileRow, 2)
    If Len(SitePath) = 0 Then FailureText = "source memory application path is empty": Return 0
    If Schema27Value(LocationRow, 11) <> "mapped" Then Return -1
    SiteLine = Schema27Number(LocationRow, 5): SiteColumn = Schema27Number(LocationRow, 6)
    If SiteLine < 1 OrElse SiteLine > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
       SiteColumn < 0 OrElse SiteColumn >= CONSTRUCT_METRIC_POSITION_LIMIT Then
        FailureText = "source memory application reporting range is invalid": Return 0
    End If
    Return -1
End Function

Private Function FblintMemoryStatementSite(ByVal StatementRow As LongInt, _
    ByVal ModuleOrdinal As LongInt, ByRef SitePath As String, ByRef SiteLine As LongInt, _
    ByRef SiteColumn As LongInt, ByRef FailureText As String) As Integer
    If StatementRow = 0 OrElse Schema27Rows(StatementRow).ModuleOrdinal <> ModuleOrdinal Then
        FailureText = "source memory replay statement is unavailable": Return 0
    End If
    Dim As LongInt LocationRow = Schema27Find("LOC", "statement", _
        Schema27Value(StatementRow, 1), "opening-token")
    Return FblintMemorySite(LocationRow, ModuleOrdinal, SitePath, SiteLine, SiteColumn, FailureText)
End Function

Private Function FblintMemoryAppendEdge(ByVal CallerId As LongInt, ByVal TargetId As LongInt, _
    ByVal SiteStatementId As LongInt, ByVal ExpectedStatementId As LongInt, _
    ByVal ApplicationSlot As LongInt, ByVal LocationRow As LongInt, _
    Applications() As FblintSourceMemoryApplication, ProcedureSlots() As LongInt, _
    Edges() As FblintRecursionGraphEdge, ByRef EdgeCount As LongInt, _
    Expected() As FblintMemoryExpectedCall, ByRef ExpectedCount As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As LongInt CallerSlot = FblintMemoryProcedureSlot(CallerId, ProcedureSlots())
    Dim As LongInt TargetSlot = FblintMemoryProcedureSlot(TargetId, ProcedureSlots())
    If CallerSlot = 0 OrElse TargetSlot = 0 Then Return -1
    If EdgeCount >= FBLINT_RECURSION_GRAPH_LIMIT OrElse ExpectedCount >= FBLINT_RECURSION_GRAPH_LIMIT Then
        FailureText = "source memory recursion edge limit exceeded": Return 0
    End If
    If EdgeCount >= UBound(Edges) Then
        Dim As LongInt NewCapacity = (UBound(Edges) + 1) * 2
        If NewCapacity < 32 Then NewCapacity = 32
        If NewCapacity > FBLINT_RECURSION_GRAPH_LIMIT Then NewCapacity = FBLINT_RECURSION_GRAPH_LIMIT
        ReDim Preserve Edges(1 To NewCapacity)
    End If
    If ExpectedCount >= UBound(Expected) Then
        Dim As LongInt NewCapacity = (UBound(Expected) + 1) * 2
        If NewCapacity < 32 Then NewCapacity = 32
        If NewCapacity > FBLINT_RECURSION_GRAPH_LIMIT Then NewCapacity = FBLINT_RECURSION_GRAPH_LIMIT
        ReDim Preserve Expected(1 To NewCapacity)
    End If
    EdgeCount += 1
    With Edges(EdgeCount)
        .Caller = CallerSlot: .Callee = TargetSlot
        If LocationRow > 0 Then
            If FblintMemorySite(LocationRow, Applications(ApplicationSlot).ModuleOrdinal, _
               .SitePath, .SiteLine, .SiteColumn, FailureText) = 0 Then Return 0
        Else
            Dim As LongInt ReplayStatement = Schema27Find("ST", LTrim(Str(SiteStatementId)))
            If FblintMemoryStatementSite(ReplayStatement, Applications(ApplicationSlot).ModuleOrdinal, _
               .SitePath, .SiteLine, .SiteColumn, FailureText) = 0 Then Return 0
        End If
        .RootKey = FblintRecursionModuleKey(Applications(ApplicationSlot).ModuleOrdinal)
        .Occurrence = Applications(ApplicationSlot).PropertyRow
        If Len(.RootKey) = 0 Then FailureText = "source memory application module is unavailable": Return 0
    End With
    ExpectedCount += 1
    With Expected(ExpectedCount)
        .CallerId = FblintMemorySymbol(CallerId)
        .TargetId = FblintMemorySymbol(TargetId)
        .StatementId = ExpectedStatementId
        .ApplicationSlot = ApplicationSlot
        .RoleText = Applications(ApplicationSlot).RoleText
    End With
    Return -1
End Function

' -------------------------------------------------------------------------
' Atomic occurrence family
' -------------------------------------------------------------------------

Private Function FblintMemoryReadApplications(Applications() As FblintSourceMemoryApplication, _
    ByRef ApplicationCount As LongInt, ByContext() As LongInt, ByFieldType() As LongInt, _
    ByRef HasFieldContexts As Integer, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As LongInt ModuleCount = Schema27Count("M")
    Dim As LongInt Counts(), Offsets(), Seen(), Globals()
    Dim As Integer HasCount(Any)
    ReDim Counts(0 To ModuleCount): ReDim Offsets(0 To ModuleCount + 1)
    ReDim Seen(0 To ModuleCount): ReDim Globals(0 To ModuleCount)
    ReDim HasCount(0 To ModuleCount)
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), _
           "source-memory-applications"), 3) <> "available" Then
            FailureText = "source memory application capability is unavailable": Return 0
        End If
    Next ModuleOrdinal

    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "source memory closure budget exceeded": Return 0
        If Schema27Value(RowIndex, 3) = FBLINT_MEMORY_APPLICATION_COUNT Then
            Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
            If ModuleOrdinal < 1 OrElse ModuleOrdinal > ModuleCount OrElse HasCount(ModuleOrdinal) OrElse _
               FblintParseSemanticInteger(Schema27Value(RowIndex, 4), Counts(ModuleOrdinal)) = 0 OrElse _
               Counts(ModuleOrdinal) < 0 OrElse Counts(ModuleOrdinal) > Schema27RowCount Then
                FailureText = "source memory application count is invalid": Return 0
            End If
            Dim As LongInt GlobalId = FblintMemorySymbol(Schema27Number(RowIndex, 2))
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse GlobalId = 0 OrElse _
               ContractSymbols(GlobalId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_NAMESPACE OrElse _
               ContractSymbols(GlobalId).OwnerId <> 0 Then
                FailureText = "source memory application count owner is invalid": Return 0
            End If
            HasCount(ModuleOrdinal) = -1
            Globals(ModuleOrdinal) = GlobalId
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        If Globals(ModuleOrdinal) = 0 Then FailureText = "source memory application count is missing": Return 0
        Offsets(ModuleOrdinal) = ApplicationCount
        If Counts(ModuleOrdinal) > Schema27RowCount - ApplicationCount Then
            FailureText = "source memory application total is excessive": Return 0
        End If
        ApplicationCount += Counts(ModuleOrdinal)
    Next ModuleOrdinal
    Offsets(ModuleCount + 1) = ApplicationCount
    If ApplicationCount > 0 Then ReDim Applications(1 To ApplicationCount)
    ReDim ByContext(0 To UBound(ContractSymbols)): ReDim ByFieldType(0 To UBound(ContractSymbols))

    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "source memory occurrence budget exceeded": Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        If Left(KeyText, Len(FBLINT_MEMORY_APPLICATION_PREFIX)) = FBLINT_MEMORY_APPLICATION_PREFIX Then
            Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal, Ordinal
            If FblintParseSemanticInteger(Mid(KeyText, Len(FBLINT_MEMORY_APPLICATION_PREFIX) + 1), Ordinal) = 0 OrElse _
               Ordinal <> Seen(ModuleOrdinal) + 1 OrElse Ordinal > Counts(ModuleOrdinal) OrElse _
               Schema27Value(RowIndex, 1) <> "symbol" OrElse _
               FblintMemorySymbol(Schema27Number(RowIndex, 2)) <> Globals(ModuleOrdinal) Then
                FailureText = "source memory applications are reordered or have an invalid owner": Return 0
            End If
            Seen(ModuleOrdinal) += 1
            Dim As LongInt Slot = Offsets(ModuleOrdinal) + Ordinal
            Dim As String Payload = Schema27Value(RowIndex, 4)
            If FblintTsvFieldCount(Payload) <> 5 Then
                FailureText = "source memory application payload is invalid": Return 0
            End If
            With Applications(Slot)
                .ModuleOrdinal = ModuleOrdinal: .Ordinal = Ordinal: .PropertyRow = RowIndex
                .RoleText = FblintTsvField(Payload, 0)
                .ContextText = FblintTsvField(Payload, 4)
                Dim As LongInt StatementId, SourceId
                If FblintMemoryRole(.RoleText) = 0 OrElse _
                   FblintParseSemanticInteger(FblintTsvField(Payload, 1), StatementId) = 0 OrElse _
                   FblintParseSemanticInteger(FblintTsvField(Payload, 2), SourceId) = 0 Then
                    FailureText = "source memory application payload values are invalid": Return 0
                End If
                .StatementRow = Schema27Find("ST", LTrim(Str(StatementId)))
                .SourceRow = Schema27Find("SRC", LTrim(Str(SourceId)))
                Dim As LongInt MacroId
                If FblintParseSemanticInteger(FblintTsvField(Payload, 3), MacroId) = 0 OrElse MacroId < 0 OrElse _
                   .StatementRow = 0 OrElse .SourceRow = 0 OrElse _
                   Schema27Rows(.StatementRow).ModuleOrdinal <> ModuleOrdinal OrElse _
                   Schema27Rows(.SourceRow).ModuleOrdinal <> ModuleOrdinal OrElse _
                   Schema27Number(.StatementRow, 5) <> Schema27Number(.SourceRow, 1) Then
                    FailureText = "source memory application ownership is invalid": Return 0
                End If
                If MacroId > 0 Then
                    Dim As LongInt MacroRow = Schema27Find("MI", LTrim(Str(MacroId)))
                    If MacroRow = 0 OrElse Schema27Rows(MacroRow).ModuleOrdinal <> ModuleOrdinal OrElse _
                       Schema27Value(Schema27Find("MR", "symbol", LTrim(Str(Globals(ModuleOrdinal))), KeyText), 3) <> LTrim(Str(MacroId)) Then
                        FailureText = "source memory application macro is invalid": Return 0
                    End If
                ElseIf Schema27Find("MR", "symbol", LTrim(Str(Globals(ModuleOrdinal))), KeyText) > 0 Then
                    FailureText = "source memory application has an extra macro origin": Return 0
                End If
                .LocationRow = Schema27Find("LOC", "source-context", _
                    Schema27Value(.SourceRow, 1), KeyText)
                If .LocationRow = 0 OrElse Schema27Rows(.LocationRow).ModuleOrdinal <> ModuleOrdinal Then
                    FailureText = "source memory application location is missing": Return 0
                End If
                .OperationRow = RowIndex - 1
                If .OperationRow < 1 OrElse Schema27Value(.OperationRow, 0) <> "O" OrElse _
                   Schema27Rows(.OperationRow).ModuleOrdinal <> ModuleOrdinal Then
                    FailureText = "source memory application lacks its adjacent selected operation": Return 0
                End If
            End With
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        If Seen(ModuleOrdinal) <> Counts(ModuleOrdinal) Then
            FailureText = "source memory application coverage is incomplete": Return 0
        End If
    Next ModuleOrdinal

    Dim As LongInt TargetCounts(), ContextCounts()
    If ApplicationCount > 0 Then ReDim TargetCounts(1 To ApplicationCount): ReDim ContextCounts(1 To ApplicationCount)
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "source memory relation budget exceeded": Return 0
        Dim As String KindText = Schema27Value(RowIndex, 5)
        If KindText = "source-memory-target" OrElse KindText = "source-memory-default-formal" OrElse _
           KindText = "source-memory-field" Then
            Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal, Ordinal = Schema27Number(RowIndex, 6)
            If ModuleOrdinal < 1 OrElse ModuleOrdinal > ModuleCount OrElse Ordinal < 1 OrElse _
               Ordinal > Counts(ModuleOrdinal) OrElse Schema27Value(RowIndex, 1) <> "symbol" OrElse _
               Schema27Value(RowIndex, 3) <> "symbol" OrElse _
               FblintMemorySymbol(Schema27Number(RowIndex, 2)) <> Globals(ModuleOrdinal) Then
                FailureText = "source memory relation shape is invalid": Return 0
            End If
            Dim As LongInt Slot = Offsets(ModuleOrdinal) + Ordinal
            Dim As LongInt TargetId = FblintMemorySymbol(Schema27Number(RowIndex, 4))
            If TargetId = 0 OrElse _
               Schema27Rows(Schema27Find("S", LTrim(Str(TargetId)))).ModuleOrdinal <> ModuleOrdinal Then
                FailureText = "source memory relation target is invalid": Return 0
            End If
            If KindText = "source-memory-target" Then
                TargetCounts(Slot) += 1: Applications(Slot).TargetId = TargetId
            Else
                If (KindText = "source-memory-default-formal" AndAlso _
                    Applications(Slot).ContextText <> "formal-default") OrElse _
                   (KindText = "source-memory-field" AndAlso _
                    Applications(Slot).ContextText <> "field-initializer") Then
                    FailureText = "source memory relation contradicts its context": Return 0
                End If
                ContextCounts(Slot) += 1: Applications(Slot).ContextOwnerId = TargetId
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    Dim As LongInt MemoryOperationCount
    RowIndex = Schema27First("O")
    Do While RowIndex > 0
        If FblintMemoryRole(Schema27Value(RowIndex, 1)) AndAlso Schema27Value(RowIndex, 2) = "overloaded" Then
            MemoryOperationCount += 1
            If RowIndex >= Schema27RowCount OrElse Schema27Value(RowIndex + 1, 0) <> "K" OrElse _
               Left(Schema27Value(RowIndex + 1, 3), Len(FBLINT_MEMORY_APPLICATION_PREFIX)) <> FBLINT_MEMORY_APPLICATION_PREFIX Then
                FailureText = "selected memory operation lacks its adjacent source application": Return 0
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If MemoryOperationCount <> ApplicationCount Then
        FailureText = "selected memory operation coverage is incomplete": Return 0
    End If

    For Slot As LongInt = 1 To ApplicationCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "source memory validation budget exceeded": Return 0
        With Applications(Slot)
            Dim As String OperationPath
            Dim As LongInt OperationLine, OperationColumn
            If FblintMemorySite(.LocationRow, .ModuleOrdinal, OperationPath, _
               OperationLine, OperationColumn, FailureText) = 0 Then Return 0
            If TargetCounts(Slot) <> 1 OrElse .TargetId = 0 OrElse _
               ContractSymbols(.TargetId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
               ContractSymbols(.TargetId).ProcedureKind <> "operator" OrElse _
               ContractSymbols(.TargetId).OperatorText <> .RoleText OrElse _
               Schema27Value(.OperationRow, 1) <> .RoleText OrElse _
               Schema27Value(.OperationRow, 2) <> "overloaded" OrElse _
               FblintMemorySymbol(Schema27Number(.OperationRow, 3)) <> .TargetId Then
                FailureText = "source memory selection contradicts its operator": Return 0
            End If
            If ComparablePath(Schema27Value(.OperationRow, 5)) <> ComparablePath(OperationPath) Then
                FailureText = "source memory operation path disagrees": Return 0
            End If
            If Schema27Number(.OperationRow, 4) <> 0 Then
                If Schema27Value(.LocationRow, 11) <> "mapped" OrElse _
                   Schema27Number(.OperationRow, 6) <> Schema27Number(.LocationRow, 5) OrElse _
                   Schema27Number(.OperationRow, 7) <> Schema27Number(.LocationRow, 6) OrElse _
                   Schema27Number(.OperationRow, 8) <> Schema27Number(.LocationRow, 7) OrElse _
                   Schema27Number(.OperationRow, 9) <> Schema27Number(.LocationRow, 8) Then
                    FailureText = "source memory operation coordinates disagree": Return 0
                End If
            End If
            Select Case .ContextText
            Case "direct"
                If ContextCounts(Slot) <> 0 Then FailureText = "direct memory application has a replay owner": Return 0
            Case "formal-default"
                If ContextCounts(Slot) <> 1 OrElse ContractSymbols(.ContextOwnerId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM Then
                    FailureText = "default memory application lacks its formal": Return 0
                End If
                .NextContext = ByContext(.ContextOwnerId): ByContext(.ContextOwnerId) = Slot
            Case "field-initializer"
                If ContextCounts(Slot) <> 1 OrElse ContractSymbols(.ContextOwnerId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD Then
                    FailureText = "field memory application lacks its field": Return 0
                End If
                Dim As LongInt OwnerType = FblintMemorySymbol(ContractSymbols(.ContextOwnerId).OwnerId)
                If OwnerType = 0 OrElse _
                   ContractSymbols(OwnerType).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT Then
                    FailureText = "field memory application lacks its owning type": Return 0
                End If
                .NextContext = ByFieldType(OwnerType): ByFieldType(OwnerType) = Slot
                HasFieldContexts = -1
            Case Else
                FailureText = "source memory context kind is invalid": Return 0
            End Select
        End With
    Next Slot
    Return -1
End Function

' -------------------------------------------------------------------------
' Replay and lowered-call agreement
' -------------------------------------------------------------------------

Private Function FblintMemoryHash(ByVal CallerId As LongInt, ByVal TargetId As LongInt, _
    ByVal StatementId As LongInt, ByRef RoleText As String, ByVal Mask As LongInt) As LongInt
    Dim As ULongInt Value = CULngInt(CallerId) * 1000003ull Xor CULngInt(TargetId) * 9176ull Xor _
        CULngInt(StatementId) * 131ull
    For Index As Integer = 1 To Len(RoleText)
        Value = (Value * 33ull) Xor Asc(RoleText, Index)
    Next Index
    Return CLngInt(Value And CULngInt(Mask))
End Function

Private Function FblintMemoryMatchExpected(ByVal CallerId As LongInt, ByVal TargetId As LongInt, _
    ByVal StatementId As LongInt, ByRef RoleText As String, Heads() As LongInt, _
    Expected() As FblintMemoryExpectedCall) As Integer
    Dim As LongInt Bucket = FblintMemoryHash(CallerId, TargetId, StatementId, RoleText, UBound(Heads))
    Dim As LongInt Slot = Heads(Bucket)
    Do While Slot > 0
        With Expected(Slot)
            If .Matched = 0 AndAlso .CallerId = CallerId AndAlso .TargetId = TargetId AndAlso _
               .StatementId = StatementId AndAlso .RoleText = RoleText Then .Matched = -1: Return -1
            Slot = .NextHash
        End With
    Loop
    Return 0
End Function

Private Function FblintMemoryMatchFieldBody(ByVal CallerId As LongInt, _
    ByVal TargetId As LongInt, ByVal StatementId As LongInt, ByRef RoleText As String, _
    ByFieldType() As LongInt, Applications() As FblintSourceMemoryApplication, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If CallerId < 1 OrElse CallerId > UBound(ContractSymbols) OrElse _
       ContractSymbols(CallerId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
       ContractSymbols(CallerId).ProcedureKind <> "constructor" Then Return 0
    Dim As LongInt TypeId = FblintMemorySymbol(ContractSymbols(CallerId).OwnerId)
    If TypeId < 1 OrElse TypeId > UBound(ByFieldType) Then Return 0
    Dim As LongInt ApplicationSlot = ByFieldType(TypeId)
    Do While ApplicationSlot > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then
            FailureText = "source memory field-body budget exceeded": Return 0
        End If
        With Applications(ApplicationSlot)
            If .TargetId = TargetId AndAlso .RoleText = RoleText AndAlso _
               Schema27Number(.StatementRow, 1) = StatementId Then Return -1
            ApplicationSlot = .NextContext
        End With
    Loop
    Return 0
End Function

Function FblintCollectSourceMemoryRecursionCalls(Nodes() As FblintRecursionGraphNode, _
    ByVal NodeCount As LongInt, Edges() As FblintRecursionGraphEdge, _
    ByRef EdgeCount As LongInt, ByRef FailureText As String) As Integer
    Erase Edges: EdgeCount = 0: FailureText = ""
    If NodeCount = 0 Then Return -1
    Dim As LongInt ProcedureSlots(Any)
    ReDim ProcedureSlots(0 To UBound(ContractSymbols))
    For Slot As LongInt = 1 To NodeCount
        If Nodes(Slot).ProcedureId < 1 OrElse Nodes(Slot).ProcedureId > UBound(ProcedureSlots) OrElse _
           ProcedureSlots(Nodes(Slot).ProcedureId) <> 0 Then
            FailureText = "source memory procedure index is invalid": Return 0
        End If
        ProcedureSlots(Nodes(Slot).ProcedureId) = Slot
    Next Slot
    ReDim Edges(1 To 31)
    Dim As FblintMemoryExpectedCall Expected(Any)
    ReDim Expected(1 To 31)
    Dim As LongInt ExpectedCount, WorkLeft = CLngInt(Schema27RowCount) * 32 + 4096
    Dim As FblintSourceMemoryApplication Applications(Any)
    Dim As LongInt ApplicationsCount, ByContext(Any), ByFieldType(Any)
    Dim As Integer HasFieldContexts
    If FblintMemoryReadApplications(Applications(), ApplicationsCount, ByContext(), _
       ByFieldType(), HasFieldContexts, WorkLeft, FailureText) = 0 Then Return 0

    For Slot As LongInt = 1 To ApplicationsCount
        With Applications(Slot)
            If .ContextText = "direct" Then
                Dim As LongInt CallerId = Schema27Number(.StatementRow, 4)
                If CallerId > 0 Then
                    Dim As LongInt StatementId = Schema27Number(.StatementRow, 1)
                    If FblintMemoryAppendEdge(CallerId, .TargetId, StatementId, StatementId, _
                       Slot, .LocationRow, Applications(), ProcedureSlots(), Edges(), EdgeCount, _
                       Expected(), ExpectedCount, FailureText) = 0 Then Return 0
                End If
            End If
        End With
    Next Slot

    Dim As LongInt RowIndex = Schema27First("N")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "source memory default replay budget exceeded": Return 0
        Dim As LongInt NodeId = Schema27Number(RowIndex, 1)
        If Schema27Number(RowIndex, 4) = 22 AndAlso _
           Schema27Value(Schema27Find("K", "node", LTrim(Str(NodeId)), "default-argument"), 4) = "1" Then
            Dim As LongInt FormalId = FblintMemorySymbol(ContractNodes(NodeId).SymbolId)
            If FormalId > 0 AndAlso FormalId <= UBound(ByContext) Then
                Dim As LongInt ApplicationSlot = ByContext(FormalId)
                Do While ApplicationSlot > 0
                    WorkLeft -= 1
                    If WorkLeft < 0 Then FailureText = "source memory default edge budget exceeded": Return 0
                    Dim As LongInt ParentId = ContractNodes(NodeId).ParentId, Visits
                    Do While ParentId > 0 AndAlso ContractNodes(ParentId).ClassId = 22
                        ParentId = ContractNodes(ParentId).ParentId: Visits += 1
                        If Visits > UBound(ContractNodes) Then FailureText = "source memory default call chain is cyclic": Return 0
                    Loop
                    If ParentId < 1 OrElse ParentId > UBound(ContractNodes) OrElse ContractNodes(ParentId).ClassId <> 9 Then
                        FailureText = "source memory default lacks its selected call": Return 0
                    End If
                    Dim As LongInt OwnerRow = Schema27Find("OWN", "node", LTrim(Str(ParentId)))
                    Dim As LongInt StatementId = Schema27Number(OwnerRow, 3)
                    If OwnerRow = 0 OrElse StatementId < 1 Then FailureText = "source memory default call owner is unavailable": Return 0
                    If FblintMemoryAppendEdge(ContractNodes(ParentId).OwnerId, _
                       Applications(ApplicationSlot).TargetId, StatementId, 0, ApplicationSlot, 0, Applications(), _
                       ProcedureSlots(), Edges(), EdgeCount, Expected(), ExpectedCount, FailureText) = 0 Then Return 0
                    ApplicationSlot = Applications(ApplicationSlot).NextContext
                Loop
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    If HasFieldContexts Then
        Dim As StaticConstructionObservation Observations(Any)
        ReDim Observations(0 To 31)
        Dim As LongInt ByOwner(Any), ByTarget(Any), ObservationCount
        ReDim ByOwner(0 To UBound(ContractSymbols)): ReDim ByTarget(0 To UBound(ContractSymbols))
        If StaticConstructionRead(Observations(), ObservationCount, ByOwner(), ByTarget(), _
           WorkLeft, FailureText) = 0 Then Return 0
        For ObservationSlot As LongInt = 0 To ObservationCount - 1
            WorkLeft -= 1
            If WorkLeft < 0 Then FailureText = "source memory field replay budget exceeded": Return 0
            Dim As LongInt TypeId = FblintMemorySymbol(Observations(ObservationSlot).TypeId)
            If TypeId < 1 OrElse TypeId > UBound(ByFieldType) Then Continue For
            Dim As LongInt ApplicationSlot = ByFieldType(TypeId)
            Do While ApplicationSlot > 0
                Dim As LongInt StatementId = Schema27Number(Observations(ObservationSlot).StatementRow, 1)
                Dim As LongInt CallerId = Schema27Number(Observations(ObservationSlot).StatementRow, 4)
                If CallerId > 0 Then
                    If FblintMemoryAppendEdge(CallerId, Applications(ApplicationSlot).TargetId, _
                       StatementId, 0, _
                       ApplicationSlot, 0, Applications(), ProcedureSlots(), Edges(), EdgeCount, _
                       Expected(), ExpectedCount, FailureText) = 0 Then Return 0
                End If
                ApplicationSlot = Applications(ApplicationSlot).NextContext
            Loop
        Next ObservationSlot
    End If

    Dim As LongInt HashCapacity = 1
    Do While HashCapacity < ExpectedCount * 2 + 1
        If HashCapacity > FBLINT_RECURSION_GRAPH_LIMIT Then FailureText = "source memory call index is excessive": Return 0
        HashCapacity *= 2
    Loop
    Dim As LongInt Heads(Any)
    ReDim Heads(0 To HashCapacity - 1)
    For Slot As LongInt = 1 To ExpectedCount
        Dim As LongInt Bucket = FblintMemoryHash(Expected(Slot).CallerId, Expected(Slot).TargetId, _
            Expected(Slot).StatementId, Expected(Slot).RoleText, HashCapacity - 1)
        Expected(Slot).NextHash = Heads(Bucket): Heads(Bucket) = Slot
    Next Slot
    RowIndex = Schema27First("N")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "source memory lowered-call budget exceeded": Return 0
        Dim As LongInt NodeId = Schema27Number(RowIndex, 1)
        If Schema27Number(RowIndex, 4) = 9 AndAlso FblintMemoryRole(ContractNodes(NodeId).OperatorText) AndAlso _
           Schema27Value(RowIndex, 7) = "overloaded" Then
            Dim As LongInt TargetId = ContractNodes(NodeId).SymbolId
            If ContractNodes(NodeId).CallKind = "virtual" Then TargetId = ContractNodes(NodeId).StaticTargetId
            Dim As LongInt CallerId = FblintMemorySymbol(ContractNodes(NodeId).OwnerId)
            ' Default and field initializer templates are retained beneath their
            ' declaration symbols. They are not executable call sites; their
            ' validated runtime clones are matched against replay edges below.
            If CallerId > 0 AndAlso _
               ContractSymbols(CallerId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then
                RowIndex = Schema27Rows(RowIndex).NextTag
                Continue Do
            End If
            TargetId = FblintMemorySymbol(TargetId)
            Dim As LongInt OwnerRow = Schema27Find("OWN", "node", LTrim(Str(NodeId)))
            Dim As LongInt StatementId = Schema27Number(OwnerRow, 3)
            Dim As Integer Matched
            Dim As Integer FieldBodyMatched = FblintMemoryMatchFieldBody(CallerId, TargetId, _
                StatementId, ContractNodes(NodeId).OperatorText, ByFieldType(), _
                Applications(), WorkLeft, FailureText)
            If Len(FailureText) Then Return 0
            If CallerId > 0 AndAlso _
               FblintMemoryProcedureSlot(CallerId, ProcedureSlots()) = 0 Then
                If ContractSymbols(CallerId).ProcedureKind = "constructor" AndAlso _
                   FieldBodyMatched = 0 Then
                    FailureText = "lowered constructor memory call has no matching field application": Return 0
                End If
                RowIndex = Schema27Rows(RowIndex).NextTag
                Continue Do
            End If
            If CallerId > 0 AndAlso TargetId > 0 AndAlso StatementId > 0 Then
                Matched = FblintMemoryMatchExpected(CallerId, TargetId, StatementId, _
                    ContractNodes(NodeId).OperatorText, Heads(), Expected())
                If Matched = 0 Then Matched = FblintMemoryMatchExpected(CallerId, TargetId, 0, _
                    ContractNodes(NodeId).OperatorText, Heads(), Expected())
                If Matched = 0 Then Matched = FieldBodyMatched
            End If
            If Matched = 0 Then
                FailureText = "lowered memory call has no matching source application": Return 0
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If EdgeCount > 0 Then ReDim Preserve Edges(1 To EdgeCount) Else Erase Edges
    Return -1
End Function

' -------------------------------------------------------------------------
' Combined private rule runner
' -------------------------------------------------------------------------

Sub RunRecursionSourceMemoryChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled("FBL-CF-013", "control-flow") = 0 Then Exit Sub
    Dim As FblintRecursionGraphNode Nodes(Any)
    Dim As FblintRecursionGraphEdge ExplicitEdges(Any), MemoryEdges(Any), CombinedEdges(Any)
    Dim As LongInt NodeCount, ExplicitCount, MemoryCount
    Dim As String FailureText
    If FblintCollectExplicitRecursionCalls(RootPath, Nodes(), NodeCount, ExplicitEdges(), _
       ExplicitCount, FailureText) = 0 OrElse _
       FblintCollectSourceMemoryRecursionCalls(Nodes(), NodeCount, MemoryEdges(), _
           MemoryCount, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As LongInt CombinedCount = ExplicitCount + MemoryCount
    If CombinedCount > 0 Then ReDim CombinedEdges(1 To CombinedCount)
    For Slot As LongInt = 1 To ExplicitCount: CombinedEdges(Slot) = ExplicitEdges(Slot): Next Slot
    For Slot As LongInt = 1 To MemoryCount: CombinedEdges(ExplicitCount + Slot) = MemoryEdges(Slot): Next Slot
    Dim As FblintRecursionAnalysis Analysis
    Dim As LongInt WorkBudget = (NodeCount + CombinedCount + 1) * 64 + 4096
    If FblintAnalyzeRecursionGraph(Nodes(), NodeCount, CombinedEdges(), CombinedCount, _
       WorkBudget, Analysis, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    For ComponentIndex As LongInt = 1 To Analysis.ComponentCount
        If Analysis.Components(ComponentIndex).Cyclic = 0 Then Continue For
        Dim As String ExampleText = FblintRecursionExample(Analysis, ComponentIndex)
        For MemberOffset As LongInt = 0 To Analysis.Components(ComponentIndex).MemberCount - 1
            Dim As LongInt NodeIndex = Analysis.Members(Analysis.Components(ComponentIndex).FirstMember + MemberOffset)
            With Analysis.Nodes(NodeIndex)
                ' #Line can give a definition a logical diagnostic path which differs from
                ' the physical module selected as the semantic root. Module ownership is
                ' therefore the stable publication boundary; DefinitionPath remains the
                ' user-facing location reported by the compiler.
                If .RootKey <> ComparablePath(RootPath) Then Continue For
                Dim As String MessageText = "Procedure '" + .DisplayName + _
                    "' is within a recursive call chain. Example: " + ExampleText
                AddFinding .DefinitionPath, CInt(.DefinitionLine), CInt(.DefinitionColumn + 1), _
                    FBLINT_RECURSION_RULE, SEVERITY_WARNING, "control-flow", MessageText
            End With
        Next MemberOffset
    Next ComponentIndex
End Sub

#Endif

' end of fb_linter_recursion_memory_calls.bi
