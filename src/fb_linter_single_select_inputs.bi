' Project: fb-linter single SELECT policy
' File: fb_linter_single_select_inputs.bi
' Purpose: Index source arm structure and native SELECT exit targets.
' Responsibilities: Complete clause ownership, direct body counts and exit barriers.
' This file intentionally does NOT compare body text or infer a branch target.
#Ifndef FB_LINTER_SINGLE_SELECT_INPUTS_BI
#Define FB_LINTER_SINGLE_SELECT_INPUTS_BI

Const SINGLE_SELECT_WORK_LIMIT As LongInt = 64000000
Const SINGLE_SELECT_MEMORY_LIMIT As LongInt = 256 * 1024 * 1024
Const SINGLE_SELECT_FINDING_LIMIT As LongInt = 100000
' Native lexer token identities from the supported compiler's fbint.bi.
Const SINGLE_SELECT_EXIT_TOKEN As LongInt = 277

Type SingleSelectIndex
    GroupAtBlock(Any) As Long
    GroupAtHeader(Any) As Long
    GroupAtEnd(Any) As Long
    ClauseAtStatement(Any) As Long
    EndRows(Any) As Long
    FirstClause(Any) As Long
    ElseClause(Any) As Long
    AlternativeAtClause(Any) As Long
    BodyCount(Any) As Long
    UnwrittenBody(Any) As UByte
    Hazard(Any) As UByte
End Type

Private Function SingleSelectStatementLocation(ByVal StatementRow As LongInt, ByRef FailureText As String) As LongInt
    Dim As String IdentityText = Schema27Value(StatementRow, 1)
    Dim As LongInt LocationRow = Schema27Find("LOC", "statement", IdentityText, "opening-token")
    If Schema27Value(LocationRow, 11) = "mapped" Then Return LocationRow
    If Schema27Find("MR", "statement", IdentityText, "start") > 0 Then Return 0
    FailureText = "single SELECT statement origin is unavailable"
    Return 0
End Function

