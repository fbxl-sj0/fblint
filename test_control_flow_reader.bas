' Project: fb-linter regression tests
' File: test_control_flow_reader.bas
' Purpose: Exercise numeric wire reads, compiler graph indexing and reachability.
' Responsibilities: Field parity, real CFG receipts and repeated index ownership.
' This file intentionally does NOT replace the production graph implementation.
#Lang "fb"
Sub TraceLog(ByRef MessageText As String)
    If Command(2) = "graph-profile" Then Print MessageText
End Sub
#Include Once "test_fixture_symbol_classes.bi"
#Include Once "test_fixture_semantic_timing.bi"
Const FBLINT_MAX_SEMANTIC_SYMBOL_TYPES As LongInt = 250000
Const FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES As LongInt = 1000000
Const FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS As LongInt = 1024
Const FBLINT_SEMANTIC_MAX_INTEGER As LongInt = 4294967295
Const DECIMAL_RADIX As Integer = 10
#Include "src/fb_linter_semantic_wire.bi"
#Include "src/fb_linter_semantic_schema20.bi"
#Include "src/fb_linter_semantic_schema27.bi"
#Include "src/fb_linter_empty_bodies.bi"
#Include "src/fb_linter_control_flow.bi"
#Include "test_assignment_cache_reader.bas"
#Include "test_callback_cache_reader.bas"
#Include "test_semantic_wire_reference.bi"
#Include "test_semantic_reference_previous.bi"

Function ReaderWireFieldsMatch(ByRef CheckedFields As LongInt) As Integer
    CheckedFields = 0
    For RowIndex As Long = 1 To Schema27RowCount
        Dim As String LineText = Schema27LineText(RowIndex)
        Dim As Integer FieldCount = FblintTsvFieldCount(LineText)
        If Schema27TokenFieldCount(RowIndex) <> FieldCount Then Return 0
        For FieldIndex As Integer = 0 To FieldCount - 1
            Dim As String RawField = FblintTsvField(LineText, FieldIndex), ExpectedText, ActualText
            Dim As Integer ExpectedStatus = ReferenceWireDecode(RawField, ExpectedText)
            If Schema27TokenField(RowIndex, FieldIndex, ActualText) <> ExpectedStatus OrElse _
               ActualText <> ExpectedText OrElse Schema27Value(RowIndex, FieldIndex) <> ExpectedText Then
                Print "Wire field differs at row "; RowIndex; " field "; FieldIndex
                Return 0
            End If
            ' The caller owns decoded text even when no decoding was needed.
            ActualText = "caller mutation"
            If Schema27Value(RowIndex, FieldIndex) <> ExpectedText Then Return 0
            CheckedFields += 1
        Next FieldIndex
    Next RowIndex
    Return -1
End Function

Function ReaderReferenceNumber(ByVal RowIndex As Long, ByVal FieldIndex As Integer) As LongInt
    ' Recover fields by the independent TSV scan, without the boundary cache
    ' used by the new numeric path.
    Dim As String TextValue = Schema27UncachedValue(RowIndex, FieldIndex)
    Dim As LongInt Result
    If FblintParseSemanticSignedInteger(TextValue, Result) = 0 Then Return -1
    Return Result
End Function

Function ReaderDecodedNumber(ByVal RowIndex As Long, ByVal FieldIndex As Integer) As LongInt
    ' Preserve the previous cached getter specifically for equal-input timing.
    Dim As String TextValue = Schema27Value(RowIndex, FieldIndex)
    Dim As LongInt Result
    If FblintParseSemanticSignedInteger(TextValue, Result) = 0 Then Return -1
    Return Result
End Function

