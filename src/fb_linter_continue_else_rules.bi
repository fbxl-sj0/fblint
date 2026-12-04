' Project: fb-linter control-flow rules
' File: fb_linter_continue_else_rules.bi
' Purpose: Find ELSE arms that continue their enclosing loop before following work.
' Responsibilities: Validate native loop targets, scope exits and cleanup receipts.
' This file intentionally does NOT invert conditions, move code or offer fixes.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_CONTINUE_ELSE_RULES_BI
#Define FB_LINTER_CONTINUE_ELSE_RULES_BI

Const CONTINUE_ELSE_WORK_LIMIT As LongInt = 16 * SCHEMA27_ROW_LIMIT

Type ControlContinueNativeFacts
    ExitRows(Any) As LongInt
    ExitEndRows(Any) As LongInt
    ExitCleanupCounts(Any) As LongInt
    ExitObservedCleanup(Any) As LongInt
    CleanupRows(Any) As LongInt
    CleanupExitIds(Any) As LongInt
    CleanupOrdinals(Any) As LongInt
    CleanupInserted(Any) As UByte
    CleanupNodeIds(Any) As LongInt
    CleanupNodeCounts(Any) As UByte
    NamespaceId As LongInt
    ExitCount As LongInt
    CleanupCount As LongInt
    CleanupNodeCount As LongInt
End Type

Private Function ContinueElseInteger(ByRef Payload As String, ByVal FieldIndex As Integer, _
    ByRef ValueOut As LongInt) As Integer
    Dim As String FieldText = FblintTsvField(Payload, FieldIndex)
    Return FblintParseSemanticInteger(FieldText, ValueOut)
End Function

Private Function ContinueElsePropertyId(ByRef KeyText As String, ByRef Prefix As String, _
    ByRef Identity As LongInt) As Integer
    If Left(KeyText, Len(Prefix)) <> Prefix Then Return 0
    Dim As String IdentityText = Mid(KeyText, Len(Prefix) + 1)
    If FblintParseSemanticInteger(IdentityText, Identity) = 0 OrElse Identity < 1 Then Return -1
    Return -1
End Function

