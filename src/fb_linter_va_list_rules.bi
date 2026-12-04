' Project: fb-linter
' File: fb_linter_va_list_rules.bi
' Purpose: Check local Cva_List lifetime and unconditional Cva_Arg use.
' Responsibilities: Native vararg operations, bounded state flow, exact sites.
' This file intentionally does NOT infer through fields, arrays, dereferences,
' opaque flow, external consumers or missing compiler relationships.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_VA_LIST_RULES_BI
#Define FB_LINTER_VA_LIST_RULES_BI

Const VA_LIST_STATE_UNINITIALIZED As UByte = &H01
Const VA_LIST_STATE_UNKNOWN As UByte = &H02
Const VA_LIST_STATE_INITIALIZED As UByte = &H04
Const VA_LIST_STATE_RELEASED As UByte = &H08

Const VA_LIST_OPERATION_START As UByte = 1
Const VA_LIST_OPERATION_COPY As UByte = 2
Const VA_LIST_OPERATION_ARGUMENT As UByte = 3
Const VA_LIST_OPERATION_END As UByte = 4

Const VA_LIST_FINDING_ARGUMENT_INVALID As UByte = &H01
Const VA_LIST_FINDING_END_INVALID As UByte = &H02
Const VA_LIST_FINDING_COPY_SOURCE_INVALID As UByte = &H04
Const VA_LIST_FINDING_START_REINITIALIZES As UByte = &H08
Const VA_LIST_FINDING_COPY_OVERWRITES As UByte = &H10
Const VA_LIST_FINDING_COPY_SELF As UByte = &H20

Const VA_LIST_LOCAL_LIMIT As LongInt = 32
Const VA_LIST_STATE_CELL_LIMIT As LongInt = 1048576
Const VA_LIST_FINDING_LIMIT As LongInt = 4096

Type VaListOperation
    NodeId As LongInt
    ProcedureId As LongInt
    FirstSymbolId As LongInt
    SecondSymbolId As LongInt
    KindCode As UByte
    SitePath As String
    SiteLine As LongInt
    SiteColumn As LongInt
End Type

Type VaListPendingFinding
    SitePath As String
    SiteLine As LongInt
    SiteColumn As LongInt
    RuleId As String
    MessageText As String
End Type

Type VaListContext
    Blocks(Any) As CompilerControlBlock
    Heads(Any) As LongInt
    NextEdges(Any) As LongInt
    OperationByNode(Any) As LongInt
    OperandNodes(Any) As UByte
    Operations(Any) As VaListOperation
    OperationCount As LongInt
    CandidateSymbols(Any) As UByte
    CandidateSlots(Any) As LongInt
    RelevantProcedures(Any) As UByte
    UnsafeProcedures(Any) As UByte
    ProcedurePhases(Any) As LongInt
    ProcedureDefinitionRows(Any) As LongInt
    FirstBlocks(Any) As LongInt
    NextBlocks(Any) As LongInt
    FindingBits(Any) As UByte
    UnconditionalFindings(Any) As UByte
    LeakSymbols(Any) As UByte
    UsesSourceReceipts As Integer
End Type

' -------------------------------------------------------------------------
' Native Cva_List identities and physical locations
' -------------------------------------------------------------------------

Function VaListNormalizedType(ByRef DomainText As String, _
    ByVal Identity As LongInt) As Integer

    If Identity < 1 Then Return 0
    Dim As LongInt TypeRow = Schema27Find("NT", DomainText, _
        LTrim(Str(Identity)), "value")
    Return (TypeRow > 0 AndAlso Schema27Value(TypeRow, 10) = "va_list")
End Function

Function VaListDirectOperandSymbol(ByVal NodeId As LongInt) As LongInt
    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then Return 0
    With ContractNodes(NodeId)
        If .ClassId <> FBLINT_SEMANTIC_NODE_CLASS_VAR OrElse _
           .ByteOffset <> 0 OrElse .SymbolId < 1 OrElse _
           .SymbolId > UBound(ContractSymbols) Then Return 0
        If VaListNormalizedType("node", NodeId) = 0 OrElse _
           VaListNormalizedType("symbol", .SymbolId) = 0 Then Return 0
        Return .SymbolId
    End With
End Function

Function VaListDirectExpressionSymbol(ByVal ExpressionId As LongInt) As LongInt
    If ExpressionId < 1 Then Return 0
    Dim As LongInt ExpressionRow = Schema27Find("E", LTrim(Str(ExpressionId)))
    If ExpressionRow = 0 OrElse _
       Schema27Number(ExpressionRow, 8) <> FBLINT_SEMANTIC_NODE_CLASS_VAR Then _
        Return 0
    Dim As LongInt SymbolId = Schema27Number(ExpressionRow, 13)
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    Return SymbolId
End Function

Function VaListLocalStorageCandidate(ByVal SymbolId As LongInt) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(SymbolId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
           .OriginText <> "source" OrElse .StorageText <> "local" OrElse _
           .ArrayRank <> 0 OrElse .OwnerId < 1 OrElse _
           .OwnerId > UBound(ContractSymbols) OrElse _
           (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) = 0 Then Return 0
        Dim As LongInt RejectedAttributes = _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC
        Return ((.Attributes And RejectedAttributes) = 0)
    End With
End Function

Function VaListLocalCandidate(ByVal SymbolId As LongInt) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) OrElse _
       VaListNormalizedType("symbol", SymbolId) = 0 Then Return 0
    Return VaListLocalStorageCandidate(SymbolId)
End Function

Function VaListExpressionSite(ByVal NodeId As LongInt, _
    ByRef SitePath As String, ByRef SiteLine As LongInt, _
    ByRef SiteColumn As LongInt) As Integer

    Dim As LongInt LinkRow = Schema27Find("H", "node", _
        LTrim(Str(NodeId)), "expression")
    If LinkRow = 0 OrElse Schema27Value(LinkRow, 5) <> "source-expression" Then _
        Return 0
    Dim As LongInt LocationRow = Schema27Find("LOC", "expression", _
        Schema27Value(LinkRow, 4), "range")
    If LocationRow = 0 OrElse Schema27Value(LocationRow, 11) <> "mapped" Then _
        Return 0
    Dim As LongInt SourceRow = Schema27Find("SRC", _
        Schema27Value(LocationRow, 4))
    Dim As LongInt FileRow = Schema27Find("FILE", _
        Schema27Value(SourceRow, 3))
    SiteLine = Schema27Number(LocationRow, 5)
    SiteColumn = Schema27Number(LocationRow, 6) + 1
    If FileRow = 0 OrElse SiteLine < 1 OrElse _
       SiteLine > CONSTRUCT_METRIC_POSITION_LIMIT OrElse SiteColumn < 1 OrElse _
       SiteColumn > CONSTRUCT_METRIC_POSITION_LIMIT Then Return 0
    SitePath = Schema27Value(FileRow, 2)
    Return -1
End Function

Function VaListMappedLocationSite(ByVal LocationRow As LongInt, _
    ByRef SitePath As String, ByRef SiteLine As LongInt, _
    ByRef SiteColumn As LongInt) As Integer

    If LocationRow = 0 OrElse Schema27Value(LocationRow, 11) <> "mapped" Then _
        Return 0
    Dim As LongInt SourceRow = Schema27Find("SRC", _
        Schema27Value(LocationRow, 4))
    Dim As LongInt FileRow = Schema27Find("FILE", _
        Schema27Value(SourceRow, 3))
    SiteLine = Schema27Number(LocationRow, 5)
    SiteColumn = Schema27Number(LocationRow, 6) + 1
    If FileRow = 0 OrElse SiteLine < 1 OrElse _
       SiteLine > CONSTRUCT_METRIC_POSITION_LIMIT OrElse SiteColumn < 1 OrElse _
       SiteColumn > CONSTRUCT_METRIC_POSITION_LIMIT Then Return 0
    SitePath = Schema27Value(FileRow, 2)
    Return -1
End Function

Function VaListStatementSite(ByVal StatementRow As LongInt, _
    ByRef SitePath As String, ByRef SiteLine As LongInt, _
    ByRef SiteColumn As LongInt) As Integer

    If StatementRow < 1 OrElse StatementRow > Schema27RowCount Then Return 0
    ' ST keeps the compiler's logical #Line coordinates. The opening-token
    ' LOC record remains tied to the verified physical source context, which
    ' is the only safe place for a diagnostic or suppression lookup.
    Dim As LongInt LocationRow = Schema27Find("LOC", "statement", _
        Schema27Value(StatementRow, 1), "opening-token")
    Return VaListMappedLocationSite(LocationRow, SitePath, SiteLine, SiteColumn)
End Function