Function ReaderNumericSpansMatch() As Integer
    Dim As String Fields(0 To 20) = {"0", "+0", "-0", "+4294967295", _
        "-4294967295", "4294967295", "4294967296", "-4294967296", "+", "-", "", _
        "%34%32", "%2B42", "00042", "42x", " 42", "42 ", "1.0", "--1", "+-1", Chr(0)}
    For Index As Integer = 0 To UBound(Fields)
        Dim As String PoolText = "x" + Fields(Index) + "y", DecodedText
        Dim As LongInt Expected, Actual
        Dim As Integer Parsed, Handled
        If FblintSemanticDecodeField(Fields(Index), DecodedText) Then _
            Parsed = FblintParseSemanticSignedInteger(DecodedText, Expected)
        Handled = Schema27ParseIntegerSpan(PoolText, 1, Len(Fields(Index)), Actual)
        If Handled Then
            If Parsed = 0 OrElse Actual <> Expected Then Return 0
        ElseIf Parsed AndAlso InStr(Fields(Index), "%") = 0 Then
            Return 0
        End If
    Next Index
    ' These are accessor bounds, not accepted producer models. No read may
    ' overflow its length check or cross the caller-owned buffer.
    Dim As String PoolText = "42"
    Dim As LongInt Result
    If Schema27ParseIntegerSpan(PoolText, -1, 1, Result) OrElse _
       Schema27ParseIntegerSpan(PoolText, 0, 0, Result) OrElse _
       Schema27ParseIntegerSpan(PoolText, 1, 2, Result) OrElse _
       Schema27ParseIntegerSpan(PoolText, 9223372036854775807LL, 1, Result) Then Return 0
    Return -1
End Function

Function ReaderNumericFieldsMatch(ByRef CheckedFields As LongInt) As Integer
    CheckedFields = 0
    For RowIndex As Long = 1 To Schema27RowCount
        Dim As String LineText = Schema27LineText(RowIndex)
        Dim As Integer FieldCount = FblintTsvFieldCount(LineText)
        If Schema27TokenFieldCount(RowIndex) <> FieldCount Then Return 0
        For FieldIndex As Integer = 0 To FieldCount - 1
            If Schema27Number(RowIndex, FieldIndex) <> ReaderReferenceNumber(RowIndex, FieldIndex) Then
                Print "Numeric field differs at row "; RowIndex; " field "; FieldIndex
                Return 0
            End If
            CheckedFields += 1
        Next FieldIndex
    Next RowIndex
    Return -1
End Function

' Other rule passes own some of the same scratch slots. Compare cache replay
' with the real uncached pass after giving both the same overwritten scratch.
Sub OverwriteReaderScratch()
    For RowIndex As LongInt = 1 To Schema27RowCount
        Schema27Rows(RowIndex).WorkCount = 319
        Schema27Rows(RowIndex).WorkValue = -7
        Schema27Rows(RowIndex).WorkOrdinal = 47
    Next RowIndex
End Sub

Function ReaderBlocksMatch(ByRef LeftBlock As CompilerControlBlock, _
    ByRef RightBlock As CompilerControlBlock) As Integer
    Return (LeftBlock.RowIndex = RightBlock.RowIndex AndAlso _
        LeftBlock.NodeRow = RightBlock.NodeRow AndAlso LeftBlock.PhaseRow = RightBlock.PhaseRow AndAlso _
        LeftBlock.OwnerRow = RightBlock.OwnerRow AndAlso LeftBlock.NextBlock = RightBlock.NextBlock AndAlso _
        LeftBlock.FirstEdge = RightBlock.FirstEdge AndAlso LeftBlock.EdgeCount = RightBlock.EdgeCount AndAlso _
        LeftBlock.CaseCount = RightBlock.CaseCount AndAlso LeftBlock.LastCaseValue = RightBlock.LastCaseValue AndAlso _
        LeftBlock.EmbeddedTable = RightBlock.EmbeddedTable AndAlso LeftBlock.EmbeddedBound = RightBlock.EmbeddedBound AndAlso _
        LeftBlock.EmbeddedJump = RightBlock.EmbeddedJump AndAlso LeftBlock.EmbeddedFlows = RightBlock.EmbeddedFlows AndAlso _
        LeftBlock.TableDefault = RightBlock.TableDefault AndAlso LeftBlock.TerminalTarget = RightBlock.TerminalTarget AndAlso _
        LeftBlock.TailBranchRow = RightBlock.TailBranchRow AndAlso LeftBlock.HasOpaqueFlow = RightBlock.HasOpaqueFlow AndAlso _
        LeftBlock.HasEmbeddedAssembly = RightBlock.HasEmbeddedAssembly AndAlso LeftBlock.Terminates = RightBlock.Terminates AndAlso _
        LeftBlock.KindText = RightBlock.KindText AndAlso LeftBlock.BranchText = RightBlock.BranchText)