Private Function ContinueElseNativeFacts(ByVal ModuleOrdinal As LongInt, _
    ByRef Facts As ControlContinueNativeFacts, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As String ModuleText = LTrim(Str(ModuleOrdinal))
    If Schema27Value(Schema27Find("CAP", ModuleText, "native-block-structure"), 3) <> "available" OrElse _
       Schema27Value(Schema27Find("CAP", ModuleText, "native-block-provenance"), 3) <> "available" OrElse _
       Schema27Value(Schema27Find("CAP", ModuleText, "native-lexical-cleanup"), 3) <> "available" Then
        FailureText = "ELSE CONTINUE restructuring requires complete native scope and cleanup receipts"
        Return 0
    End If

    Dim As LongInt RowIndex = Schema27First("K"), SummaryRow, ProvenanceRow
    Dim As String KeyText, DomainText, IdentityText, SummaryPayload, ProvenancePayload
    Dim As LongInt ExpectedProcedures, ExpectedScopes, ExpectedExits, ExpectedCleanups
    Dim As LongInt ExpectedOrigins, ExpectedCleanupNodes
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "ELSE CONTINUE native-receipt budget exceeded": Return 0
        If Schema27Rows(RowIndex).ModuleOrdinal = ModuleOrdinal AndAlso Schema27Value(RowIndex, 1) = "symbol" Then
            KeyText = Schema27Value(RowIndex, 3)
            If Left(KeyText, Len("native-block-counts:")) = "native-block-counts:" Then
                If SummaryRow > 0 Then FailureText = "native block summary is ambiguous": Return 0
                SummaryRow = RowIndex
            ElseIf Left(KeyText, Len("native-block-provenance-counts:")) = "native-block-provenance-counts:" Then
                If ProvenanceRow > 0 Then FailureText = "native block provenance summary is ambiguous": Return 0
                ProvenanceRow = RowIndex
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If SummaryRow < 1 OrElse ProvenanceRow < 1 Then
        FailureText = "native block and cleanup count receipts are missing": Return 0
    End If

    IdentityText = Schema27Value(SummaryRow, 2)
    If Schema27Value(SummaryRow, 1) <> "symbol" OrElse _
       Mid(Schema27Value(SummaryRow, 3), Len("native-block-counts:") + 1) <> IdentityText OrElse _
       Schema27Value(ProvenanceRow, 1) <> "symbol" OrElse Schema27Value(ProvenanceRow, 2) <> IdentityText OrElse _
       Mid(Schema27Value(ProvenanceRow, 3), Len("native-block-provenance-counts:") + 1) <> IdentityText Then
        FailureText = "native block summaries have conflicting namespace identities": Return 0
    End If
    If FblintParseSemanticInteger(IdentityText, Facts.NamespaceId) = 0 OrElse Facts.NamespaceId < 1 Then
        FailureText = "native block namespace identity is invalid": Return 0
    End If

    SummaryPayload = Schema27Value(SummaryRow, 4)
    ProvenancePayload = Schema27Value(ProvenanceRow, 4)
    If ContinueElseInteger(SummaryPayload, 0, ExpectedProcedures) = 0 OrElse _
       ContinueElseInteger(SummaryPayload, 1, ExpectedScopes) = 0 OrElse _
       ContinueElseInteger(SummaryPayload, 2, ExpectedExits) = 0 OrElse _
       ContinueElseInteger(SummaryPayload, 3, ExpectedCleanups) = 0 OrElse _
       ContinueElseInteger(ProvenancePayload, 0, ExpectedOrigins) = 0 OrElse _
       ContinueElseInteger(ProvenancePayload, 1, ExpectedCleanupNodes) = 0 Then
        FailureText = "native block summary fields are malformed": Return 0
    End If
    If ExpectedProcedures > Schema27Count("K") OrElse ExpectedScopes > Schema27Count("K") OrElse _
       ExpectedExits > Schema27Count("K") OrElse ExpectedCleanups > Schema27Count("K") OrElse _
       ExpectedOrigins > Schema27Count("K") OrElse ExpectedCleanupNodes > ExpectedCleanups OrElse _
       ExpectedOrigins <> ExpectedProcedures + ExpectedScopes Then
        FailureText = "native block summary exceeds its source closure": Return 0
    End If

    Facts.ExitCount = ExpectedExits
    Facts.CleanupCount = ExpectedCleanups
    Facts.CleanupNodeCount = ExpectedCleanupNodes
    ReDim Facts.ExitRows(0 To ExpectedExits)
    ReDim Facts.ExitEndRows(0 To ExpectedExits)
    ReDim Facts.ExitCleanupCounts(0 To ExpectedExits)
    ReDim Facts.ExitObservedCleanup(0 To ExpectedExits)
    ReDim Facts.CleanupRows(0 To ExpectedCleanups)
    ReDim Facts.CleanupExitIds(0 To ExpectedCleanups)
    ReDim Facts.CleanupOrdinals(0 To ExpectedCleanups)
    ReDim Facts.CleanupInserted(0 To ExpectedCleanups)
    ReDim Facts.CleanupNodeIds(0 To ExpectedCleanups)
    ReDim Facts.CleanupNodeCounts(0 To ExpectedCleanups)

    Dim As LongInt ActualProcedures, ActualScopes, ActualOrigins
    Dim As LongInt ActualExits, ActualExitEnds, ActualCleanups, ActualInsertions, ActualCleanupNodes
    Dim As LongInt Identity, ExitIdentity, Ordinal, SymbolId, OwnerId, NodeId, Inserted
    Dim As LongInt FirstNumber, SecondNumber, ThirdNumber, FourthNumber, FifthNumber, SixthNumber
    Dim As String Prefix, Payload
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "ELSE CONTINUE native-receipt budget exceeded": Return 0
        If Schema27Rows(RowIndex).ModuleOrdinal = ModuleOrdinal Then
            DomainText = Schema27Value(RowIndex, 1)
            IdentityText = Schema27Value(RowIndex, 2)
            KeyText = Schema27Value(RowIndex, 3)
            Payload = Schema27Value(RowIndex, 4)
            If DomainText = "symbol" AndAlso IdentityText = LTrim(Str(Facts.NamespaceId)) Then
                Prefix = "native-procedure-block:"
                If ContinueElsePropertyId(KeyText, Prefix, Identity) <> 0 Then
                    If Identity > ExpectedProcedures Then FailureText = "native procedure block identity is out of range": Return 0
                    ActualProcedures += 1
                End If
                Prefix = "native-scope-block:"
                If ContinueElsePropertyId(KeyText, Prefix, Identity) <> 0 Then
                    If Identity > ExpectedScopes Then FailureText = "native scope block identity is out of range": Return 0
                    ActualScopes += 1
                End If
                Prefix = "native-block-origin:"
                If ContinueElsePropertyId(KeyText, Prefix, Identity) <> 0 Then
                    If Identity > ExpectedOrigins Then FailureText = "native block origin identity is out of range": Return 0
                    ActualOrigins += 1
                End If
                Prefix = "native-scope-exit:"
                If ContinueElsePropertyId(KeyText, Prefix, Identity) <> 0 Then
                    If Identity > ExpectedExits OrElse Facts.ExitRows(Identity) > 0 Then
                        FailureText = "native scope exit identity is invalid": Return 0
                    End If
                    Facts.ExitRows(Identity) = CLng(RowIndex)
                    ActualExits += 1
                End If
                Prefix = "native-scope-exit-end:"
                If ContinueElsePropertyId(KeyText, Prefix, Identity) <> 0 Then
                    If Identity > ExpectedExits OrElse Facts.ExitEndRows(Identity) > 0 OrElse _
                       ContinueElseInteger(Payload, 0, FirstNumber) = 0 OrElse FirstNumber > ExpectedCleanups Then
                        FailureText = "native scope exit cleanup closure is invalid": Return 0
                    End If
                    Facts.ExitEndRows(Identity) = CLng(RowIndex)
                    Facts.ExitCleanupCounts(Identity) = FirstNumber
                    ActualExitEnds += 1
                End If
                Prefix = "native-exit-cleanup:"
                If ContinueElsePropertyId(KeyText, Prefix, Identity) <> 0 Then
                    If Identity > ExpectedCleanups OrElse Facts.CleanupRows(Identity) > 0 OrElse _
                       ContinueElseInteger(Payload, 0, ExitIdentity) = 0 OrElse _
                       ContinueElseInteger(Payload, 1, Ordinal) = 0 OrElse _
                       ContinueElseInteger(Payload, 2, SymbolId) = 0 OrElse _
                       ContinueElseInteger(Payload, 3, OwnerId) = 0 OrElse _
                       ExitIdentity < 1 OrElse ExitIdentity > ExpectedExits OrElse _
                       Ordinal <> Facts.ExitObservedCleanup(ExitIdentity) + 1 OrElse SymbolId < 1 OrElse OwnerId < 1 Then
                        FailureText = "native cleanup ownership is incomplete": Return 0
                    End If
                    Facts.ExitObservedCleanup(ExitIdentity) += 1
                    Facts.CleanupRows(Identity) = CLng(RowIndex)
                    Facts.CleanupExitIds(Identity) = ExitIdentity
                    Facts.CleanupOrdinals(Identity) = Ordinal
                    ActualCleanups += 1
                End If
                Prefix = "native-cleanup-insertion:"
                If ContinueElsePropertyId(KeyText, Prefix, Identity) <> 0 Then
                    If Identity > ExpectedCleanups OrElse Facts.CleanupRows(Identity) < 1 OrElse _
                       ContinueElseInteger(Payload, 0, Inserted) = 0 OrElse Inserted > 1 Then
                        FailureText = "native cleanup insertion ownership is invalid": Return 0
                    End If
                    Facts.CleanupInserted(Identity) = CUInt(Inserted)
                    ActualInsertions += 1
                End If
            ElseIf DomainText = "node" AndAlso KeyText = "native-exit-cleanup" Then
                If IdentityText = "" OrElse ContinueElseInteger(Payload, 0, Identity) = 0 OrElse _
                   Identity < 1 OrElse Identity > ExpectedCleanups OrElse Facts.CleanupNodeCounts(Identity) <> 0 OrElse _
                   FblintParseSemanticInteger(IdentityText, NodeId) = 0 OrElse NodeId < 1 Then
                    FailureText = "native cleanup node link is invalid": Return 0
                End If
                Facts.CleanupNodeCounts(Identity) = 1
                Facts.CleanupNodeIds(Identity) = NodeId
                ActualCleanupNodes += 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If ActualProcedures <> ExpectedProcedures OrElse ActualScopes <> ExpectedScopes OrElse _
       ActualOrigins <> ExpectedOrigins OrElse ActualExits <> ExpectedExits OrElse _
       ActualExitEnds <> ExpectedExits OrElse ActualCleanups <> ExpectedCleanups OrElse _
       ActualInsertions <> ExpectedCleanups OrElse ActualCleanupNodes <> ExpectedCleanupNodes Then
        FailureText = "native scope and cleanup receipts do not close their advertised counts": Return 0
    End If

    For Identity = 1 To ExpectedProcedures
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "ELSE CONTINUE native-receipt budget exceeded": Return 0
        If Schema27Find("K", "symbol", LTrim(Str(Facts.NamespaceId)), _
            "native-procedure-block:" + LTrim(Str(Identity))) = 0 Then
            FailureText = "native procedure block identity is missing": Return 0
        End If
    Next Identity
    For Identity = 1 To ExpectedScopes
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "ELSE CONTINUE native-receipt budget exceeded": Return 0
        If Schema27Find("K", "symbol", LTrim(Str(Facts.NamespaceId)), _
            "native-scope-block:" + LTrim(Str(Identity))) = 0 Then
            FailureText = "native scope block identity is missing": Return 0
        End If
    Next Identity
    For Identity = 1 To ExpectedOrigins
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "ELSE CONTINUE native-receipt budget exceeded": Return 0
        Dim As LongInt OriginRow = Schema27Find("K", "symbol", LTrim(Str(Facts.NamespaceId)), _
            "native-block-origin:" + LTrim(Str(Identity)))
        If OriginRow = 0 Then FailureText = "native block origin identity is missing": Return 0
        Payload = Schema27Value(OriginRow, 4)
        Dim As String OriginKind = FblintTsvField(Payload, 0)
        If (OriginKind <> "procedure" AndAlso OriginKind <> "scope") OrElse _
           ContinueElseInteger(Payload, 1, SymbolId) = 0 OrElse SymbolId < 1 OrElse _
           ContinueElseInteger(Payload, 2, FirstNumber) = 0 OrElse _
           ContinueElseInteger(Payload, 3, SecondNumber) = 0 OrElse _
           ContinueElseInteger(Payload, 4, ThirdNumber) = 0 Then
            FailureText = "native block origin fields are malformed": Return 0
        End If
    Next Identity
    For Identity = 1 To ExpectedExits
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "ELSE CONTINUE native-receipt budget exceeded": Return 0
        If Facts.ExitRows(Identity) = 0 OrElse Facts.ExitEndRows(Identity) = 0 Then
            FailureText = "native scope exit identity is missing": Return 0
        End If
        Payload = Schema27Value(Facts.ExitRows(Identity), 4)
        If ContinueElseInteger(Payload, 0, FirstNumber) = 0 OrElse FirstNumber < 1 OrElse _
           ContinueElseInteger(Payload, 1, SecondNumber) = 0 OrElse SecondNumber < 1 OrElse _
           ContinueElseInteger(Payload, 2, ThirdNumber) = 0 OrElse ThirdNumber < 1 OrElse _
           ContinueElseInteger(Payload, 3, FourthNumber) = 0 OrElse _
           ContinueElseInteger(Payload, 4, FifthNumber) = 0 OrElse _
           ContinueElseInteger(Payload, 5, SixthNumber) = 0 OrElse _
           ContinueElseInteger(Payload, 6, OwnerId) = 0 OrElse _
           Facts.ExitCleanupCounts(Identity) <> Facts.ExitObservedCleanup(Identity) Then
            FailureText = "native scope exit fields are malformed": Return 0
        End If
        Dim As LongInt EndPayloadCount
        Dim As String EndPayload = Schema27Value(Facts.ExitEndRows(Identity), 4)
        If ContinueElseInteger(EndPayload, 0, EndPayloadCount) = 0 OrElse _
           EndPayloadCount <> Facts.ExitObservedCleanup(Identity) Then
            FailureText = "native scope exit cleanup count disagrees with its records": Return 0
        End If
    Next Identity
    For Identity = 1 To ExpectedCleanups
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "ELSE CONTINUE native-receipt budget exceeded": Return 0
        If Facts.CleanupRows(Identity) = 0 OrElse Facts.CleanupExitIds(Identity) < 1 OrElse _
           Facts.CleanupNodeCounts(Identity) <> Facts.CleanupInserted(Identity) OrElse _
           (Facts.CleanupInserted(Identity) <> 0 AndAlso Facts.CleanupNodeIds(Identity) < 1) Then
            FailureText = "native cleanup insertion and node links disagree": Return 0
        End If
    Next Identity
    Return -1
End Function

Private Function ContinueElseLoopForTarget(ByVal TargetSlot As LongInt, _
    Blocks() As CompilerControlBlock, ByVal BlockCount As LongInt, _
    ByRef LoopBlockRow As LongInt, ByRef WorkLeft As LongInt) As Integer
    LoopBlockRow = 0
    If TargetSlot < 1 OrElse TargetSlot > BlockCount Then Return 0
    Dim As LongInt OwnerRow = Blocks(TargetSlot).OwnerRow
    If OwnerRow < 1 Then Return 0
    Dim As String OwnerStatement = Schema27Value(OwnerRow, 1)
    Dim As LongInt BlockRow = Schema27First("BLK"), MatchCount
    Do While BlockRow > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema20Choice(Schema27Value(BlockRow, 5), "|for|do|while|") <> 0 Then
            Dim As LongInt ClosingRow = Schema27Find("BEND", Schema27Value(BlockRow, 1))
            If OwnerStatement = Schema27Value(BlockRow, 3) OrElse _
               OwnerStatement = Schema27Value(ClosingRow, 2) Then
                MatchCount += 1
                LoopBlockRow = BlockRow
            End If
        End If
        BlockRow = Schema27Rows(BlockRow).NextTag
    Loop
    Return (MatchCount = 1)
End Function

Private Function ContinueElseTransfer(ByVal ContinueRow As LongInt, _
    Blocks() As CompilerControlBlock, ByVal BlockCount As LongInt, _
    ByRef BranchSlot As LongInt, ByRef TargetSlot As LongInt, _
    ByRef TargetSymbol As LongInt, ByRef WorkLeft As LongInt) As Integer
    BranchSlot = 0: TargetSlot = 0: TargetSymbol = 0
    For Slot As LongInt = 1 To BlockCount
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Blocks(Slot).OwnerRow = ContinueRow AndAlso Blocks(Slot).KindText = "branch" AndAlso _
           Blocks(Slot).BranchText = "unconditional" Then
            If BranchSlot <> 0 Then Return 0
            BranchSlot = Slot
        End If
    Next Slot
    If BranchSlot = 0 Then Return 0
    Dim As LongInt EdgeRow = Blocks(BranchSlot).FirstEdge
    If EdgeRow = 0 OrElse Schema27Value(EdgeRow, 4) <> "label" Then Return 0
    TargetSlot = Schema27Rows(EdgeRow).WorkValue
    If TargetSlot < 1 OrElse TargetSlot > BlockCount OrElse Schema27Rows(EdgeRow).WorkCount <> 0 Then Return 0
    TargetSymbol = Schema27Number(Blocks(TargetSlot).NodeRow, 9)
    Return (TargetSymbol > 0)
End Function

Private Function ContinueElseFirstAction(ByVal ElseSlot As LongInt, _
    Bodies() As EmptyControlBody, ByRef Keywords() As String, _
    ByRef ContinueRow As LongInt, ByRef WorkLeft As LongInt) As Integer
    ContinueRow = 0
    Dim As LongInt RowIndex = Schema27First("ST"), FirstAction
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema27Rows(RowIndex).WorkOrdinal = ElseSlot AndAlso Schema27Rows(RowIndex).WorkCount = 1 Then
            If FirstAction = 0 Then FirstAction = RowIndex
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If FirstAction = 0 OrElse EmptyBodyKeyword(FirstAction, Keywords()) <> "CONTINUE" Then Return 0
    If Bodies(ElseSlot).HeaderRow < 1 Then Return 0
    Dim As LongInt HeaderRow = Bodies(ElseSlot).HeaderRow
    If EmptyBodyKeyword(HeaderRow, Keywords()) <> "ELSE" Then Return 0
    ' Labels before the first action create alternate entries into this arm.
    RowIndex = Schema27Rows(HeaderRow).NextTag
    Do While RowIndex > 0 AndAlso RowIndex <> FirstAction
        WorkLeft -= 1
        If WorkLeft < 0 Then Return 0
        If Schema27Value(Schema27Find("STE", Schema27Value(RowIndex, 1)), 2) = "label" Then Return 0
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If RowIndex <> FirstAction Then Return 0
    ContinueRow = FirstAction
    Return -1
End Function

Private Function ContinueElseFollowingWork(ByVal IfBlockRow As LongInt, ByVal LoopBlockRow As LongInt, _
    ByRef Keywords() As String) As Integer
    Dim As LongInt EndingRow = Schema27Find("BEND", Schema27Value(IfBlockRow, 1))
    Dim As LongInt EndStatement = Schema27Find("ST", Schema27Value(EndingRow, 2))
    If EndingRow = 0 OrElse EndStatement = 0 Then Return 0
    Dim As LongInt NextRow = Schema27Rows(EndStatement).NextTag
    If NextRow < 1 OrElse Schema27Value(NextRow, 3) <> Schema27Value(LoopBlockRow, 1) Then Return 0
    If EmptyBodyStatementHasContent(NextRow, Keywords()) = 0 Then Return 0
    If Schema20Choice(EmptyBodyKeyword(NextRow, Keywords()), _
        "|CONTINUE|EXIT|RETURN|GOTO|GOSUB|END|NEXT|LOOP|WEND|") <> 0 Then Return 0
    Return -1
End Function

Private Function ContinueElseNativeExit(ByVal ContinueRow As LongInt, ByVal BranchSlot As LongInt, _
    Blocks() As CompilerControlBlock, _
    ByVal TargetSymbol As LongInt, ByRef Facts As ControlContinueNativeFacts, _
    ByRef ExitIdentity As LongInt, ByRef WorkLeft As LongInt) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 Then Return 0
    Dim As String NodeText = Schema27Value(Blocks(BranchSlot).NodeRow, 1)
    Dim As LongInt LinkRow = Schema27Find("K", "node", NodeText, "native-scope-exit")
    If LinkRow < 1 OrElse Schema27Rows(LinkRow).ModuleOrdinal <> Schema27Rows(ContinueRow).ModuleOrdinal Then Return 0
    ExitIdentity = Schema27Number(LinkRow, 4)
    If ExitIdentity < 1 OrElse ExitIdentity > Facts.ExitCount OrElse Facts.ExitRows(ExitIdentity) < 1 OrElse _
       Facts.ExitEndRows(ExitIdentity) < 1 Then Return 0
    Dim As String Payload = Schema27Value(Facts.ExitRows(ExitIdentity), 4)
    Dim As LongInt ProcedureId, OwnerId, ReceiptTarget, Depth, StatementNumber, LogicalLine, SourceStatement
    If ContinueElseInteger(Payload, 0, ProcedureId) = 0 OrElse _
       ContinueElseInteger(Payload, 1, OwnerId) = 0 OrElse _
       ContinueElseInteger(Payload, 2, ReceiptTarget) = 0 OrElse _
       ContinueElseInteger(Payload, 3, Depth) = 0 OrElse _
       ContinueElseInteger(Payload, 4, StatementNumber) = 0 OrElse _
       ContinueElseInteger(Payload, 5, LogicalLine) = 0 OrElse _
       ContinueElseInteger(Payload, 6, SourceStatement) = 0 Then Return 0
    If ProcedureId <> Schema27Number(ContinueRow, 4) OrElse OwnerId < 1 OrElse ReceiptTarget <> TargetSymbol OrElse _
       Depth < 0 OrElse StatementNumber < 0 OrElse LogicalLine < 0 OrElse _
       SourceStatement <> Schema27Number(ContinueRow, 1) Then Return 0
    ' Cleanup remains available in the receipt index for future widening. This
    ' first source slice requires a zero-cleanup exit and never guesses from a name.
    Dim As LongInt CleanupCount
    Dim As String EndPayload = Schema27Value(Facts.ExitEndRows(ExitIdentity), 4)
    If ContinueElseInteger(EndPayload, 0, CleanupCount) = 0 Then Return 0
    Return (CleanupCount = 0)
End Function

Private Function ContinueElseStructuralPrefix(ByVal StartSlot As LongInt, ByVal BranchSlot As LongInt, _
    Blocks() As CompilerControlBlock, ByVal BlockCount As LongInt, ByRef WorkLeft As LongInt) As Integer
    If StartSlot < 1 OrElse StartSlot > BlockCount OrElse BranchSlot < 1 OrElse BranchSlot > BlockCount Then Return 0
    Dim As LongInt Slot = Blocks(StartSlot).NextBlock, Steps, EdgeRow
    Do While Slot > 0 AndAlso Slot <> BranchSlot
        WorkLeft -= 1: Steps += 1
        If WorkLeft < 0 OrElse Steps > BlockCount OrElse Blocks(Slot).PhaseRow <> Blocks(BranchSlot).PhaseRow Then Return 0
        Select Case Blocks(Slot).KindText
        Case "debug", "nop", "scope-begin", "scope-end", "scope-exit"
        Case "label"
            If Blocks(Slot).OwnerRow > 0 Then Return 0
        Case Else
            ' Calls, declarations and control branches before CONTINUE are work,
            ' even when the compiler could not attach a source spelling to them.
            Return 0
        End Select
        EdgeRow = Blocks(Slot).FirstEdge
        Do While EdgeRow > 0
            WorkLeft -= 1
            If WorkLeft < 0 OrElse Schema27Value(EdgeRow, 4) <> "fallthrough" OrElse _
               Schema27Rows(EdgeRow).WorkValue <> Blocks(Slot).NextBlock Then Return 0
            EdgeRow = Schema27Rows(EdgeRow).WorkCount
        Loop
        Slot = Blocks(Slot).NextBlock
    Loop
    Return (Slot = BranchSlot)
End Function

Function CollectContinueElseRestructuring(Bodies() As EmptyControlBody, ByVal BodyCount As LongInt, _
    Blocks() As CompilerControlBlock, ByVal BlockCount As LongInt, _
    Findings() As ControlTransferFinding, ByRef FindingCount As LongInt, _
    Queue() As LongInt, Marks() As LongInt, ByRef Stamp As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As LongInt Starts(), Ends(), Alternatives()
    If IndexControlTransferArms(Bodies(), BodyCount, Blocks(), BlockCount, Starts(), Ends(), Alternatives()) = 0 Then
        FailureText = "ELSE CONTINUE arm ownership is incomplete": Return 0
    End If
    Dim As String Keywords()
    If EmptyBodyKeywordNames(Keywords()) = 0 Then FailureText = "ELSE CONTINUE keyword identities are incomplete": Return 0
    Dim As ControlContinueNativeFacts NativeFacts
    Dim As LongInt ActiveModule, Slot, ElseSlot, SiblingCount, IfBlockRow, ParentBlockRow
    Dim As LongInt ContinueRow, BranchSlot, TargetSlot, TargetSymbol, TargetLoop, ExitIdentity
    For Slot = 1 To BodyCount
        If Bodies(Slot).Kind <> EMPTY_BODY_IF OrElse _
           EmptyBodyKeyword(Bodies(Slot).HeaderRow, Keywords()) <> "IF" Then Continue For
        IfBlockRow = Bodies(Slot).BlockRow
        ParentBlockRow = Schema27Find("BLK", Schema27Value(IfBlockRow, 2))
        If ParentBlockRow < 1 OrElse Schema20Choice(Schema27Value(ParentBlockRow, 5), "|for|do|while|") = 0 Then Continue For
        ElseSlot = 0: SiblingCount = 0
        For Candidate As LongInt = 1 To BodyCount
            If Bodies(Candidate).BlockRow <> IfBlockRow Then Continue For
            If Bodies(Candidate).Kind = EMPTY_BODY_ELSE Then
                ElseSlot = Candidate: SiblingCount += 1
            ElseIf Candidate <> Slot AndAlso Bodies(Candidate).Kind = EMPTY_BODY_IF AndAlso _
               EmptyBodyKeyword(Bodies(Candidate).HeaderRow, Keywords()) = "ELSEIF" Then
                SiblingCount += 10
            End If
        Next Candidate
        If SiblingCount <> 1 OrElse ElseSlot = 0 OrElse Starts(ElseSlot) = 0 OrElse Ends(ElseSlot) = 0 Then Continue For
        If ContinueElseFirstAction(ElseSlot, Bodies(), Keywords(), ContinueRow, WorkLeft) = 0 Then
            If WorkLeft < 0 Then FailureText = "ELSE CONTINUE source-body budget exceeded": Return 0
            Continue For
        End If
        If ContinueElseFollowingWork(IfBlockRow, ParentBlockRow, Keywords()) = 0 Then Continue For
        If ContinueElseTransfer(ContinueRow, Blocks(), BlockCount, BranchSlot, TargetSlot, TargetSymbol, WorkLeft) = 0 Then
            If WorkLeft < 0 Then FailureText = "ELSE CONTINUE transfer budget exceeded": Return 0
            Continue For
        End If
        If ContinueElseLoopForTarget(TargetSlot, Blocks(), BlockCount, TargetLoop, WorkLeft) = 0 Then
            If WorkLeft < 0 Then FailureText = "ELSE CONTINUE target budget exceeded": Return 0
            Continue For
        End If
        If TargetLoop <> ParentBlockRow Then Continue For
        If ContinueElseStructuralPrefix(Starts(ElseSlot), BranchSlot, Blocks(), BlockCount, WorkLeft) = 0 Then
            If WorkLeft < 0 Then FailureText = "ELSE CONTINUE graph budget exceeded": Return 0
            Continue For
        End If
        If ActiveModule <> Schema27Rows(ContinueRow).ModuleOrdinal Then
            ActiveModule = Schema27Rows(ContinueRow).ModuleOrdinal
            If ContinueElseNativeFacts(ActiveModule, NativeFacts, WorkLeft, FailureText) = 0 Then Return 0
        End If
        If ContinueElseNativeExit(ContinueRow, BranchSlot, Blocks(), TargetSymbol, NativeFacts, ExitIdentity, WorkLeft) = 0 Then
            If WorkLeft < 0 Then FailureText = "ELSE CONTINUE cleanup receipt budget exceeded": Return 0
            Continue For
        End If
        Dim As Integer ExistingTerminal
        For ExistingSlot As LongInt = 1 To FindingCount
            If Findings(ExistingSlot).RuleKind = 11 AndAlso Findings(ExistingSlot).HeaderRow = ContinueRow Then
                ExistingTerminal = -1: Exit For
            End If
        Next ExistingSlot
        If ExistingTerminal Then Continue For
        If FindingCount >= UBound(Findings) Then FailureText = "ELSE CONTINUE finding limit exceeded": Return 0
        FindingCount += 1
        Findings(FindingCount).HeaderRow = Bodies(ElseSlot).HeaderRow
        Findings(FindingCount).RuleKind = 12
    Next Slot
    Return -1
End Function

#EndIf
' end of fb_linter_continue_else_rules.bi