' A qualified EXIT can cross several SELECT constructs. Removing any of those
' changes its qualifier depth. Mark each intervening SELECT, stopping at the
' compiler-resolved target. An EXIT FOR target does not mark SELECT scopes.
Private Function SingleSelectMarkAncestors(ByVal BlockRow As LongInt, ByVal TargetGroup As LongInt, _
    ByRef Index As SingleSelectIndex, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If BlockRow = 0 Then Exit For
        Dim As LongInt GroupSlot = Index.GroupAtBlock(BlockRow)
        If GroupSlot > 0 Then
            Index.Hazard(GroupSlot) = 1
            If GroupSlot = TargetGroup Then Return -1
        End If
        BlockRow = Schema27Find("BLK", Schema27Value(BlockRow, 2))
    Next Depth
    If BlockRow > 0 Then WorkLeft = -1: Return 0
    If TargetGroup > 0 Then FailureText = "single SELECT exit target is outside its source ancestry"
    Return (TargetGroup = 0)
End Function

Private Function SingleSelectBuild(Groups() As SelectInputGroup, ByVal GroupCount As LongInt, _
    Clauses() As SelectInputClause, ByVal ClauseCount As LongInt, _
    Alternatives() As SelectInputAlternative, ByVal AlternativeCount As LongInt, _
    ByRef Index As SingleSelectIndex, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim Index.GroupAtBlock(0 To Schema27RowCount): ReDim Index.GroupAtEnd(0 To Schema27RowCount)
    ReDim Index.GroupAtHeader(0 To Schema27RowCount)
    ReDim Index.ClauseAtStatement(0 To Schema27RowCount)
    ReDim Index.EndRows(0 To GroupCount): ReDim Index.FirstClause(0 To GroupCount)
    ReDim Index.ElseClause(0 To GroupCount): ReDim Index.Hazard(0 To GroupCount)
    ReDim Index.AlternativeAtClause(0 To ClauseCount): ReDim Index.BodyCount(0 To ClauseCount)
    ReDim Index.UnwrittenBody(0 To ClauseCount)
    For Slot As LongInt = 1 To GroupCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Index.GroupAtBlock(Groups(Slot).ConstructRow) = CLng(Slot)
        Index.GroupAtHeader(Groups(Slot).HeaderRow) = CLng(Slot)
        Dim As LongInt EndRow = Schema27Find("ST", Schema27Value(Schema27Find("BEND", _
            Schema27Value(Groups(Slot).ConstructRow, 1)), 2))
        If EndRow = 0 Then FailureText = "single SELECT end statement is unavailable": Return 0
        Index.EndRows(Slot) = CLng(EndRow): Index.GroupAtEnd(EndRow) = CLng(Slot)
    Next Slot
    For Slot As LongInt = 1 To ClauseCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Index.ClauseAtStatement(Clauses(Slot).StatementRow) = CLng(Slot)
        If Clauses(Slot).IsElse Then
            Index.ElseClause(Clauses(Slot).GroupSlot) = CLng(Slot)
        ElseIf Clauses(Slot).Ordinal = 1 Then
            Index.FirstClause(Clauses(Slot).GroupSlot) = CLng(Slot)
        End If
    Next Slot
    For Slot As LongInt = 1 To AlternativeCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Alternatives(Slot).Ordinal = 1 Then Index.AlternativeAtClause(Alternatives(Slot).ClauseSlot) = CLng(Slot)
    Next Slot
    Dim As Long CurrentClause()
    Dim As UByte OpaqueOwners(), OpaqueMain()
    ReDim CurrentClause(0 To GroupCount)
    ReDim OpaqueOwners(0 To UBound(ContractSymbols)): ReDim OpaqueMain(0 To Schema27Count("M"))
    Dim As LongInt StatementRow = Schema27First("ST")
    Do While StatementRow > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(StatementRow, 3))
        Dim As LongInt GroupSlot = Index.GroupAtBlock(BlockRow)
        If GroupSlot > 0 AndAlso StatementRow <> Index.EndRows(GroupSlot) Then
            Dim As LongInt ClauseSlot = Index.ClauseAtStatement(StatementRow)
            If ClauseSlot > 0 Then
                CurrentClause(GroupSlot) = CLng(ClauseSlot)
            ElseIf CurrentClause(GroupSlot) > 0 Then
                ClauseSlot = CurrentClause(GroupSlot)
                Index.BodyCount(ClauseSlot) += 1
                If SingleSelectStatementLocation(StatementRow, FailureText) = 0 Then Index.UnwrittenBody(ClauseSlot) = 1
                If Len(FailureText) Then Return 0
            Else
                Index.Hazard(GroupSlot) = 1
            End If
        End If
        ' Inline assembly and legacy error transfers can depend on surrounding
        ' scope machinery. Their stable token IDs survive OPTION NOKEYWORD.
        Select Case Schema27Number(StatementRow, 9)
        Case 344, 396, 500, 504
            ' Error resumption and assembly can cross a SELECT from elsewhere
            ' in the same procedure. Preserve unrelated owners in this module.
            Dim As LongInt OwnerId = EnumCanonicalSymbolId(Schema27Number(StatementRow, 4))
            If OwnerId > 0 Then
                OpaqueOwners(OwnerId) = 1
            Else
                OpaqueMain(Schema27Rows(StatementRow).ModuleOrdinal) = 1
            End If
            If SingleSelectMarkAncestors(BlockRow, 0, Index, WorkLeft, FailureText) = 0 Then Return 0
        End Select
        StatementRow = Schema27Rows(StatementRow).NextTag
    Loop
    For Slot As LongInt = 1 To GroupCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt OwnerId = EnumCanonicalSymbolId(Schema27Number(Groups(Slot).ConstructRow, 4))
        If OwnerId > 0 Then
            If OpaqueOwners(OwnerId) Then Index.Hazard(Slot) = 1
        Else
            If OpaqueMain(Groups(Slot).ModuleOrdinal) Then Index.Hazard(Slot) = 1
        End If
    Next Slot
    Dim As Long RootStatements(), LabelGroups()
    Dim As UByte KnownExit(), ActiveNodes()
    ReDim RootStatements(0 To UBound(ContractNodes)): ReDim LabelGroups(0 To UBound(ContractSymbols))
    ReDim KnownExit(0 To Schema27RowCount)
    ReDim ActiveNodes(0 To UBound(ContractNodes))
    Dim As LongInt PhaseRow = Schema27First("NP")
    Do While PhaseRow > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema27Value(Schema27Find("PH", Schema27Value(PhaseRow, 2)), 3) = "pre-load" Then _
            ActiveNodes(Schema27Number(PhaseRow, 1)) = 1
        PhaseRow = Schema27Rows(PhaseRow).NextTag
    Loop
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If ActiveNodes(NodeId) = 0 OrElse ContractNodes(NodeId).ParentId > 0 Then Continue For
        StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", LTrim(Str(NodeId))), 3))
        RootStatements(NodeId) = CLng(StatementRow)
        If ContractNodes(NodeId).ClassId = 21 AndAlso StatementRow > 0 Then
            Dim As LongInt SymbolId = EnumCanonicalSymbolId(ContractNodes(NodeId).SymbolId)
            If SymbolId > 0 Then LabelGroups(SymbolId) = Index.GroupAtEnd(StatementRow)
        End If
    Next NodeId
    For NodeId As LongInt = 1 To UBound(ContractNodes)
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If ActiveNodes(NodeId) Then
            Dim As LongInt HeaderRow = RootStatements(ContractNodes(NodeId).RootId)
            Dim As LongInt HeaderGroup = Index.GroupAtHeader(HeaderRow)
            Dim As LongInt SymbolId = EnumCanonicalSymbolId(ContractNodes(NodeId).SymbolId)
            If HeaderGroup > 0 AndAlso SymbolId > 0 Then
                With ContractSymbols(SymbolId)
                    ' A scalar field can hide a temporary UDT receiver. SELECT
                    ' captures the scalar before its comparison; IF can compare
                    ' before flushing expression temporaries. User cleanup may
                    ' observe that ordering, so keep this style advice quiet.
                    ' A pointer temporary does not own a UDT's lifetime.
                    If .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_VAR AndAlso (.DataTypeId And 31) = 20 AndAlso _
                       (.DataTypeId And &H1E0) = 0 AndAlso _
                       (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP) Then Index.Hazard(HeaderGroup) = 1
                End With
            End If
        End If
        StatementRow = RootStatements(NodeId)
        If StatementRow = 0 OrElse Schema27Number(StatementRow, 9) <> SINGLE_SELECT_EXIT_TOKEN Then Continue For
        With ContractNodes(NodeId)
            If .ClassId <> 7 OrElse .BranchKind <> "unconditional" OrElse .BranchTargetId < 1 Then Continue For
            KnownExit(StatementRow) = 1
            Dim As LongInt GroupSlot = LabelGroups(.BranchTargetId)
            If GroupSlot > 0 Then
                Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(StatementRow, 3))
                If SingleSelectMarkAncestors(BlockRow, GroupSlot, Index, WorkLeft, FailureText) = 0 Then Return 0
            End If
        End With
    Next NodeId
    StatementRow = Schema27First("ST")
    Do While StatementRow > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema27Number(StatementRow, 9) = SINGLE_SELECT_EXIT_TOKEN AndAlso KnownExit(StatementRow) = 0 Then
            Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(StatementRow, 3))
            For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
                WorkLeft -= 1: If WorkLeft < 0 Then Return 0
                If BlockRow = 0 Then Exit For
                If Index.GroupAtBlock(BlockRow) > 0 Then
                    FailureText = "single SELECT explicit exit target is unavailable": Return 0
                End If
                BlockRow = Schema27Find("BLK", Schema27Value(BlockRow, 2))
            Next Depth
            If BlockRow > 0 Then WorkLeft = -1: Return 0
        End If
        StatementRow = Schema27Rows(StatementRow).NextTag
    Loop
    Return -1