Function VaListOperationSite(ByRef RootPath As String, ByVal NodeId As LongInt, _
    ByRef SitePath As String, ByRef SiteLine As LongInt, _
    ByRef SiteColumn As LongInt) As Integer

    If VaListExpressionSite(NodeId, SitePath, SiteLine, SiteColumn) Then Return -1
    Dim As LongInt OwnerRow = Schema27Find("OWN", "node", LTrim(Str(NodeId)))
    Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(OwnerRow, 3))
    If StatementRow = 0 Then Return 0
    If VaListStatementSite(StatementRow, SitePath, SiteLine, SiteColumn) Then _
        Return -1
    Dim As Integer LineValue, ColumnValue
    EmptyBodyReportSite RootPath, StatementRow, SitePath, _
        LineValue, ColumnValue
    SiteLine = LineValue
    SiteColumn = ColumnValue
    Return (Len(SitePath) > 0 AndAlso SiteLine > 0 AndAlso SiteColumn > 0)
End Function

Function VaListReceiptSite(ByRef RootPath As String, ByVal ReceiptRow As LongInt, _
    ByVal StatementRow As LongInt, ByRef SitePath As String, _
    ByRef SiteLine As LongInt, ByRef SiteColumn As LongInt) As Integer

    If ReceiptRow > 0 Then
        ' Direct source operations retain a physical operator LOC even when a
        ' #Line directive makes the EX display range logical. Macro expansions
        ' have no operator LOC and intentionally fall through to the physical
        ' statement opening token below.
        Dim As LongInt OperatorLocation = Schema27Find("LOC", "expression", _
            Schema27Value(ReceiptRow, 1), "operator")
        If VaListMappedLocationSite(OperatorLocation, SitePath, SiteLine, _
           SiteColumn) Then Return -1
    End If
    If ReceiptRow > 0 AndAlso Schema27Number(ReceiptRow, 7) = 1 Then
        SitePath = Schema27Value(ReceiptRow, 8)
        SiteLine = Schema27Number(ReceiptRow, 9)
        SiteColumn = Schema27Number(ReceiptRow, 10) + 1
        If Len(SitePath) > 0 AndAlso SiteLine > 0 AndAlso _
           SiteLine <= CONSTRUCT_METRIC_POSITION_LIMIT AndAlso SiteColumn > 0 AndAlso _
           SiteColumn <= CONSTRUCT_METRIC_POSITION_LIMIT Then Return -1
    End If
    If StatementRow = 0 Then Return 0
    If VaListStatementSite(StatementRow, SitePath, SiteLine, SiteColumn) Then _
        Return -1
    Dim As Integer LineValue, ColumnValue
    EmptyBodyReportSite RootPath, StatementRow, SitePath, _
        LineValue, ColumnValue
    SiteLine = LineValue
    SiteColumn = ColumnValue
    Return (Len(SitePath) > 0 AndAlso SiteLine > 0 AndAlso SiteColumn > 0)
End Function

' -------------------------------------------------------------------------
' Complete operation and procedure indexing
' -------------------------------------------------------------------------

Function VaListOperationCode(ByRef OperationText As String) As UByte
    Select Case OperationText
    Case "va-start": Return VA_LIST_OPERATION_START
    Case "va-copy": Return VA_LIST_OPERATION_COPY
    Case "va-arg": Return VA_LIST_OPERATION_ARGUMENT
    Case "va-end": Return VA_LIST_OPERATION_END
    End Select
    Return 0
End Function

Function VaListCapabilities(ByVal PhaseRow As LongInt, _
    ByVal UsesSourceReceipts As Integer) As Integer
    If PhaseRow < 1 OrElse PhaseRow > Schema27RowCount Then Return 0
    Dim As String ModuleText = LTrim(Str(Schema27Rows(PhaseRow).ModuleOrdinal))
    If Schema27Value(Schema27Find("CAP", ModuleText, _
       "symbol-identities"), 3) <> "available" OrElse _
       Schema27Value(Schema27Find("CAP", ModuleText, _
       "lowered-ast"), 3) <> "available" OrElse _
       Schema27Value(Schema27Find("CAP", ModuleText, _
       "procedure-exit-labels"), 3) <> "available" OrElse _
       Schema27Value(Schema27Find("CAP", ModuleText, _
       "sequence-tail-branch-contracts"), 3) <> "available" OrElse _
       Schema27Value(Schema27Find("CAP", ModuleText, _
       "statement-opening-tokens"), 3) <> "available" Then Return 0
    If UsesSourceReceipts AndAlso _
       Schema27Value(Schema27Find("CAP", ModuleText, _
       "source-va-list-operations"), 3) <> "available" Then Return 0
    Return -1
End Function