End Function



Function ReaderReferenceRowsMatch(ByRef CheckedRows As LongInt) As Integer
    Dim As UByte SelectedRows()
    Dim As LongInt SelectedCount
    If Schema27ReferenceRows(SelectedRows(), SelectedCount) = 0 Then Return 0
    CheckedRows = 0
    For RowIndex As Long = 1 To Schema27RowCount
        Dim As String RawText = Schema27LineText(RowIndex), TagText
        If ReferenceWireDecode(FblintTsvField(RawText, 0), TagText) = 0 Then Return 0
        Dim As Integer Wanted
        ' Independent decoded-tag oracle; do not use the production tag list.
        Select Case TagText
        Case "DCL", "MD", "NT", "K", "H", "ASM", "USE", "ORIG", "OWN", _
             "MR", "ST", "BLK", "DI", "PPT", "ACC", "LOC", "COM", "EX": Wanted = 1
        End Select
        If SelectedRows(RowIndex) <> Wanted Then Return 0
        CheckedRows += Wanted
    Next RowIndex
    Return (CheckedRows = SelectedCount)
End Function

Sub ReaderReferenceMustRefuse(ByRef CaseText As String, ByRef CaseCount As Integer)
    Dim As UByte SelectedRows()
    Dim As LongInt SelectedCount
    If Schema27ReferenceRows(SelectedRows(), SelectedCount) <> 0 Then
        Print "Reference chain accepted "; CaseText
        End 1
    End If
    CaseCount += 1
End Sub

Function ReaderReferenceChainControls() As Integer
    Dim As Integer TagIndex = Schema27Tag("NT"), Cases
    Dim As Long Head = Schema27TagHeads(TagIndex), Tail = Schema27TagTails(TagIndex)
    Dim As Long Count = Schema27TagCounts(TagIndex)
    If Head < 1 OrElse Count < 2 Then Return 0
    Dim As Long NextRow = Schema27Rows(Head).NextTag
    Dim As String KeyText = Schema27Rows(Head).KeyText
    Schema27TagHeads(TagIndex) = -1
    ReaderReferenceMustRefuse "negative head", Cases
    Schema27TagHeads(TagIndex) = Schema27RowCount + 1
    ReaderReferenceMustRefuse "out-of-range head", Cases
    Schema27TagHeads(TagIndex) = Head
    Schema27Rows(Head).NextTag = -1
    ReaderReferenceMustRefuse "negative link", Cases
    Schema27Rows(Head).NextTag = Schema27RowCount + 1
    ReaderReferenceMustRefuse "out-of-range link", Cases
    Schema27Rows(Head).NextTag = Head
    ReaderReferenceMustRefuse "cycle", Cases
    Schema27Rows(Head).NextTag = 0
    ReaderReferenceMustRefuse "truncated chain", Cases
    Schema27Rows(Head).NextTag = NextRow
    Schema27TagCounts(TagIndex) = -1
    ReaderReferenceMustRefuse "negative count", Cases
    Schema27TagCounts(TagIndex) = Count + 1
    ReaderReferenceMustRefuse "count mismatch", Cases
    Schema27TagCounts(TagIndex) = Count
    Schema27TagTails(TagIndex) = 0
    ReaderReferenceMustRefuse "tail mismatch", Cases
    Schema27TagTails(TagIndex) = Tail
    Schema27Rows(Head).KeyText = "N:" + KeyText
    ReaderReferenceMustRefuse "wrong key tag", Cases
    Schema27Rows(Head).KeyText = KeyText
    Schema27TagHeads(TagIndex) = Schema27First("K")
    ReaderReferenceMustRefuse "cross-linked handled tag", Cases
    Schema27TagHeads(TagIndex) = Schema27First("N")
    ReaderReferenceMustRefuse "cross-linked ignored tag", Cases
    Schema27TagHeads(TagIndex) = Head
    Dim As Long SavedRows = Schema27RowCount
    Schema27RowCount = SCHEMA27_ROW_LIMIT + 1
    ReaderReferenceMustRefuse "row budget", Cases
    Schema27RowCount = SavedRows
    Dim As LongInt CheckedRows
    If ReaderReferenceRowsMatch(CheckedRows) = 0 Then Return 0
    Print "Reference chain controls:"; Cases
    Return -1