End Function

' Only lexical intent is read here. The compiler has already proved an empty
' ELSE body. Any comment, continuation, directive or unexpected remaining text
' keeps it quiet. Source revisions and byte bounds are verified by the runner.
Private Function SingleSelectEmptyElseIntent(ByVal ElseRow As LongInt, ByVal EndRow As LongInt, _
    SourceBytes() As String, Files() As LongInt, ByVal FileCount As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt FirstLocation = SingleSelectStatementLocation(ElseRow, FailureText)
    Dim As LongInt LastLocation = SingleSelectStatementLocation(EndRow, FailureText)
    If FirstLocation = 0 OrElse LastLocation = 0 Then Return -1
    Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(FirstLocation, 4))
    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
    Dim As Integer FileSlot = 1
    Do While FileSlot <= FileCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return -1
        If Files(FileSlot) = FileRow Then Exit Do
        FileSlot += 1
    Loop
    Dim As LongInt Position = Schema27Number(FirstLocation, 10), LastByte = Schema27Number(LastLocation, 9)
    If FileSlot > FileCount OrElse Schema27Value(FirstLocation, 4) <> Schema27Value(LastLocation, 4) Then Return -1
    If Position < 0 OrElse LastByte < Position OrElse LastByte > Len(SourceBytes(FileSlot)) Then
        FailureText = "single SELECT empty ELSE physical range is invalid": Return -1
    End If
    Dim As Integer HasElseWord
    Do While Position < LastByte
        WorkLeft -= 1: If WorkLeft < 0 Then Return -1
        Dim As Integer ByteValue = Asc(SourceBytes(FileSlot), Position + 1)
        Select Case ByteValue
        Case 9, 10, 13, 32, 58
            Position += 1
        Case Else
            If HasElseWord OrElse Position + 4 > LastByte OrElse _
               UCase(Mid(SourceBytes(FileSlot), Position + 1, 4)) <> "ELSE" Then Return -1
            Position += 4: HasElseWord = -1
        End Select
    Loop
    Return (HasElseWord = 0)
End Function

#EndIf
' end of fb_linter_single_select_inputs.bi