Function VaListIndexCandidates(ByRef Context As VaListContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    If Context.UsesSourceReceipts Then Return -1
    For SymbolId As LongInt = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "candidate indexing budget exceeded": Return 0
        If VaListLocalCandidate(SymbolId) Then
            Dim As LongInt ProcedureId = ContractSymbols(SymbolId).OwnerId
            If ContractSymbols(ProcedureId).ClassId <> _
               FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then
                FailureText = "local Cva_List owner is not a procedure"
                Return 0
            End If
            Context.CandidateSymbols(SymbolId) = 1
            Context.RelevantProcedures(ProcedureId) = 1
        End If
    Next SymbolId
    Return -1
End Function

Function VaListSourceReceiptMode(ByRef Context As VaListContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    Dim As LongInt ModuleCount = Schema27Count("M")
    Dim As LongInt AvailableCount
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "source operation capability budget exceeded": Return 0
        Dim As LongInt CapabilityRow = Schema27Find("CAP", _
            LTrim(Str(ModuleOrdinal)), "source-va-list-operations")
        If Schema27Value(CapabilityRow, 3) = "available" Then _
            AvailableCount += 1
    Next ModuleOrdinal
    If AvailableCount = 0 Then Return 0
    If AvailableCount <> ModuleCount Then
        FailureText = "source Cva operation capability is inconsistent"
        Return 0
    End If
    Context.UsesSourceReceipts = -1
    Return -1
End Function

Function VaListIndexReceiptRelationships(ExpressionNodes() As LongInt, _
    ExpressionAmbiguous() As UByte, ExpressionStatements() As LongInt, _
    StatementRoots() As LongInt, StatementAmbiguous() As UByte, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    Dim As UByte RootNodes()
    ReDim RootNodes(0 To UBound(ContractNodes))
    Dim As LongInt RowIndex = Schema27First("CN")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "operation root indexing budget exceeded": Return 0
        Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
        If NodeId < 1 OrElse NodeId > UBound(RootNodes) Then
            FailureText = "operation block root is invalid"
            Return 0
        End If
        RootNodes(NodeId) = 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "operation relationship budget exceeded": Return 0
        If Schema27Value(RowIndex, 1) = "node" AndAlso _
           Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            Dim As LongInt ExpressionId = Schema27Number(RowIndex, 4)
            If NodeId < 1 OrElse NodeId > UBound(ContractNodes) OrElse _
               ExpressionId < 1 OrElse ExpressionId > UBound(ExpressionNodes) Then
                FailureText = "operation expression relationship is invalid"
                Return 0
            End If
            If ExpressionNodes(ExpressionId) = 0 Then
                ExpressionNodes(ExpressionId) = NodeId
            ElseIf ExpressionNodes(ExpressionId) <> NodeId Then
                ExpressionAmbiguous(ExpressionId) = 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    RowIndex = Schema27First("OWN")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "operation ownership budget exceeded": Return 0
        Dim As LongInt StatementId = Schema27Number(RowIndex, 3)
        If Schema27Value(RowIndex, 1) = "expression" Then
            Dim As LongInt ExpressionId = Schema27Number(RowIndex, 2)
            If ExpressionId > 0 AndAlso ExpressionId <= UBound(ExpressionStatements) Then
                If ExpressionStatements(ExpressionId) = 0 Then
                    ExpressionStatements(ExpressionId) = StatementId
                ElseIf ExpressionStatements(ExpressionId) <> StatementId Then
                    ExpressionAmbiguous(ExpressionId) = 1
                End If
            End If
        ElseIf Schema27Value(RowIndex, 1) = "node" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            If NodeId > 0 AndAlso NodeId <= UBound(RootNodes) AndAlso _
               RootNodes(NodeId) AndAlso StatementId > 0 AndAlso _
               StatementId <= UBound(StatementRoots) Then
                If StatementRoots(StatementId) = 0 Then
                    StatementRoots(StatementId) = NodeId
                ElseIf StatementRoots(StatementId) <> NodeId Then
                    StatementAmbiguous(StatementId) = 1
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Function VaListMarkOperandNodes(OperandExpressions() As UByte, _
    ByRef Context As VaListContext, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer

    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "operation operand relationship budget exceeded": Return 0
        If Schema27Value(RowIndex, 1) = "node" AndAlso _
           Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "source-expression" Then
            Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
            Dim As LongInt ExpressionId = Schema27Number(RowIndex, 4)
            If ExpressionId > 0 AndAlso ExpressionId <= UBound(OperandExpressions) AndAlso _
               OperandExpressions(ExpressionId) Then
                If NodeId < 1 OrElse NodeId > UBound(Context.OperandNodes) Then
                    FailureText = "operation operand node is invalid"
                    Return 0
                End If
                Context.OperandNodes(NodeId) = 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Function VaListIndexSourceOperations(ByRef RootPath As String, _
    ByRef Context As VaListContext, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer

    Dim As LongInt ExpressionCount = Schema27Count("E")
    Dim As LongInt MaxStatementId, RowIndex = Schema27First("ST")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "operation statement budget exceeded": Return 0
        Dim As LongInt StatementId = Schema27Number(RowIndex, 1)
        If StatementId > MaxStatementId Then MaxStatementId = StatementId
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As LongInt ExpressionNodes(), ExpressionStatements(), StatementRoots()
    Dim As UByte ExpressionAmbiguous(), StatementAmbiguous(), OperandExpressions()
    ReDim ExpressionNodes(0 To ExpressionCount)
    ReDim ExpressionStatements(0 To ExpressionCount)
    ReDim ExpressionAmbiguous(0 To ExpressionCount)
    ReDim OperandExpressions(0 To ExpressionCount)
    ReDim StatementRoots(0 To MaxStatementId)
    ReDim StatementAmbiguous(0 To MaxStatementId)
    If VaListIndexReceiptRelationships(ExpressionNodes(), ExpressionAmbiguous(), _
       ExpressionStatements(), StatementRoots(), StatementAmbiguous(), _
       WorkLeft, FailureText) = 0 Then Return 0

    RowIndex = Schema27First("EX")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "source operation indexing budget exceeded": Return 0
        If Schema27Value(RowIndex, 2) <> "runtime-macro" Then
            RowIndex = Schema27Rows(RowIndex).NextTag
            Continue Do
        End If
        Dim As UByte KindCode = VaListOperationCode(Schema27Value(RowIndex, 3))
        If KindCode = 0 Then RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
        Dim As LongInt ExpressionId = Schema27Number(RowIndex, 1)
        Dim As LongInt LeftId = Schema27Number(RowIndex, 4)
        Dim As LongInt RightId = Schema27Number(RowIndex, 5)
        If ExpressionId < 1 OrElse ExpressionId > ExpressionCount OrElse _
           LeftId < 1 OrElse LeftId > ExpressionCount OrElse _
           RightId < 0 OrElse RightId > ExpressionCount Then
            FailureText = "source vararg operation is incomplete"
            Return 0
        End If
        OperandExpressions(LeftId) = 1
        If RightId > 0 Then OperandExpressions(RightId) = 1

        Dim As LongInt StatementId = ExpressionStatements(ExpressionId)
        Dim As LongInt StatementRow = Schema27Find("ST", LTrim(Str(StatementId)))
        Dim As LongInt ProcedureId = Schema27Number(StatementRow, 4)
        If StatementRow = 0 OrElse ProcedureId < 1 OrElse _
           ProcedureId > UBound(ContractSymbols) OrElse _
           ContractSymbols(ProcedureId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then
            FailureText = "source vararg operation has no procedure owner"
            Return 0
        End If
        Context.RelevantProcedures(ProcedureId) = 1

        Dim As LongInt NodeId
        If ExpressionAmbiguous(ExpressionId) = 0 Then _
            NodeId = ExpressionNodes(ExpressionId)
        If NodeId = 0 AndAlso StatementId > 0 AndAlso _
           StatementId <= UBound(StatementRoots) AndAlso _
           StatementAmbiguous(StatementId) = 0 Then _
            NodeId = StatementRoots(StatementId)
        If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then
            Context.UnsafeProcedures(ProcedureId) = 1
            RowIndex = Schema27Rows(RowIndex).NextTag
            Continue Do
        End If
        Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
        If PhaseRow = 0 OrElse Schema27Number(PhaseRow, 2) <> ProcedureId Then
            FailureText = "source vararg operation phase is inconsistent"
            Return 0
        End If
        If Context.OperationByNode(NodeId) <> 0 Then
            FailureText = "multiple source vararg operations share one node"
            Return 0
        End If

        Context.OperationCount += 1
        If Context.OperationCount > UBound(Context.Operations) Then
            FailureText = "source vararg operation count is inconsistent"
            Return 0
        End If
        Dim As LongInt OperationIndex = Context.OperationCount
        With Context.Operations(OperationIndex)
            .NodeId = NodeId
            .ProcedureId = ProcedureId
            .KindCode = KindCode
            .FirstSymbolId = VaListDirectExpressionSymbol(LeftId)
            If KindCode = VA_LIST_OPERATION_COPY Then _
                .SecondSymbolId = VaListDirectExpressionSymbol(RightId)
            If VaListReceiptSite(RootPath, RowIndex, StatementRow, .SitePath, _
               .SiteLine, .SiteColumn) = 0 Then _
                Context.UnsafeProcedures(ProcedureId) = 1
        End With
        Context.OperationByNode(NodeId) = OperationIndex
        With Context.Operations(OperationIndex)
            If .FirstSymbolId = 0 OrElse _
               (KindCode = VA_LIST_OPERATION_COPY AndAlso .SecondSymbolId = 0) Then
                Context.UnsafeProcedures(ProcedureId) = 1
            Else
                If VaListLocalStorageCandidate(.FirstSymbolId) Then
                    If ContractSymbols(.FirstSymbolId).OwnerId <> ProcedureId Then
                        FailureText = "local Cva_List owner is inconsistent"
                        Return 0
                    End If
                    Context.CandidateSymbols(.FirstSymbolId) = 1
                End If
                If KindCode = VA_LIST_OPERATION_COPY AndAlso _
                   VaListLocalStorageCandidate(.SecondSymbolId) Then
                    If ContractSymbols(.SecondSymbolId).OwnerId <> ProcedureId Then
                        FailureText = "local Cva_List source owner is inconsistent"
                        Return 0
                    End If
                    Context.CandidateSymbols(.SecondSymbolId) = 1
                End If
            End If
        End With
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If VaListMarkOperandNodes(OperandExpressions(), Context, WorkLeft, _
       FailureText) = 0 Then Return 0
    Dim As LongInt CandidateCount, UnsafeCount
    For SymbolId As LongInt = 1 To UBound(Context.CandidateSymbols)
        If Context.CandidateSymbols(SymbolId) Then CandidateCount += 1
    Next SymbolId
    For ProcedureId As LongInt = 1 To UBound(Context.UnsafeProcedures)
        If Context.UnsafeProcedures(ProcedureId) Then UnsafeCount += 1
    Next ProcedureId
    TraceLog "Cva_List source receipt operations=" + _
        LTrim(Str(Context.OperationCount)) + " candidates=" + _
        LTrim(Str(CandidateCount)) + " unsafe=" + LTrim(Str(UnsafeCount))
    Return -1
End Function

Function VaListIndexLegacyOperations(ByRef RootPath As String, _
    ByRef Context As VaListContext, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer

    Dim As LongInt ScannedProperties
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        ScannedProperties += 1
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "operation indexing budget exceeded": Return 0
        If Schema27Value(RowIndex, 1) <> "node" OrElse _
           Schema27Value(RowIndex, 3) <> "macro-operation" Then
            RowIndex = Schema27Rows(RowIndex).NextTag
            Continue Do
        End If
        Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
        Dim As String OperationText = Schema27Value(RowIndex, 4)
        Dim As UByte KindCode = VaListOperationCode(OperationText)
        If KindCode = 0 Then RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
        Dim As LongInt NodeRow = Schema27Find("N", LTrim(Str(NodeId)))
        If NodeRow = 0 OrElse _
           Schema27Property(LTrim(Str(NodeId)), "kind") <> "runtime-macro" OrElse _
           NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then
            FailureText = "vararg operation node is incomplete"
            Return 0
        End If
        Dim As LongInt PhaseRow = MemorySemanticPhase(NodeId)
        Dim As LongInt ProcedureId = Schema27Number(PhaseRow, 2)
        If PhaseRow = 0 OrElse ProcedureId < 1 OrElse _
           ProcedureId > UBound(ContractSymbols) Then
            FailureText = "vararg operation has no procedure phase"
            Return 0
        End If

        Context.OperationCount += 1
        If Context.OperationCount > UBound(Context.Operations) Then
            FailureText = "vararg operation count is inconsistent"
            Return 0
        End If
        Dim As LongInt OperationIndex = Context.OperationCount
        With Context.Operations(OperationIndex)
            .NodeId = NodeId
            .ProcedureId = ProcedureId
            .KindCode = KindCode
            If VaListOperationSite(RootPath, NodeId, .SitePath, _
               .SiteLine, .SiteColumn) = 0 Then
                FailureText = "vararg operation has no physical source site"
                Return 0
            End If
        End With
        Context.OperationByNode(NodeId) = OperationIndex
        Context.RelevantProcedures(ProcedureId) = 1

        Dim As LongInt LeftId = ContractNodes(NodeId).LeftId
        Dim As LongInt RightId = ContractNodes(NodeId).RightId
        Dim As LongInt LeftRow = Schema27Find("N", LTrim(Str(LeftId)))
        Dim As LongInt RightRow = Schema27Find("N", LTrim(Str(RightId)))
        Dim As Integer HasLeft = (LeftId > 0 AndAlso LeftRow > 0 AndAlso _
            ControlFlowAlwaysChild(NodeRow, LeftRow))
        Dim As Integer HasRight = (RightId > 0 AndAlso RightRow > 0 AndAlso _
            ControlFlowAlwaysChild(NodeRow, RightRow))
        Select Case KindCode
        Case VA_LIST_OPERATION_START, VA_LIST_OPERATION_COPY
            If HasLeft = 0 OrElse HasRight = 0 Then
                FailureText = "vararg operation operands are incomplete"
                Return 0
            End If
        Case VA_LIST_OPERATION_ARGUMENT, VA_LIST_OPERATION_END
            If HasLeft = 0 OrElse RightId <> 0 Then
                FailureText = "vararg operation operand shape is incomplete"
                Return 0
            End If
        End Select

        Context.Operations(OperationIndex).FirstSymbolId = _
            VaListDirectOperandSymbol(LeftId)
        If KindCode = VA_LIST_OPERATION_COPY Then
            Context.Operations(OperationIndex).SecondSymbolId = _
                VaListDirectOperandSymbol(RightId)
        End If
        If Context.Operations(OperationIndex).FirstSymbolId = 0 OrElse _
           (KindCode = VA_LIST_OPERATION_COPY AndAlso _
            Context.Operations(OperationIndex).SecondSymbolId = 0) Then
            ' Fields, array elements and dereferenced lists need alias and
            ' storage-path state. Refuse this procedure without weakening the
            ' complete direct-local analysis in unrelated procedures.
            Context.UnsafeProcedures(ProcedureId) = 1
        Else
            Context.OperandNodes(LeftId) = 1
            If KindCode = VA_LIST_OPERATION_COPY Then _
                Context.OperandNodes(RightId) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    TraceLog "Cva_List property scan rows=" + LTrim(Str(ScannedProperties)) + _
        " operations=" + LTrim(Str(Context.OperationCount))
    Return -1
End Function

Function VaListIndexOperations(ByRef RootPath As String, _
    ByRef Context As VaListContext, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer

    Dim As Integer SourceMode = VaListSourceReceiptMode(Context, WorkLeft, _
        FailureText)
    If Len(FailureText) Then Return 0
    If SourceMode Then
        Return VaListIndexSourceOperations(RootPath, Context, WorkLeft, _
            FailureText)
    End If
    Return VaListIndexLegacyOperations(RootPath, Context, WorkLeft, _
        FailureText)
End Function

Function VaListIndexEvaluation(ByRef Context As VaListContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    Dim As LongInt Tails()
    ReDim Tails(0 To UBound(ContractNodes))
    Dim As LongInt RowIndex = Schema27First("EV")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "evaluation indexing budget exceeded": Return 0
        Dim As LongInt ParentId = Schema27Number(RowIndex, 1)
        Dim As LongInt ChildId = Schema27Number(RowIndex, 2)
        If ParentId < 1 OrElse ParentId > UBound(Context.Heads) OrElse _
           ChildId < 1 OrElse ChildId > UBound(ContractNodes) Then
            FailureText = "vararg evaluation edge is invalid"
            Return 0
        End If
        If Context.Heads(ParentId) = 0 Then
            Context.Heads(ParentId) = RowIndex
        Else
            Context.NextEdges(Tails(ParentId)) = RowIndex
        End If
        Tails(ParentId) = RowIndex
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Function VaListIndexProcedures(ByRef Context As VaListContext, _
    ByVal BlockCount As LongInt, UnknownPhases() As UByte, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    Dim As LongInt BlockOpaqueCount, EdgeOpaqueCount
    Dim As LongInt BodyOpaqueCount, NoReturnUnknownCount, ObservedOnlyCount
    Dim As LongInt RowIndex = Schema27First("DCL")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "procedure declaration budget exceeded": Return 0
        If Schema27Value(RowIndex, 3) = "procedure-definition" Then
            Dim As LongInt ProcedureId = Schema27Number(RowIndex, 2)
            If ProcedureId > 0 AndAlso _
               ProcedureId <= UBound(Context.RelevantProcedures) AndAlso _
               Context.RelevantProcedures(ProcedureId) Then
                If Context.ProcedureDefinitionRows(ProcedureId) <> 0 Then
                    FailureText = "vararg procedure has multiple definitions"
                    Return 0
                End If
                Context.ProcedureDefinitionRows(ProcedureId) = RowIndex
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    RowIndex = Schema27First("PH")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "procedure phase budget exceeded": Return 0
        Dim As LongInt ProcedureId = Schema27Number(RowIndex, 2)
        If ProcedureId > 0 AndAlso _
           ProcedureId <= UBound(Context.RelevantProcedures) AndAlso _
           Context.RelevantProcedures(ProcedureId) Then
            If Context.ProcedurePhases(ProcedureId) <> 0 Then
                FailureText = "vararg procedure has multiple semantic phases"
                Return 0
            End If
            Context.ProcedurePhases(ProcedureId) = RowIndex
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop

    For Slot As LongInt = 1 To BlockCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "control-flow indexing budget exceeded": Return 0
        Dim As LongInt PhaseRow = Context.Blocks(Slot).PhaseRow
        If PhaseRow < 1 OrElse PhaseRow > UBound(Context.FirstBlocks) Then
            FailureText = "control-flow phase is invalid"
            Return 0
        End If
        Context.NextBlocks(Slot) = Context.FirstBlocks(PhaseRow)
        Context.FirstBlocks(PhaseRow) = Slot
        Dim As LongInt ProcedureId = Schema27Number(PhaseRow, 2)
        If ProcedureId > 0 AndAlso _
           ProcedureId <= UBound(Context.RelevantProcedures) AndAlso _
           Context.RelevantProcedures(ProcedureId) Then
            If Context.Blocks(Slot).HasEmbeddedAssembly OrElse _
               (Context.Blocks(Slot).HasOpaqueFlow AndAlso _
                Context.Blocks(Slot).EmbeddedBound = 0) Then
                Context.UnsafeProcedures(ProcedureId) = 1
                BlockOpaqueCount += 1
            End If
            Dim As LongInt EdgeRow = Context.Blocks(Slot).FirstEdge
            Do While EdgeRow > 0
                WorkLeft -= 1
                If WorkLeft < 0 Then FailureText = "control-flow edge budget exceeded": Return 0
                If Schema20Choice(Schema27Value(EdgeRow, 4), _
                   "|unknown-indirect|unknown-assembly|subroutine-call|subroutine-return|") <> 0 Then
                    Context.UnsafeProcedures(ProcedureId) = 1
                    EdgeOpaqueCount += 1
                End If
                EdgeRow = Schema27Rows(EdgeRow).WorkCount
            Loop
        End If
    Next Slot

    For ProcedureId As LongInt = 1 To UBound(Context.RelevantProcedures)
        If Context.RelevantProcedures(ProcedureId) = 0 Then Continue For
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "procedure validation budget exceeded": Return 0
        Dim As LongInt PhaseRow = Context.ProcedurePhases(ProcedureId)
        If PhaseRow = 0 OrElse Context.ProcedureDefinitionRows(ProcedureId) = 0 Then
            FailureText = "vararg procedure ownership is incomplete"
            Return 0
        End If
        If VaListCapabilities(PhaseRow, Context.UsesSourceReceipts) = 0 Then
            FailureText = "vararg semantic capabilities are incomplete"
            Return 0
        End If
        If ContractSymbols(ProcedureId).BodyHasOpaqueCode Then
            Context.UnsafeProcedures(ProcedureId) = 1
            BodyOpaqueCount += 1
        End If
        If UnknownPhases(PhaseRow) Then
            If Schema27Number(PhaseRow, 4) = 1 Then
                Context.UnsafeProcedures(ProcedureId) = 1
                NoReturnUnknownCount += 1
            Else
                ' The common reachability pass marks an observed-only phase
                ' unknown because it cannot prove that the program executes
                ' that body. This rule instead checks every callable procedure
                ' from its own entry. Its complete pre-load CFG is usable when
                ' the independent opaque-block and opaque-edge guards pass.
                ObservedOnlyCount += 1
            End If
        End If
    Next ProcedureId
    Dim As LongInt RelevantCount, UnsafeCount
    For ProcedureId As LongInt = 1 To UBound(Context.RelevantProcedures)
        If Context.RelevantProcedures(ProcedureId) Then RelevantCount += 1
        If Context.UnsafeProcedures(ProcedureId) Then UnsafeCount += 1
    Next ProcedureId
    TraceLog "Cva_List procedures relevant=" + LTrim(Str(RelevantCount)) + _
        " unsafe=" + LTrim(Str(UnsafeCount)) + " block-opaque=" + _
        LTrim(Str(BlockOpaqueCount)) + " edge-opaque=" + _
        LTrim(Str(EdgeOpaqueCount)) + " body-opaque=" + _
        LTrim(Str(BodyOpaqueCount)) + " no-return-unknown=" + _
        LTrim(Str(NoReturnUnknownCount)) + " observed-only=" + _
        LTrim(Str(ObservedOnlyCount))
    Return -1
End Function

' Control-flow validation already accepted the producer's stop reason and
' selected no-return flag. Preserve that stop in this local data-flow walk;
' procedure-exit edges remain available for ordinary Return and fallthrough.
Function VaListMarkNoReturnBlocks(Blocks() As CompilerControlBlock, _
    ByVal BlockCount As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer

    For Slot As LongInt = 1 To BlockCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "no-return block budget exceeded": Return 0
        Dim As String StopReason = Schema27Property( _
            Schema27Value(Blocks(Slot).NodeRow, 1), "root-flow-stop")
        If StopReason = "known-no-return" Then Blocks(Slot).Terminates = -1
    Next Slot
    Return -1
End Function

Function VaListIndex(ByRef RootPath As String, ByRef Context As VaListContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    Dim As LongInt BlockCount, FlowWork
    If IndexCompilerControlFlow(Context.Blocks(), BlockCount, FlowWork, _
       FailureText) = 0 Then Return 0
    WorkLeft = MEMORY_SEMANTIC_WORK_LIMIT - _
        (CONTROL_FLOW_WORK_LIMIT - FlowWork)
    PointerFlowConditionalBlocks Context.Blocks(), BlockCount, WorkLeft
    Dim As LongInt Reachable()
    Dim As UByte UnknownPhases(), NoReturnProcedures()
    If VaListMarkNoReturnBlocks(Context.Blocks(), BlockCount, _
       WorkLeft, FailureText) = 0 Then Return 0
    If ApplyCompilerNoReturnCalls(Context.Blocks(), BlockCount, Reachable(), _
       UnknownPhases(), NoReturnProcedures(), WorkLeft) = 0 Then
        FailureText = "no-return reachability is incomplete"
        Return 0
    End If

    ReDim Context.Heads(0 To UBound(ContractNodes))
    ReDim Context.NextEdges(0 To Schema27RowCount)
    ReDim Context.OperationByNode(0 To UBound(ContractNodes))
    ReDim Context.OperandNodes(0 To UBound(ContractNodes))
    ReDim Context.Operations(0 To Schema27RowCount)
    ReDim Context.CandidateSymbols(0 To UBound(ContractSymbols))
    ReDim Context.CandidateSlots(0 To UBound(ContractSymbols))
    ReDim Context.RelevantProcedures(0 To UBound(ContractSymbols))
    ReDim Context.UnsafeProcedures(0 To UBound(ContractSymbols))
    ReDim Context.ProcedurePhases(0 To UBound(ContractSymbols))
    ReDim Context.ProcedureDefinitionRows(0 To UBound(ContractSymbols))
    ReDim Context.FirstBlocks(0 To Schema27RowCount)
    ReDim Context.NextBlocks(0 To BlockCount)
    ReDim Context.FindingBits(0 To UBound(ContractNodes))
    ReDim Context.UnconditionalFindings(0 To UBound(ContractNodes))
    ReDim Context.LeakSymbols(0 To UBound(ContractSymbols))

    If VaListIndexOperations(RootPath, Context, WorkLeft, FailureText) = 0 OrElse _
       VaListIndexCandidates(Context, WorkLeft, FailureText) = 0 OrElse _
       VaListIndexEvaluation(Context, WorkLeft, FailureText) = 0 OrElse _
       VaListIndexProcedures(Context, BlockCount, UnknownPhases(), _
           WorkLeft, FailureText) = 0 Then Return 0
    Return -1
End Function

' -------------------------------------------------------------------------
' Bounded vector state propagation
' -------------------------------------------------------------------------

Function VaListStateForSymbol(ByVal SymbolId As LongInt, _
    States() As UByte, ByRef Context As VaListContext) As UByte

    If SymbolId < 1 OrElse SymbolId > UBound(Context.CandidateSlots) Then _
        Return VA_LIST_STATE_UNKNOWN
    Dim As LongInt LocalSlot = Context.CandidateSlots(SymbolId)
    If LocalSlot < 1 OrElse LocalSlot > UBound(States) + 1 Then _
        Return VA_LIST_STATE_UNKNOWN
    Return States(LocalSlot - 1)
End Function

Sub VaListSetSymbolState(ByVal SymbolId As LongInt, ByVal State As UByte, _
    States() As UByte, ByRef Context As VaListContext)

    If SymbolId < 1 OrElse SymbolId > UBound(Context.CandidateSlots) Then Exit Sub
    Dim As LongInt LocalSlot = Context.CandidateSlots(SymbolId)
    If LocalSlot > 0 AndAlso LocalSlot <= UBound(States) + 1 Then _
        States(LocalSlot - 1) = State
End Sub

Sub VaListApplyOperation(ByVal OperationIndex As LongInt, States() As UByte, _
    ByRef Context As VaListContext, ByVal Publish As Integer)

    If OperationIndex < 1 OrElse OperationIndex > Context.OperationCount Then Exit Sub
    With Context.Operations(OperationIndex)
        Dim As UByte FirstState = VaListStateForSymbol(.FirstSymbolId, _
            States(), Context)
        Dim As UByte InvalidStates = VA_LIST_STATE_UNINITIALIZED Or _
            VA_LIST_STATE_RELEASED
        Select Case .KindCode
        Case VA_LIST_OPERATION_START
            If Publish AndAlso (FirstState And VA_LIST_STATE_INITIALIZED) Then _
                Context.FindingBits(.NodeId) Or= VA_LIST_FINDING_START_REINITIALIZES
            VaListSetSymbolState .FirstSymbolId, _
                VA_LIST_STATE_INITIALIZED, States(), Context
        Case VA_LIST_OPERATION_COPY
            Dim As UByte SecondState = VaListStateForSymbol(.SecondSymbolId, _
                States(), Context)
            If Publish Then
                If .FirstSymbolId = .SecondSymbolId Then
                    Context.FindingBits(.NodeId) Or= VA_LIST_FINDING_COPY_SELF
                ElseIf FirstState And VA_LIST_STATE_INITIALIZED Then
                    Context.FindingBits(.NodeId) Or= _
                        VA_LIST_FINDING_COPY_OVERWRITES
                End If
                If SecondState And InvalidStates Then _
                    Context.FindingBits(.NodeId) Or= _
                        VA_LIST_FINDING_COPY_SOURCE_INVALID
            End If
            VaListSetSymbolState .FirstSymbolId, SecondState, States(), Context
        Case VA_LIST_OPERATION_ARGUMENT
            If Publish AndAlso (FirstState And InvalidStates) Then _
                Context.FindingBits(.NodeId) Or= VA_LIST_FINDING_ARGUMENT_INVALID
        Case VA_LIST_OPERATION_END
            If Publish AndAlso (FirstState And InvalidStates) Then _
                Context.FindingBits(.NodeId) Or= VA_LIST_FINDING_END_INVALID
            VaListSetSymbolState .FirstSymbolId, _
                VA_LIST_STATE_RELEASED, States(), Context
        End Select
    End With
End Sub

Sub VaListEvaluate(ByVal NodeId As LongInt, States() As UByte, _
    ByRef Context As VaListContext, ByVal Publish As Integer, _
    ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0)

    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then _
        WorkLeft = -1: Exit Sub
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then _
        WorkLeft = -1: Exit Sub
    Dim As LongInt EdgeRow = Context.Heads(NodeId)
    Do While EdgeRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Sub
        VaListEvaluate Schema27Number(EdgeRow, 2), States(), Context, _
            Publish, WorkLeft, Depth + 1
        EdgeRow = Context.NextEdges(EdgeRow)
    Loop
    If Context.OperationByNode(NodeId) > 0 Then
        VaListApplyOperation Context.OperationByNode(NodeId), States(), _
            Context, Publish
    ElseIf ContractNodes(NodeId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_VAR AndAlso _
           ContractNodes(NodeId).SymbolId > 0 AndAlso _
           ContractNodes(NodeId).SymbolId <= UBound(Context.CandidateSlots) AndAlso _
           Context.CandidateSlots(ContractNodes(NodeId).SymbolId) > 0 AndAlso _
           Context.OperandNodes(NodeId) = 0 Then
        ' Any evaluated use outside the four compiler-recognized operations can
        ' expose or mutate an ABI-specific va_list representation. Retaining an
        ' unknown state avoids a false lifecycle claim after that boundary.
        VaListSetSymbolState ContractNodes(NodeId).SymbolId, _
            VA_LIST_STATE_UNKNOWN, States(), Context
    End If
End Sub

Function VaListTruthMask(ByVal RootId As LongInt) As UByte
    Const TRUTH_TRUE As UByte = 1
    Const TRUTH_FALSE As UByte = 2
    If RootId < 1 OrElse RootId > UBound(ContractNodes) OrElse _
       ContractNodes(RootId).BranchTargetId = 0 Then _
        Return TRUTH_TRUE Or TRUTH_FALSE
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If MemorySizeInteger(RootId, Magnitude, NegativeValue) = 0 Then _
        Return TRUTH_TRUE Or TRUTH_FALSE
    If Magnitude = 0 Then Return TRUTH_FALSE
    Return TRUTH_TRUE
End Function

Function VaListQueueState(ByVal TargetSlot As LongInt, States() As UByte, _
    ByVal LocalCount As LongInt, DenseBySlot() As LongInt, _
    Incoming() As UByte, Queue() As LongInt, Queued() As UByte, _
    ByRef WriteIndex As LongInt, ByRef QueueCount As LongInt, _
    ByRef WorkLeft As LongInt) As Integer

    WorkLeft -= 1
    If WorkLeft < 0 OrElse TargetSlot < 1 OrElse _
       TargetSlot > UBound(DenseBySlot) Then Return 0
    Dim As LongInt DenseSlot = DenseBySlot(TargetSlot) - 1
    If DenseSlot < 0 OrElse DenseSlot > UBound(Queued) Then Return 0
    Dim As Integer Changed
    For LocalSlot As LongInt = 0 To LocalCount - 1
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As LongInt Cell = DenseSlot * LocalCount + LocalSlot
        Dim As UByte Joined = Incoming(Cell) Or States(LocalSlot)
        If Joined <> Incoming(Cell) Then
            Incoming(Cell) = Joined
            Changed = -1
        End If
    Next LocalSlot
    If Changed = 0 OrElse Queued(DenseSlot) Then Return -1
    If QueueCount > UBound(Queue) Then WorkLeft = -1: Return 0
    Queue(WriteIndex) = DenseSlot
    WriteIndex = (WriteIndex + 1) Mod (UBound(Queue) + 1)
    QueueCount += 1
    Queued(DenseSlot) = 1
    Return -1
End Function

Function VaListFollowEdges(ByVal Slot As LongInt, ByVal TruthMask As UByte, _
    States() As UByte, ByVal LocalCount As LongInt, DenseBySlot() As LongInt, _
    Incoming() As UByte, Queue() As LongInt, Queued() As UByte, _
    ByRef WriteIndex As LongInt, ByRef QueueCount As LongInt, _
    ExitStates() As UByte, ByVal QueueSuccessors As Integer, _
    ByVal CollectExits As Integer, _
    ByRef Context As VaListContext, ByRef WorkLeft As LongInt) As Integer

    If Slot < 1 OrElse Slot > UBound(Context.Blocks) Then WorkLeft = -1: Return 0
    If Context.Blocks(Slot).Terminates Then Return -1
    Dim As LongInt RootId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
    Dim As Integer HasBranch = (RootId > 0 AndAlso _
        RootId <= UBound(ContractNodes) AndAlso _
        ContractNodes(RootId).BranchTargetId > 0)
    Dim As LongInt EdgeRow = Context.Blocks(Slot).FirstEdge
    Do While EdgeRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        Dim As String KindText = Schema27Value(EdgeRow, 4)
        Dim As Integer FollowEdge = -1
        If HasBranch Then
            If KindText = "conditional-label" Then FollowEdge = (TruthMask And 1)
            If KindText = "fallthrough" Then FollowEdge = (TruthMask And 2)
        End If
        If KindText = "procedure-exit" Then
            If CollectExits AndAlso FollowEdge Then
                For LocalSlot As LongInt = 0 To LocalCount - 1
                    WorkLeft -= 1
                    If WorkLeft < 0 Then Return 0
                    ExitStates(LocalSlot) Or= States(LocalSlot)
                Next LocalSlot
            End If
        ElseIf QueueSuccessors AndAlso FollowEdge AndAlso Schema20Choice(KindText, _
           "|label|conditional-label|fallthrough|case-label|default-label|") <> 0 Then
            If VaListQueueState(Schema27Rows(EdgeRow).WorkValue, States(), _
               LocalCount, DenseBySlot(), Incoming(), Queue(), Queued(), _
               WriteIndex, QueueCount, WorkLeft) = 0 Then Return 0
        End If
        EdgeRow = Schema27Rows(EdgeRow).WorkCount
    Loop
    Return -1
End Function

Function VaListAnalyzeProcedure(ByVal ProcedureId As LongInt, _
    ByRef Context As VaListContext, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer

    Dim As LongInt LocalSymbols(0 To VA_LIST_LOCAL_LIMIT - 1)
    Dim As LongInt LocalCount
    Dim As LongInt PhaseRow, PhaseSlots(), DenseBySlot()
    Dim As LongInt PhaseCount, Slot, EntryRow, EntrySlot, EntryDense
    Dim As UByte Incoming(), States(), ExitStates(), Queued()
    Dim As LongInt Queue()
    Dim As LongInt ReadIndex, WriteIndex, QueueCount, DenseSlot, RootId
    Dim As LongInt DummyQueue(0 To 0), DummyRead, DummyCount
    Dim As UByte DummyQueued(0 To 0)
    Dim As Integer Reachable
    For SymbolId As LongInt = 1 To UBound(Context.CandidateSymbols)
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "local list indexing budget exceeded": Return 0
        If Context.CandidateSymbols(SymbolId) AndAlso _
           ContractSymbols(SymbolId).OwnerId = ProcedureId Then
            If LocalCount >= VA_LIST_LOCAL_LIMIT Then
                FailureText = "procedure has more than " + _
                    LTrim(Str(VA_LIST_LOCAL_LIMIT)) + " local Cva_List values"
                Return 0
            End If
            LocalSymbols(LocalCount) = SymbolId
            LocalCount += 1
        End If
    Next SymbolId
    If LocalCount = 0 Then Return -1
    For LocalSlot As LongInt = 0 To LocalCount - 1
        Context.CandidateSlots(LocalSymbols(LocalSlot)) = LocalSlot + 1
    Next LocalSlot

    PhaseRow = Context.ProcedurePhases(ProcedureId)
    ReDim PhaseSlots(0 To UBound(Context.Blocks))
    ReDim DenseBySlot(0 To UBound(Context.Blocks))
    Slot = Context.FirstBlocks(PhaseRow)
    Do While Slot > 0
        WorkLeft -= 1
        If WorkLeft < 0 OrElse Slot > UBound(Context.Blocks) OrElse _
           DenseBySlot(Slot) <> 0 Then
            FailureText = "procedure block list is incomplete"
            GoTo VaListAnalyzeCleanup
        End If
        PhaseSlots(PhaseCount) = Slot
        PhaseCount += 1
        DenseBySlot(Slot) = PhaseCount
        Slot = Context.NextBlocks(Slot)
    Loop
    If PhaseCount = 0 OrElse _
       PhaseCount > VA_LIST_STATE_CELL_LIMIT \ LocalCount Then
        FailureText = "Cva_List state allocation exceeds its bound"
        GoTo VaListAnalyzeCleanup
    End If
    ReDim Preserve PhaseSlots(0 To PhaseCount - 1)

    EntryRow = Schema27Alias(Schema27Key("block-ordinal", _
        Schema27Value(PhaseRow, 1), "0"))
    EntrySlot = Schema27Rows(EntryRow).WorkOrdinal
    If EntrySlot < 1 OrElse EntrySlot > UBound(DenseBySlot) OrElse _
       DenseBySlot(EntrySlot) = 0 Then
        FailureText = "Cva_List procedure entry block is incomplete"
        GoTo VaListAnalyzeCleanup
    End If

    ReDim Incoming(0 To PhaseCount * LocalCount - 1)
    ReDim States(0 To LocalCount - 1)
    ReDim ExitStates(0 To LocalCount - 1)
    ReDim Queued(0 To PhaseCount - 1)
    ReDim Queue(0 To PhaseCount - 1)
    EntryDense = DenseBySlot(EntrySlot) - 1
    For LocalSlot As LongInt = 0 To LocalCount - 1
        Incoming(EntryDense * LocalCount + LocalSlot) = _
            VA_LIST_STATE_UNINITIALIZED
    Next LocalSlot
    ReadIndex = 0
    WriteIndex = 1
    QueueCount = 1
    Queue(0) = EntryDense
    Queued(EntryDense) = 1
    Do While QueueCount > 0 AndAlso WorkLeft >= 0
        DenseSlot = Queue(ReadIndex)
        ReadIndex = (ReadIndex + 1) Mod (UBound(Queue) + 1)
        QueueCount -= 1
        Queued(DenseSlot) = 0
        For LocalSlot As LongInt = 0 To LocalCount - 1
            States(LocalSlot) = Incoming(DenseSlot * LocalCount + LocalSlot)
        Next LocalSlot
        Slot = PhaseSlots(DenseSlot)
        RootId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
        VaListEvaluate RootId, States(), Context, 0, WorkLeft
        If WorkLeft < 0 OrElse VaListFollowEdges(Slot, _
           VaListTruthMask(RootId), States(), LocalCount, DenseBySlot(), _
           Incoming(), Queue(), Queued(), WriteIndex, QueueCount, _
           ExitStates(), -1, 0, Context, WorkLeft) = 0 Then
            FailureText = "Cva_List state propagation budget exceeded"
            GoTo VaListAnalyzeCleanup
        End If
    Loop

    ' Publish only from the stable fixed point. This avoids transient reports
    ' before loop backedges and alternate predecessors have joined.
    For DenseSlot = 0 To PhaseCount - 1
        Reachable = 0
        For LocalSlot As LongInt = 0 To LocalCount - 1
            States(LocalSlot) = Incoming(DenseSlot * LocalCount + LocalSlot)
            If States(LocalSlot) Then Reachable = -1
        Next LocalSlot
        If Reachable = 0 Then Continue For
        Slot = PhaseSlots(DenseSlot)
        RootId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
        VaListEvaluate RootId, States(), Context, -1, WorkLeft
        DummyRead = 0
        DummyCount = 0
        If WorkLeft < 0 OrElse VaListFollowEdges(Slot, _
           VaListTruthMask(RootId), States(), LocalCount, DenseBySlot(), _
           Incoming(), DummyQueue(), DummyQueued(), DummyRead, DummyCount, _
           ExitStates(), 0, -1, Context, WorkLeft) = 0 Then
            FailureText = "Cva_List stable publication budget exceeded"
            GoTo VaListAnalyzeCleanup
        End If
    Next DenseSlot
    For LocalSlot As LongInt = 0 To LocalCount - 1
        If ExitStates(LocalSlot) And VA_LIST_STATE_INITIALIZED Then _
            Context.LeakSymbols(LocalSymbols(LocalSlot)) = 1
    Next LocalSlot

VaListAnalyzeCleanup:
    For LocalSlot As LongInt = 0 To LocalCount - 1
        Context.CandidateSlots(LocalSymbols(LocalSlot)) = 0
    Next LocalSlot
    Return (Len(FailureText) = 0 AndAlso WorkLeft >= 0)
End Function

' -------------------------------------------------------------------------
' Unconditional Cva_Arg paths
' -------------------------------------------------------------------------

Function VaListFirstArgumentNode(ByVal NodeId As LongInt, _
    ByRef Context As VaListContext, ByRef WorkLeft As LongInt, _
    ByVal Depth As Integer = 0) As LongInt

    If NodeId < 1 OrElse NodeId > UBound(ContractNodes) Then _
        WorkLeft = -1: Return 0
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then _
        WorkLeft = -1: Return 0
    Dim As LongInt EdgeRow = Context.Heads(NodeId)
    Do While EdgeRow > 0
        Dim As LongInt Result = VaListFirstArgumentNode( _
            Schema27Number(EdgeRow, 2), Context, WorkLeft, Depth + 1)
        If Result > 0 OrElse WorkLeft < 0 Then Return Result
        EdgeRow = Context.NextEdges(EdgeRow)
    Loop
    Dim As LongInt OperationIndex = Context.OperationByNode(NodeId)
    If OperationIndex > 0 AndAlso _
       Context.Operations(OperationIndex).KindCode = _
       VA_LIST_OPERATION_ARGUMENT Then Return NodeId
    Return 0
End Function

Function VaListUnconditionalArgument(ByVal ProcedureId As LongInt, _
    ByRef Context As VaListContext, ByRef WorkLeft As LongInt) As LongInt

    Dim As LongInt PhaseRow = Context.ProcedurePhases(ProcedureId)
    Dim As LongInt EntryRow = Schema27Alias(Schema27Key("block-ordinal", _
        Schema27Value(PhaseRow, 1), "0"))
    Dim As LongInt Slot = Schema27Rows(EntryRow).WorkOrdinal
    Dim As UByte Visited()
    ReDim Visited(0 To UBound(Context.Blocks))
    Do While Slot > 0
        WorkLeft -= 1
        If WorkLeft < 0 OrElse Slot > UBound(Context.Blocks) Then Return 0
        If Visited(Slot) Then Return 0
        Visited(Slot) = 1
        Dim As LongInt RootId = Schema27Number(Context.Blocks(Slot).NodeRow, 1)
        Dim As LongInt ArgumentNode = VaListFirstArgumentNode( _
            RootId, Context, WorkLeft)
        If ArgumentNode > 0 OrElse WorkLeft < 0 Then Return ArgumentNode
        If Context.Blocks(Slot).Terminates OrElse _
           Context.Blocks(Slot).HasOpaqueFlow OrElse _
           Context.Blocks(Slot).EmbeddedTable > 0 OrElse _
           ContractNodes(RootId).BranchTargetId > 0 Then Return 0

        Dim As LongInt NextSlot, SuccessorCount
        Dim As LongInt EdgeRow = Context.Blocks(Slot).FirstEdge
        Do While EdgeRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then Return 0
            Select Case Schema27Value(EdgeRow, 4)
            Case "fallthrough", "label"
                SuccessorCount += 1
                NextSlot = Schema27Rows(EdgeRow).WorkValue
            Case "procedure-exit"
            Case Else
                Return 0
            End Select
            EdgeRow = Schema27Rows(EdgeRow).WorkCount
        Loop
        If SuccessorCount <> 1 Then Return 0
        Slot = NextSlot
    Loop
    Return 0
End Function

Function VaListFindUnconditionalArguments(ByRef Context As VaListContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    For ProcedureId As LongInt = 1 To UBound(Context.RelevantProcedures)
        If Context.RelevantProcedures(ProcedureId) = 0 OrElse _
           Context.UnsafeProcedures(ProcedureId) Then Continue For
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "unconditional argument budget exceeded": Return 0
        Dim As String MarkerFailure
        If VariadicDefinitionMarker(ProcedureId, WorkLeft, MarkerFailure) = 0 Then
            If Len(MarkerFailure) Then FailureText = MarkerFailure: Return 0
            Continue For
        End If
        Dim As LongInt NodeId = VaListUnconditionalArgument( _
            ProcedureId, Context, WorkLeft)
        If WorkLeft < 0 Then FailureText = "unconditional path budget exceeded": Return 0
        If NodeId > 0 Then Context.UnconditionalFindings(NodeId) = 1
    Next ProcedureId
    Return -1
End Function

' -------------------------------------------------------------------------
' Atomic publication
' -------------------------------------------------------------------------

Function VaListStageFinding(Pending() As VaListPendingFinding, _
    ByRef FindingCount As LongInt, ByRef SitePath As String, _
    ByVal SiteLine As LongInt, ByVal SiteColumn As LongInt, _
    ByRef RuleId As String, ByRef MessageText As String) As Integer

    If FindingCount >= VA_LIST_FINDING_LIMIT OrElse _
       Len(SitePath) = 0 OrElse Len(RuleId) = 0 OrElse Len(MessageText) = 0 OrElse _
       SiteLine < 1 OrElse SiteLine > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
       SiteColumn < 1 OrElse SiteColumn > CONSTRUCT_METRIC_POSITION_LIMIT Then _
        Return 0
    With Pending(FindingCount)
        .SitePath = SitePath
        .SiteLine = SiteLine
        .SiteColumn = SiteColumn
        .RuleId = RuleId
        .MessageText = MessageText
    End With
    FindingCount += 1
    Return -1
End Function

Function VaListLeakSite(ByVal ProcedureId As LongInt, _
    ByRef Context As VaListContext, ByRef SitePath As String, _
    ByRef SiteLine As LongInt, ByRef SiteColumn As LongInt) As Integer

    Dim As LongInt DeclarationRow = Context.ProcedureDefinitionRows(ProcedureId)
    Dim As LongInt LocationRow = Schema27Find("LOC", "declaration", _
        Schema27Value(DeclarationRow, 1), "range")
    If LocationRow = 0 OrElse Schema27Value(LocationRow, 11) <> "mapped" Then _
        Return 0
    Dim As LongInt SourceRow = Schema27Find("SRC", _
        Schema27Value(LocationRow, 4))
    Dim As LongInt FileRow = Schema27Find("FILE", _
        Schema27Value(SourceRow, 3))
    SiteLine = Schema27Number(LocationRow, 5)
    SiteColumn = Schema27Number(LocationRow, 6) + 1
    If FileRow = 0 OrElse SiteLine < 1 OrElse _
       SiteLine > CONSTRUCT_METRIC_POSITION_LIMIT OrElse SiteColumn < 1 OrElse _
       SiteColumn > CONSTRUCT_METRIC_POSITION_LIMIT Then Return 0
    SitePath = Schema27Value(FileRow, 2)
    Return (Len(SitePath) > 0)
End Function

Function VaListPublish(ByRef Context As VaListContext, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer

    Dim As LongInt FindingCount
    Dim As VaListPendingFinding Pending()
    ReDim Pending(0 To VA_LIST_FINDING_LIMIT - 1)
    For OperationIndex As LongInt = 1 To Context.OperationCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        With Context.Operations(OperationIndex)
            Dim As UByte Bits = Context.FindingBits(.NodeId)
            If Bits Then
                Dim As String MessageText
                If Bits And VA_LIST_FINDING_COPY_SELF Then
                    MessageText = "Cva_Copy copies a Cva_List onto itself; the destination state is not independently initialized."
                ElseIf (Bits And VA_LIST_FINDING_COPY_SOURCE_INVALID) AndAlso _
                       (Bits And VA_LIST_FINDING_COPY_OVERWRITES) Then
                    MessageText = "Cva_Copy can read an uninitialized or already ended source while overwriting an initialized destination without Cva_End."
                ElseIf Bits And VA_LIST_FINDING_COPY_SOURCE_INVALID Then
                    MessageText = "Cva_Copy can read an uninitialized or already ended Cva_List source on this path."
                ElseIf Bits And VA_LIST_FINDING_COPY_OVERWRITES Then
                    MessageText = "Cva_Copy can overwrite an initialized Cva_List destination without Cva_End."
                ElseIf Bits And VA_LIST_FINDING_START_REINITIALIZES Then
                    MessageText = "Cva_Start can reinitialize this Cva_List without a preceding Cva_End."
                ElseIf Bits And VA_LIST_FINDING_ARGUMENT_INVALID Then
                    MessageText = "Cva_Arg can read an uninitialized or already ended Cva_List on this path."
                ElseIf Bits And VA_LIST_FINDING_END_INVALID Then
                    MessageText = "Cva_End can receive an uninitialized or already ended Cva_List on this path."
                End If
                Dim As String RuleId = "FBL-VA-001"
                If VaListStageFinding(Pending(), FindingCount, .SitePath, _
                   .SiteLine, .SiteColumn, RuleId, MessageText) = 0 Then
                    FailureText = "finding staging limit or site is invalid"
                    Return 0
                End If
            End If
            If Context.UnconditionalFindings(.NodeId) Then
                Dim As String RuleId = "FBL-VA-002"
                Dim As String MessageText = _
                    "every entry path reaches this Cva_Arg before any condition can confirm that a variadic argument is present."
                If VaListStageFinding(Pending(), FindingCount, .SitePath, _
                   .SiteLine, .SiteColumn, RuleId, MessageText) = 0 Then
                    FailureText = "finding staging limit or site is invalid"
                    Return 0
                End If
            End If
        End With
    Next OperationIndex

    For ProcedureId As LongInt = 1 To UBound(Context.RelevantProcedures)
        Dim As LongInt LeakedCount, NamedCount
        Dim As String NamesText
        For SymbolId As LongInt = 1 To UBound(Context.LeakSymbols)
            WorkLeft -= 1
            If WorkLeft < 0 Then Return 0
            If Context.LeakSymbols(SymbolId) = 0 OrElse _
               ContractSymbols(SymbolId).OwnerId <> ProcedureId Then Continue For
            LeakedCount += 1
            If NamedCount < 8 Then
                If Len(NamesText) Then NamesText += ", "
                NamesText += ContractSymbols(SymbolId).NameText
                NamedCount += 1
            End If
        Next SymbolId
        If LeakedCount = 0 Then Continue For
        Dim As String MessageText = "initialized Cva_List value"
        If LeakedCount <> 1 Then MessageText += "s"
        MessageText += " " + NamesText
        If LeakedCount > NamedCount Then MessageText += " and " + _
            LTrim(Str(LeakedCount - NamedCount)) + " more"
        MessageText += " can reach a normal procedure exit without Cva_End."
        Dim As String SitePath, RuleId = "FBL-VA-001"
        Dim As LongInt SiteLine, SiteColumn
        If VaListLeakSite(ProcedureId, Context, SitePath, SiteLine, _
           SiteColumn) = 0 Then
            FailureText = "leak finding has no physical procedure site"
            Return 0
        End If
        If VaListStageFinding(Pending(), FindingCount, SitePath, SiteLine, _
           SiteColumn, RuleId, MessageText) = 0 Then
            FailureText = "finding staging limit or site is invalid"
            Return 0
        End If
    Next ProcedureId

    ' Reserve the complete publication pass before emitting the first warning.
    ' ConstantReportAt cannot fail, so no later budget decision can expose a
    ' prefix of this rule's diagnostics.
    If WorkLeft < FindingCount Then
        FailureText = "publication budget exceeded"
        Return 0
    End If
    WorkLeft -= FindingCount
    For FindingIndex As LongInt = 0 To FindingCount - 1
        With Pending(FindingIndex)
            ConstantReportAt .SitePath, CInt(.SiteLine), CInt(.SiteColumn), _
                .RuleId, .MessageText, "api"
        End With
    Next FindingIndex
    Return -1
End Function

Sub RunVaListChecks(ByRef RootPath As String)
    Dim As Integer CheckLifecycle = RuleIsEnabled("FBL-VA-001", "api")
    Dim As Integer CheckUnconditional = RuleIsEnabled("FBL-VA-002", "api")
    TraceLog "Cva_List checks lifecycle=" + LTrim(Str(CheckLifecycle)) + _
        " unconditional=" + LTrim(Str(CheckUnconditional)) + _
        " semantic=" + LTrim(Str(Options.SemanticAnalysis)) + _
        " producer=" + LTrim(Str(Schema27CurrentProducerAvailable())) + _
        " contracts=" + LTrim(Str(ContractFactsComplete))
    If Options.SemanticAnalysis = 0 OrElse _
       (CheckLifecycle = 0 AndAlso CheckUnconditional = 0) OrElse _
       Schema27CurrentProducerAvailable() = 0 OrElse _
       ContractFactsComplete = 0 Then Exit Sub

    Dim As VaListContext Context
    Dim As LongInt WorkLeft
    Dim As String FailureText
    If VaListIndex(RootPath, Context, WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then FailureText = "indexing budget exceeded"
        RecordAnalysisFailure "fb-linter: Cva_List " + FailureText + _
            " for " + RootPath
        Exit Sub
    End If
    TraceLog "Cva_List indexed operations=" + _
        LTrim(Str(Context.OperationCount))
    If Context.OperationCount = 0 Then Exit Sub

    If CheckLifecycle Then
        For ProcedureId As LongInt = 1 To UBound(Context.RelevantProcedures)
            WorkLeft -= 1
            If WorkLeft < 0 Then FailureText = "procedure analysis budget exceeded": Exit For
            If Context.RelevantProcedures(ProcedureId) AndAlso _
               Context.UnsafeProcedures(ProcedureId) = 0 Then
                If VaListAnalyzeProcedure(ProcedureId, Context, WorkLeft, _
                   FailureText) = 0 Then Exit For
            End If
        Next ProcedureId
    End If
    If Len(FailureText) = 0 AndAlso CheckUnconditional Then _
        VaListFindUnconditionalArguments Context, WorkLeft, FailureText
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then _
        FailureText = "analysis budget exceeded"
    If Len(FailureText) Then
        RecordAnalysisFailure "fb-linter: Cva_List " + FailureText + _
            " for " + RootPath
        Exit Sub
    End If
    If VaListPublish(Context, WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then FailureText = "publication budget exceeded"
        RecordAnalysisFailure "fb-linter: Cva_List " + FailureText + _
            " for " + RootPath
    End If
End Sub

#EndIf
' end of fb_linter_va_list_rules.bi