End Function

Dim As String LatestTypes(), FailureText
Dim As String ModelPath = Command(1)
Dim As String ModeText = Command(2)
Dim As LongInt CanonicalIds(), BlockCount, WorkLeft, RepeatedCount
Dim As CompilerControlBlock Blocks(), Repeated()
Dim As Double ValidationStartedAt = Timer
If FblintValidateSchema27Metadata(ModelPath, LatestTypes(), CanonicalIds()) = 0 Then End 2
If ModeText = "reference-map" Then
    Dim As LongInt CheckedRows
    If ReaderReferenceRowsMatch(CheckedRows) = 0 OrElse ReaderReferenceChainControls() = 0 Then End 1
    Dim As Double StartedAt = Timer
    If PreviousSchema27ValidateReferences() = 0 Then End 1
    Dim As Double PreviousSeconds = Timer - StartedAt
    If PreviousSeconds < 0 Then PreviousSeconds += 86400
    StartedAt = Timer
    If Schema27ValidateReferences() = 0 Then End 1
    Dim As Double CurrentSeconds = Timer - StartedAt
    If CurrentSeconds < 0 Then CurrentSeconds += 86400
    Print "Reference rows match:"; CheckedRows; " of "; Schema27RowCount
    Print "Reference previous seconds="; PreviousSeconds; " current seconds="; CurrentSeconds
    Print "Sparse reference tags: ASM="; Schema27Count("ASM"); " DI="; Schema27Count("DI"); " PPT="; Schema27Count("PPT")
    End 0
End If
If ModeText = "wire-parity" Then
    Dim As LongInt CheckedFields
    If ReaderWireFieldsMatch(CheckedFields) = 0 Then End 1
    Print "Cached wire fields match the previous independent decoder:"; CheckedFields
    Schema27FieldCacheBudget = 0
    If ReaderWireFieldsMatch(CheckedFields) = 0 Then End 1
    Print "Uncached wire fields match the previous independent decoder:"; CheckedFields
    End 0
End If
If ModeText = "assignment-cache" OrElse ModeText = "assignment-cache-replace" Then _
    RunAssignmentCacheReader ModelPath, ModeText
If ModeText = "callback-cache" OrElse ModeText = "callback-cache-replace" OrElse _
    ModeText = "callback-cache-profile" Then RunCallbackCacheReader ModelPath, ModeText
If ModeText = "number-profile" Then
    Dim As Double ValidationSeconds = Timer - ValidationStartedAt
    If ValidationSeconds < 0 Then ValidationSeconds += 86400.0 ' Timer wraps at midnight.
    If ReaderNumericSpansMatch() = 0 Then Print "Numeric span controls differ.": End 1
    Dim As LongInt CheckedFields
    If ReaderNumericFieldsMatch(CheckedFields) = 0 Then End 1
    Print "Cached numeric fields match:"; CheckedFields
    Dim As Long SampleRow = Schema27First("ST")
    If SampleRow < 1 Then End 1
    Dim As LongInt ReferenceSum, DirectSum
    Dim As Double StartedAt = Timer
    ' Both timing loops read the same genuine cached field through the public
    ' getter and its previous decoded path. The parity reference above remains
    ' independent of the shared boundaries. Keep timing to 200,000 reads.
    For PassIndex As Long = 1 To 200000
        ReferenceSum += ReaderDecodedNumber(SampleRow, 1)
    Next PassIndex
    Dim As Double ReferenceSeconds = Timer - StartedAt
    If ReferenceSeconds < 0 Then ReferenceSeconds += 86400.0
    StartedAt = Timer
    For PassIndex As Long = 1 To 200000
        DirectSum += Schema27Number(SampleRow, 1)
    Next PassIndex
    Dim As Double DirectSeconds = Timer - StartedAt
    If DirectSeconds < 0 Then DirectSeconds += 86400.0
    If DirectSum <> ReferenceSum Then End 1
    Print "Numeric read seconds: decoded="; ReferenceSeconds; " direct="; DirectSeconds
    Print "Cold metadata validation seconds="; ValidationSeconds
    Schema27FieldCacheBudget = 0
    If ReaderNumericFieldsMatch(CheckedFields) = 0 Then End 1
    Print "Uncached numeric fields match:"; CheckedFields
    End 0
