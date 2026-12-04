' Project: fb-linter
' File: fb_linter_conditional_model.bi
' Purpose: Index original compiler-owned IIf operands and expression wrappers.
' Responsibilities: Exact argument roles, native predecessors and fresh reporting.
' This file intentionally does NOT infer operands from source spelling or spans.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_CONDITIONAL_MODEL_BI
#Define FB_LINTER_CONDITIONAL_MODEL_BI
#Include Once "fb_linter_conditional_source.bi"

' Indexing compiler-owned conditional and parser-origin receipts can touch
' several rows for each source expression. Keep its traversal bound separate
' from the Boolean clause cap, which limits actual derived clause growth.
Const BOOLEAN_MODEL_WORK_LIMIT As LongInt = 8 * SCHEMA27_ROW_LIMIT

Type CompilerConditionalFrame
    RowIndex As LongInt
    OwnerRow As LongInt
    ParsedSourceRow As LongInt
    ArgumentCount As LongInt
    ArgumentRows(0 To 2) As LongInt
    IsIIf As Integer
End Type

Function ConditionalMappedSite(ByRef RootPath As String, ByRef DomainText As String, _
    ByVal RowIndex As LongInt, ByRef SitePath As String, ByRef SiteLine As Integer, _
    ByRef SiteColumn As Integer) As Integer
    Dim As LongInt LocationRow = Schema27Find("LOC", DomainText, Schema27Value(RowIndex, 1), "range")
    If Schema27Value(LocationRow, 11) <> "mapped" Then Return 0
    Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
    Dim As LongInt LineValue = Schema27Number(LocationRow, 5)
    Dim As LongInt ColumnValue = Schema27Number(LocationRow, 6)
    If FileRow = 0 OrElse LineValue < 1 OrElse LineValue > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
       ColumnValue < 0 OrElse ColumnValue >= CONSTRUCT_METRIC_POSITION_LIMIT Then Return 0
    SitePath = Schema27Value(FileRow, 2)
    SiteLine = CInt(LineValue): SiteColumn = CInt(ColumnValue + 1)
    Return -1
End Function

Function PrepareConditionalReplayOwners(Statements() As BooleanReplayStatement, _
    ByVal StatementCount As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt WorkLeft = BOOLEAN_MODEL_WORK_LIMIT
    Dim As Integer ReplayBlocks(), HasReplay
    For Slot As LongInt = 1 To StatementCount
        If Statements(Slot).NeedsEager = 0 Then Continue For
        If HasReplay = 0 Then
            ReDim ReplayBlocks(0 To Schema27RowCount)
            HasReplay = -1
        End If
        Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(Statements(Slot).RowIndex, 3))
        Do While BlockRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then FailureText = "compiler conditional replay ownership budget exceeded": Return 0
            If Schema27Value(BlockRow, 5) = "if" Then
                Dim As LongInt HeaderRow = Schema27Find("ST", Schema27Value(BlockRow, 3))
                Dim As LongInt HeaderSlot = Schema27Rows(HeaderRow).WorkOrdinal
                If HeaderSlot < 1 OrElse HeaderSlot > StatementCount Then
                    FailureText = "compiler conditional replay header is missing": Return 0
                End If
                ' A macro in either result arm needs the enclosing IF checked
                ' against the expanded model as well. Otherwise its condition
                ' stays in the original pass and the pair is never assembled.
                Statements(HeaderSlot).NeedsEager = -1
                ReplayBlocks(BlockRow) = -1
            End If
            BlockRow = Schema27Find("BLK", Schema27Value(BlockRow, 2))
        Loop
    Next Slot
    If HasReplay = 0 Then Return -1
    For Slot As LongInt = 1 To StatementCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "compiler conditional replay arm budget exceeded": Return 0
        Dim As LongInt BlockRow = Schema27Find("BLK", Schema27Value(Statements(Slot).RowIndex, 3))
        ' ELSEIF/ELSE arms share their IF's BLK but not its opening ST. Move
        ' their accepted statements into the same proved replay query, too;
        ' otherwise a macro-only child can leave a plain ELSEIF in the original
        ' query with no child expression. No indentation or source walk is used.
        If ReplayBlocks(BlockRow) <> 0 Then Statements(Slot).NeedsEager = -1
    Next Slot
    Return -1
