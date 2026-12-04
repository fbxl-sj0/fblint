' Project: fb-linter optional declaration layout
' File: fb_linter_late_items.bi
' Purpose: Review local items appearing after ordinary statements in a block.
' Responsibilities: Native item kinds, branch-local prefix state and macro contexts.
' This file intentionally does NOT hoist declarations or assume Rust visibility.
#Ifndef FB_LINTER_LATE_ITEMS_BI
#Define FB_LINTER_LATE_ITEMS_BI

' core/fbint.bi: DECLARE, CONST, TYPE, UNION, ENUM form this native token run.
Const LATE_ITEM_DECLARE As LongInt = 334
Const LATE_ITEM_CONST As LongInt = 335
Const LATE_ITEM_TYPE As LongInt = 336
Const LATE_ITEM_UNION As LongInt = 337
Const LATE_ITEM_ENUM As LongInt = 338
Const LATE_ITEM_STATE_LIMIT As LongInt = 100000
Const LATE_ITEM_HASH_SIZE As Integer = 8191

Type LateItemState
    KeyRow As LongInt
    NextSlot As LongInt
    CurrentCaseKey As LongInt
    SeenStatement As UByte
    Stopped As UByte
    IsCloser As UByte
End Type

Private Function LateItemStateAt(ByVal KeyRow As LongInt, ByVal CreateEntry As Integer, _
    States() As LateItemState, Heads() As LongInt, ByRef Count As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As LongInt
    If KeyRow < 1 OrElse KeyRow > Schema27RowCount Then FailureText = "late-item scope key is invalid": Return 0
    Dim As Integer Bucket = CInt(KeyRow Mod LATE_ITEM_HASH_SIZE)
    Dim As LongInt Slot = Heads(Bucket)
    Do While Slot > 0
        If SemanticValueSpendWork(WorkLeft, "late-item scope lookup budget exceeded", FailureText) = 0 Then Return 0
        If Slot > Count Then FailureText = "late-item scope chain is invalid": Return 0
        If States(Slot).KeyRow = KeyRow Then Return Slot
        Slot = States(Slot).NextSlot
    Loop
    If CreateEntry = 0 Then Return 0
    If Count >= LATE_ITEM_STATE_LIMIT Then FailureText = "late-item scope limit exceeded": Return 0
    Count += 1
    If Count > UBound(States) Then ReDim Preserve States(0 To (UBound(States) + 1) * 2 - 1)
    States(Count).KeyRow = KeyRow: States(Count).NextSlot = Heads(Bucket): Heads(Bucket) = Count
    Return Count
End Function

Private Function LateItemMacroContext(ByRef SubjectKind As String, ByRef SubjectId As String, _
    ByRef RoleText As String, ByRef LocationRole As String, ByRef FailureText As String) As LongInt
    Dim As LongInt MacroRow = Schema27Find("MR", SubjectKind, SubjectId, RoleText)
    If MacroRow > 0 Then Return Schema27Number(MacroRow, 3)
    ' A mapped opening has a physical source identity even under #line.
    ' An unmapped opening without its macro origin is not a normal context.
    Dim As LongInt LocationRow = Schema27Find("LOC", SubjectKind, SubjectId, LocationRole)
    If LocationRow = 0 OrElse Schema27Value(LocationRow, 11) <> "mapped" Then FailureText = "late-item opening context is incomplete"
    Return 0
End Function

Private Function LateItemStatementContext(ByVal StatementRow As LongInt, ByRef FailureText As String) As LongInt
    Dim As String KindText = "statement", IdentityText = Schema27Value(StatementRow, 1)
    Dim As String RoleText = "start", LocationRole = "opening-token"
    Return LateItemMacroContext(KindText, IdentityText, RoleText, LocationRole, FailureText)
End Function

Private Function LateItemBlockContext(ByVal KeyRow As LongInt, ByRef FailureText As String) As LongInt
    If Schema27Value(KeyRow, 0) = "BLK" Then
        Return LateItemStatementContext(Schema27Find("ST", Schema27Value(KeyRow, 3)), FailureText)
    End If
    Dim As String KeyText = Schema27Value(KeyRow, 3)
    If Left(KeyText, 7) = "if-arm:" Then
        KeyText = ReplaceAll(KeyText, ":", Chr(9))
        Dim As String KindText = "construct", IdentityText = FblintTsvField(KeyText, 1)
        Dim As String RoleText = "if-arm:" + FblintTsvField(KeyText, 2)
        Return LateItemMacroContext(KindText, IdentityText, RoleText, RoleText, FailureText)
    End If
    If Left(KeyText, 19) = "select-case-clause:" Then
        Return LateItemStatementContext(Schema27Find("ST", Mid(KeyText, 20)), FailureText)
    End If
    FailureText = "late-item block context key is invalid": Return 0
End Function

Private Function LateItemScopeKey(ByVal StatementRow As LongInt, States() As LateItemState, Heads() As LongInt, _
    ByRef StateCount As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As LongInt
    Dim As String BlockId = Schema27Value(StatementRow, 3), StatementId = Schema27Value(StatementRow, 1)
    If BlockId = "0" Then Return 0 ' FreeBASIC's module statement stream is not a Rust block.
    Dim As LongInt BlockRow = Schema27Find("BLK", BlockId)
    Dim As String BlockKind = Schema27Value(BlockRow, 5), OwnerText = Schema27Value(StatementRow, 4)
    Select Case BlockKind
    Case "procedure", "scope", "for", "do", "while", "with"
        Return BlockRow
    Case "if"
        Dim As LongInt Membership = Schema27Find("K", "symbol", OwnerText, "if-arm-statement:" + StatementId)
        If Membership = 0 Then
            ' ELSE/ELSEIF and block closers are arm boundaries, not body items.
            If Schema20Choice(LTrim(Str(Schema27Number(StatementRow, 9))), "|268|269|340|") Then Return 0
            FailureText = "late-item IF statement membership is missing": Return 0
        End If
        Dim As String Payload = Schema27Value(Membership, 4)
        If FblintTsvField(Payload, 0) <> BlockId Then FailureText = "late-item IF membership crosses blocks": Return 0
        Dim As LongInt ArmRow = Schema27Find("K", "symbol", OwnerText, "if-arm:" + BlockId + ":" + FblintTsvField(Payload, 1))
        If ArmRow = 0 Then FailureText = "late-item IF arm is missing"
        Return ArmRow
    Case "select"
        Dim As LongInt Slot = LateItemStateAt(BlockRow, -1, States(), Heads(), StateCount, WorkLeft, FailureText)
        If Slot = 0 Then Return 0
        If Schema27Number(StatementRow, 9) = SELECT_INPUT_CASE_TOKEN Then
            Dim As LongInt ClauseRow = Schema27Find("K", "symbol", OwnerText, "select-case-clause:" + StatementId)
            If ClauseRow = 0 Then FailureText = "late-item CASE clause is missing": Return 0
            If FblintTsvField(Schema27Value(ClauseRow, 4), 0) <> BlockId Then FailureText = "late-item CASE crosses blocks": Return 0
            States(Slot).CurrentCaseKey = ClauseRow
            Return 0
        End If
        If States(Slot).CurrentCaseKey = 0 Then FailureText = "late-item SELECT body has no accepted CASE": Return 0
        Return States(Slot).CurrentCaseKey
    End Select
    ' Aggregate, enumeration, namespace, EXTERN and assembly bodies are not
    ' runtime statement blocks. Their nested real procedure bodies are separate.
    Return 0
End Function

Sub RunLateItemChecks(ByRef RootPath As String)
    If SelectedRuleCount = 0 OrElse Options.SemanticAnalysis = 0 OrElse RuleIsEnabled("FBL-DECL-033", "decl") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: late local items require complete native source blocks for " + RootPath: Exit Sub
    End If
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String ModuleText = LTrim(Str(ModuleOrdinal))
        If Schema27Value(Schema27Find("CAP", ModuleText, "if-arm-inputs"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", ModuleText, "select-case-inputs"), 3) <> "available" OrElse _
           Schema27Value(Schema27Find("CAP", ModuleText, "macro-reference-origins"), 3) <> "available" Then
            RecordAnalysisFailure "fb-linter: late-item branch or macro contracts are unavailable for " + RootPath: Exit Sub
        End If
    Next ModuleOrdinal
    Dim As LongInt WorkLeft = FormalSpanWorkBudget(), StateCount, ByteCount
    Dim As String FailureText
    Dim As LateItemState States()
    Dim As LongInt Heads(0 To LATE_ITEM_HASH_SIZE - 1)
    ReDim States(0 To 63)
    Dim As LongInt RowIndex = Schema27First("BLK")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "late-item closure budget exceeded", FailureText) = 0 Then Exit Do
        Dim As LongInt ClosingRow = Schema27Find("BEND", Schema27Value(RowIndex, 1))
        If ClosingRow = 0 Then FailureText = "late-item block closure is missing": Exit Do
        If Schema27Value(ClosingRow, 2) <> Schema27Value(RowIndex, 3) Then
            Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(ClosingRow, 2))
            Dim As LongInt Slot = LateItemStateAt(StatementRow, -1, States(), Heads(), StateCount, WorkLeft, FailureText)
            If Slot = 0 Then Exit Do
            States(Slot).IsCloser = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If Len(FailureText) = 0 Then DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText)
    Dim As FormalSpanFinding Pending()
    Dim As String Messages()
    Dim As LongInt PendingCount
    ReDim Pending(0 To 31): ReDim Messages(0 To 31)
    RowIndex = Schema27First("ST")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        If SemanticValueSpendWork(WorkLeft, "late-item statement budget exceeded", FailureText) = 0 Then Exit Do
        Dim As LongInt ClosingSlot = LateItemStateAt(RowIndex, 0, States(), Heads(), StateCount, WorkLeft, FailureText)
        If ClosingSlot > 0 AndAlso States(ClosingSlot).IsCloser Then RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
        Dim As LongInt KeyRow = LateItemScopeKey(RowIndex, States(), Heads(), StateCount, WorkLeft, FailureText)
        If Len(FailureText) Then Exit Do
        If KeyRow > 0 Then
            Dim As String StatementId = Schema27Value(RowIndex, 1)
            Dim As LongInt EndingRow = Schema27Find("STE", StatementId)
            If Schema27Value(EndingRow, 3) <> "parsed" Then FailureText = "late-item source statement was not accepted": Exit Do
            Dim As LongInt Slot = LateItemStateAt(KeyRow, -1, States(), Heads(), StateCount, WorkLeft, FailureText)
            If Slot = 0 Then Exit Do
            Dim As LongInt KeywordId = Schema27Number(RowIndex, 9)
            Dim As Integer IsItem = Schema27Value(EndingRow, 2) = "declaration" AndAlso _
                KeywordId >= LATE_ITEM_DECLARE AndAlso KeywordId <= LATE_ITEM_ENUM
            If IsItem = 0 Then
                States(Slot).SeenStatement = 1
            ElseIf States(Slot).SeenStatement AndAlso States(Slot).Stopped = 0 Then
                Dim As LongInt ItemContext = LateItemStatementContext(RowIndex, FailureText)
                Dim As LongInt BlockContext = LateItemBlockContext(KeyRow, FailureText)
                If Len(FailureText) Then Exit Do
                If ItemContext <> BlockContext Then
                    ' Match Clippy's stop, not merely a one-item skip: a macro
                    ' introduced an item in a different expansion context.
                    States(Slot).Stopped = 1
                Else
                    If PendingCount >= LATE_ITEM_STATE_LIMIT Then FailureText = "late-item finding limit exceeded": Exit Do
                    If PendingCount > UBound(Pending) Then
                        ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
                        ReDim Preserve Messages(0 To UBound(Pending))
                    End If
                    Dim As AssignmentStorage Origin
                    Origin.LocationRow = Schema27Find("LOC", "statement", StatementId, "opening-token")
                    Origin.MacroOriginRow = Schema27Find("MR", "statement", StatementId, "start")
                    If SelfAssignmentSite(Origin, Pending(PendingCount), WorkLeft, FailureText) = 0 Then Exit Do
                    Dim As String ItemKind
                    Select Case KeywordId
                    Case LATE_ITEM_DECLARE: ItemKind = "prototype"
                    Case LATE_ITEM_CONST: ItemKind = "constant"
                    Case LATE_ITEM_TYPE: ItemKind = "type"
                    Case LATE_ITEM_UNION: ItemKind = "union"
                    Case LATE_ITEM_ENUM: ItemKind = "enum"
                    End Select
                    Messages(PendingCount) = "Local " + ItemKind + " item follows ordinary statements in this block. " + _
                        "Review the explicitly selected declaration-layout convention. FreeBASIC declarations are sequential; " + _
                        "moving them can change bindings, scope or evaluation. No automatic hoisting is offered."
                    PendingCount += 1
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        If PlanFindingPublication(Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, "FBL-DECL-033", Messages(Slot)) = 0 Then Exit For
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: late-item publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, "FBL-DECL-033", Messages(Slot), "decl", SEVERITY_WARNING
    Next Slot
End Sub

#EndIf
' end of fb_linter_late_items.bi