End If
If ModeText = "graph-profile" Then
    ' Trace the first real validation, with its original scratch and indexes.
    Print "Cold graph validation accepted."
    End 0
End If
If ModeText = "expression-coverage" Then
    Dim As LongInt CompleteStatements, StatementRow = Schema27First("ST")
    Do While StatementRow > 0
        If Schema27ParsedExpressionInputs(StatementRow) Then CompleteStatements += 1
        StatementRow = Schema27Rows(StatementRow).NextTag
    Loop
    Print "Complete expression input statements:"; CompleteStatements
    End 0
End If
Select Case ModeText
Case "node-budget": Schema27TagCounts(Schema27Tag("N")) = CONTROL_FLOW_NODE_LIMIT + 1
Case "block-budget": Schema27TagCounts(Schema27Tag("CB")) = CONTROL_FLOW_NODE_LIMIT + 1
Case "edge-budget": Schema27TagCounts(Schema27Tag("CE")) = CONTROL_FLOW_NODE_LIMIT * 4 + 1
Case "pair-budget": Schema27TagCounts(Schema27Tag("J")) = CONTROL_FLOW_NODE_LIMIT + 1
Case "relation-budget": Schema27TagCounts(Schema27Tag("H")) = CONTROL_FLOW_NODE_LIMIT * 4 + 1
End Select
If Len(ModeText) > 0 Then
    If IndexCompilerControlFlow(Blocks(), BlockCount, WorkLeft, FailureText) <> 0 OrElse _
       FailureText <> "compiler control-flow budget exceeded" Then End 1
    Print "Control-flow budget rejected before traversal."
    End 0
End If
Dim As EmptyControlBody Bodies()
Dim As LongInt BodyCount
If CollectEmptyControlBodies(Bodies(), BodyCount, FailureText) = 0 Then Print FailureText: End 1
Dim As LongInt SentinelRow = Schema27First("BLK")
If SentinelRow = 0 OrElse Schema27AddAlias(SentinelRow, "control-reader-sentinel") = 0 Then End 1
ControlFlowCacheBudget = 0
OverwriteReaderScratch
If IndexCompilerControlFlow(Blocks(), BlockCount, WorkLeft, FailureText) = 0 Then
    Print FailureText
    End 1
End If
Dim As LongInt ColdWorkLeft = WorkLeft
Dim As Long SavedScratch()
ReDim SavedScratch(1 To Schema27RowCount, 0 To 2)
For RowIndex As LongInt = 1 To Schema27RowCount
    SavedScratch(RowIndex, 0) = Schema27Rows(RowIndex).WorkCount
    SavedScratch(RowIndex, 1) = Schema27Rows(RowIndex).WorkValue
    SavedScratch(RowIndex, 2) = Schema27Rows(RowIndex).WorkOrdinal
Next RowIndex
ControlFlowCacheBudget = CONTROL_FLOW_CACHE_BYTES
If IndexCompilerControlFlow(Repeated(), RepeatedCount, WorkLeft, FailureText) = 0 Then End 1
If ControlFlowCacheOwner <> Schema27IndexNonce OrElse ControlFlowCacheBuilds <> 1 Then End 1
' Managed block strings belong to the caller. Mutating them must not poison
' the saved index; replay also preserves fields the original pass did not own.
If RepeatedCount > 0 Then Repeated(1).KindText = "caller mutation": Repeated(1).BranchText = "caller mutation"
OverwriteReaderScratch
WorkLeft = 0
If IndexCompilerControlFlow(Repeated(), RepeatedCount, WorkLeft, FailureText) = 0 Then End 1
If ControlFlowCacheHits <> 1 OrElse WorkLeft <> ColdWorkLeft Then End 1
If RepeatedCount <> BlockCount OrElse Schema27Alias("control-reader-sentinel") <> SentinelRow Then End 1
For Slot As LongInt = 1 To BlockCount
    If ReaderBlocksMatch(Blocks(Slot), Repeated(Slot)) = 0 Then End 1