End Function

' Source bytes are used only to verify the compiler's opened-file revision.
' They never establish an intrinsic identity or the roles of its operands.
Private Function ConditionalVerifySourceRevisions(ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt RowIndex = Schema27First("FILE"), SourceBytes, FileCount
    Do While RowIndex > 0
        WorkLeft -= 1: FileCount += 1
        Dim As LongInt FileBytes = Schema27Number(RowIndex, 3)
        If WorkLeft < 0 OrElse FileCount > CONDITIONAL_SOURCE_FILE_LIMIT OrElse FileBytes < 0 OrElse _
           FileBytes > CONDITIONAL_SOURCE_BYTE_LIMIT - SourceBytes Then
            FailureText = "compiler conditional source input budget exceeded": Return 0
        End If
        Dim As String FilePath = Schema27Value(RowIndex, 2), RawText
        If FixReadBytes(FilePath, RawText) = 0 OrElse Len(RawText) <> FileBytes Then
            FailureText = "compiler conditional source revision is unavailable": Return 0
        End If
        If SourceRevisionDigest(RawText) <> Schema27Value(RowIndex, 4) Then
            FailureText = "compiler conditional source revision changed": Return 0
        End If
        SourceBytes += FileBytes
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Function ConditionalHeaderLocationsComplete(Statements() As BooleanReplayStatement, _
    ByVal StatementCount As LongInt, ByVal IsReplay As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ' Accepted IF headers own reporting and replay anchors independently of
    ' expression roles. Declaration substatements can have no physical LOC;
    ' a missing conditional header must not silently omit one branch.
    Dim As LongInt IfToken, ElseIfToken
    If BooleanConditionKeywordIds(IfToken, ElseIfToken) = 0 Then
        FailureText = "compiler conditional keyword identities are incomplete": Return 0
    End If
    ' During replay the statement array retains original reporting anchors.
    ' Its row numbers belong to the suspended model. Current ST rows and their
    ' proved work ordinals supply the corresponding expanded statement here.
    Dim As LongInt HeaderRow = Schema27First("ST")
    Do While HeaderRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "compiler conditional statement work budget exceeded": Return 0
        Dim As LongInt EndingRow = Schema27Find("STE", Schema27Value(HeaderRow, 1))
        Dim As LongInt TokenId = Schema27Number(HeaderRow, 9)
        If Schema27Value(EndingRow, 3) = "parsed" AndAlso Schema27Value(EndingRow, 2) = "compound" AndAlso _
           (TokenId = IfToken OrElse TokenId = ElseIfToken) Then
            Dim As LongInt Slot = Schema27Rows(HeaderRow).WorkOrdinal
            If Slot < 1 OrElse Slot > StatementCount Then Return 0
            If ((Statements(Slot).NeedsEager <> 0) = (IsReplay <> 0)) Then
                ' Physical branch presentation excludes generated headers.
                ' They can lack LOC without being incomplete; MR records
                ' establish that origin even when this rule needs no replay.
                Dim As String HeaderId = Schema27Value(HeaderRow, 1)
                If IsReplay = 0 AndAlso (Schema27Find("MR", "statement", HeaderId, "start") > 0 OrElse _
                   Schema27Find("MR", "statement", HeaderId, "end") > 0) Then
                    HeaderRow = Schema27Rows(HeaderRow).NextTag: Continue Do
                End If
                If Schema27Find("LOC", "statement", Schema27Value(HeaderRow, 1), "range") = 0 Then
                    FailureText = "compiler conditional statement location is missing": Return 0
                End If
            End If
        End If
        HeaderRow = Schema27Rows(HeaderRow).NextTag
    Loop
    Return -1
End Function

Function IndexCompilerConditionals(Frames() As CompilerConditionalFrame, _
    Statements() As BooleanReplayStatement, ByVal StatementCount As LongInt, ByVal IsReplay As Integer, _
    ByRef FailureText As String) As Integer
    FailureText = "compiler original IIf evidence is incomplete"
    If Schema27Count("E") > BOOLEAN_MODEL_EXPRESSION_LIMIT Then
        FailureText = "compiler conditional expression budget exceeded": Return 0
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If IifExpressionInputsAvailable(ModuleOrdinal) = 0 Then
            FailureText = "compiler original IIf operands are unavailable": Return 0
        End If
    Next ModuleOrdinal
    Dim As IifExpressionInput Inputs()
    Dim As LongInt InputCount, WorkLeft = BOOLEAN_MODEL_WORK_LIMIT
    If IndexIifExpressionInputs(Inputs(), InputCount) = 0 Then Return 0
    If ConditionalHeaderLocationsComplete(Statements(), StatementCount, IsReplay, WorkLeft, FailureText) = 0 Then Return 0
    ReDim Frames(0 To Schema27Count("E"))
    Dim As LongInt RowIndex = Schema27First("E")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "compiler conditional expression work budget exceeded": Return 0
        Dim As LongInt ExpressionId = Schema27Number(RowIndex, 1)
        If ExpressionId < 1 OrElse ExpressionId > UBound(Frames) Then Return 0
        Dim As LongInt OwnerRow = Schema27Find("OWN", "expression", Schema27Value(RowIndex, 1))
        Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(OwnerRow, 3))
        If StatementRow > 0 Then
            Frames(ExpressionId).RowIndex = RowIndex: Frames(ExpressionId).OwnerRow = StatementRow
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' cExpression can observe the same lowered AST after an intrinsic returns.
    ' Follow its explicit parsed-source links, stopping at native operators or
    ' an original IIf occurrence; folding does not turn an arm into its parent.
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "compiler conditional origin work budget exceeded": Return 0
        If Schema27Value(RowIndex, 1) = "expression" AndAlso Schema27Value(RowIndex, 3) = "expression" AndAlso _
           Schema27Value(RowIndex, 5) = "parsed-expression-source" Then
            Dim As LongInt ParentId = Schema27Number(RowIndex, 2), ChildId = Schema27Number(RowIndex, 4)
            If ParentId < 1 OrElse ParentId > UBound(Frames) OrElse ChildId < 1 OrElse ChildId >= ParentId Then Return 0
            Dim As LongInt ChildRow = Schema27Subject("expression", Schema27Value(RowIndex, 4))
            If ChildRow = 0 OrElse Frames(ChildId).OwnerRow <> Frames(ParentId).OwnerRow Then Return 0
            If ChildId > Schema27Number(Frames(ParentId).ParsedSourceRow, 1) Then Frames(ParentId).ParsedSourceRow = ChildRow
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For InputSlot As LongInt = 1 To InputCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "compiler conditional occurrence work budget exceeded": Return 0
        With Inputs(InputSlot)
            Dim As LongInt ExpressionId = Schema27Number(.ExpressionRow, 1)
            Dim As LongInt StatementRow = Frames(ExpressionId).OwnerRow, Slot
            If StatementRow > 0 Then Slot = Schema27Rows(StatementRow).WorkOrdinal
            If Slot < 1 OrElse Slot > StatementCount OrElse _
               ((Statements(Slot).NeedsEager <> 0) <> (IsReplay <> 0)) Then Continue For
            ' Physical ranges affect only the existing reporting policy. Macro
            ' statements use their proved expanded query and invocation anchor.
            Dim As LongInt LocationRow = Schema27Find("LOC", "expression", Schema27Value(.ExpressionRow, 1), "range")
            If LocationRow = 0 Then
                FailureText = "compiler conditional reporting location is missing": Return 0
            End If
            If IsReplay = 0 AndAlso Schema27Value(LocationRow, 11) <> "mapped" Then Continue For
            With Frames(ExpressionId)
                .IsIIf = -1: .ArgumentCount = 3
                .ArgumentRows(2) = Inputs(InputSlot).ConditionRow
                .ArgumentRows(1) = Inputs(InputSlot).TrueRow
                .ArgumentRows(0) = Inputs(InputSlot).FalseRow
            End With
        End With
    Next InputSlot
    If ConditionalVerifySourceRevisions(WorkLeft, FailureText) = 0 Then Return 0
    FailureText = ""
    Return -1
End Function

#EndIf
' end of fb_linter_conditional_model.bi