Next Slot
For RowIndex As LongInt = 1 To Schema27RowCount
    If Schema27Rows(RowIndex).WorkCount <> SavedScratch(RowIndex, 0) OrElse _
       Schema27Rows(RowIndex).WorkValue <> SavedScratch(RowIndex, 1) OrElse _
       Schema27Rows(RowIndex).WorkOrdinal <> SavedScratch(RowIndex, 2) Then
        Print "Cache scratch differs at row "; RowIndex
        End 1
    End If
Next RowIndex
' A budget refusal is checked before a hit. A tiny cache budget must fall
' back to the full pass without rejecting a valid model.
Schema27TagCounts(Schema27Tag("N")) += CONTROL_FLOW_NODE_LIMIT + 1
If IndexCompilerControlFlow(Repeated(), RepeatedCount, WorkLeft, FailureText) <> 0 OrElse _
   FailureText <> "compiler control-flow budget exceeded" Then End 1
Schema27TagCounts(Schema27Tag("N")) -= CONTROL_FLOW_NODE_LIMIT + 1
ControlFlowCacheBudget = 1
If IndexCompilerControlFlow(Repeated(), RepeatedCount, WorkLeft, FailureText) = 0 OrElse _
   ControlFlowCacheOwner <> 0 OrElse RepeatedCount <> BlockCount OrElse WorkLeft <> ColdWorkLeft Then End 1
ControlFlowCacheBudget = CONTROL_FLOW_CACHE_BYTES
If IndexCompilerControlFlow(Repeated(), RepeatedCount, WorkLeft, FailureText) = 0 Then End 1
Dim As LongInt PreviousNonce = Schema27IndexNonce
If FblintValidateSchema27Metadata(ModelPath, LatestTypes(), CanonicalIds()) = 0 Then End 2
If Schema27IndexNonce = PreviousNonce Then End 1
If IndexCompilerControlFlow(Repeated(), RepeatedCount, WorkLeft, FailureText) = 0 OrElse _
   ControlFlowCacheBuilds <> 3 OrElse ControlFlowCacheHits <> 1 OrElse WorkLeft <> ColdWorkLeft Then End 1
Print "Compiler graph indexed:"; BlockCount; " blocks"
Dim As LongInt Queue(), Marks(), StartSlot, EndSlot, ScopeIdentity, Queries
ReDim Queue(0 To BlockCount)
ReDim Marks(0 To BlockCount)
For Slot As LongInt = 1 To BlockCount
    If Blocks(Slot).KindText <> "scope-begin" Then Continue For
    ScopeIdentity = Schema27Number(Blocks(Slot).NodeRow, 9)
    For ClosingSlot As LongInt = Slot + 1 To BlockCount
        If Blocks(ClosingSlot).PhaseRow <> Blocks(Slot).PhaseRow Then Exit For
        If Blocks(ClosingSlot).KindText <> "scope-end" OrElse _
           Schema27Number(Blocks(ClosingSlot).NodeRow, 9) <> ScopeIdentity Then Continue For
        Queries += 1
        Print "SCOPE|"; Schema27Number(Blocks(Slot).OwnerRow, 13); "|"; _
            CompilerControlReaches(Blocks(), Slot, ClosingSlot, Queue(), Marks(), Queries, WorkLeft)
        Exit For
    Next ClosingSlot
Next Slot
Print "Compiler graph queries:"; Queries
If Queries = 0 Then End 1
If CompilerControlReaches(Blocks(), 0, 1, Queue(), Marks(), Queries + 1, WorkLeft) <> -1 OrElse _
   CompilerControlReaches(Blocks(), BlockCount + 1, 1, Queue(), Marks(), Queries + 2, WorkLeft) <> -1 Then End 1
WorkLeft = 0
If CompilerControlReaches(Blocks(), 1, 1, Queue(), Marks(), Queries + 3, WorkLeft) <> -1 Then End 1
Print "Cache replay matched the uncached graph and scratch; replacement and budgets held."
End 0
' end of test_control_flow_reader.bas
