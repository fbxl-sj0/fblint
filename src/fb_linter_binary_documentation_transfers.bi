' Project: fb-linter
' File: fb_linter_binary_documentation_transfers.bi
' Purpose: Select live raw transfers and their binary documentation subjects.
' Responsibilities: Original data types, native call sites and preceding OPENs.
' This file intentionally does NOT certify file format or operation success.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_BINARY_DOCUMENTATION_TRANSFERS_BI
#Define FB_LINTER_BINARY_DOCUMENTATION_TRANSFERS_BI

Private Function BinaryDocumentationNodeComments(ByRef RootPath As String, ByVal NodeId As LongInt, _
    ByRef WorkLeft As LongInt) As String
    Dim As LongInt StatementRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", LTrim(Str(NodeId))), 3))
    Dim As String SitePath
    Dim As Integer SiteLine, SiteColumn
    EmptyBodyReportSite RootPath, StatementRow, SitePath, SiteLine, SiteColumn
    Return BinaryDocumentationComments(SitePath, SiteLine, -1, WorkLeft)
End Function

Private Function BinaryDocumentationFormat(ByRef CommentsText As String) As Integer
    Return (InStr(CommentsText, "FILE FORMAT:") > 0 OrElse InStr(CommentsText, "BINARY FORMAT:") > 0 OrElse _
        InStr(CommentsText, "FORMAT DOCUMENTED") > 0)
End Function

Private Sub BinaryDocumentationTransfers(ByRef RootPath As String, ByRef Context As FileModeContext, _
    Aliases() As LongInt, LiveCalls() As UByte, RawTypes() As UByte, Pending() As UByte, _
    Reachable() As LongInt, UnknownPhases() As UByte, ByRef WorkLeft As LongInt)
    Dim As LongInt RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        If Schema27Value(RowIndex, 1) <> "node" OrElse Schema27Value(RowIndex, 3) <> "expression" OrElse _
           Schema27Value(RowIndex, 5) <> "source-expression" Then RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
        Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
        Dim As LongInt ExpressionId = Schema27Number(RowIndex, 4)
        If NodeId < 1 OrElse ExpressionId < 1 OrElse ExpressionId > UBound(LiveCalls) OrElse LiveCalls(ExpressionId) = 0 OrElse _
           ContractNodes(NodeId).ClassId <> FBLINT_SEMANTIC_NODE_CLASS_CALL OrElse Schema27Number(MemorySemanticPhase(NodeId), 4) <> 1 Then _
            RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
        Dim As LongInt Slot = Schema27Rows(Schema27Find("N", LTrim(Str(NodeId)))).WorkOrdinal
        If Slot < 1 OrElse UnknownPhases(Context.Flow.Blocks(Slot).PhaseRow) OrElse Reachable(Slot) = 0 Then _
            RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
        Dim As LongInt InputRow = Schema27Find("E", Schema27Value(Schema27Find("K", "expression", LTrim(Str(ExpressionId)), "file-transfer-operand"), 4))
        Dim As LongInt DataTypeId = Schema27Number(InputRow, 12)
        Dim As LongInt TypeId = ContractResolveSymbol(Schema27Number(InputRow, 14), Aliases(), WorkLeft)
        Dim As String CommentsText = BinaryDocumentationNodeComments(RootPath, NodeId, WorkLeft)
        If (DataTypeId And &H1FF) = 20 AndAlso TypeId > 0 Then
            BinaryLayoutMarkRaw TypeId, RawTypes(), WorkLeft
            Dim As String TypeComments = BinaryDocumentationTypeComments(TypeId, WorkLeft)
            If BinaryDocumentationLayout(CommentsText) = 0 AndAlso BinaryDocumentationLayout(TypeComments) = 0 Then Pending(ExpressionId) Or= 1
            Dim As ULongInt DocumentedBytes
            If ContractSymbols(TypeId).ElementBytes > 0 AndAlso BinaryDocumentationSize(CommentsText, DocumentedBytes) Then
                If DocumentedBytes <> CULngInt(ContractSymbols(TypeId).ElementBytes) Then Pending(ExpressionId) Or= 2
            End If
        End If
        Dim As LongInt OwnerId
        Dim As String UnitKey = FileModeUnit(Context, MemorySizeArgument(NodeId, 0, WorkLeft), OwnerId, WorkLeft)
        If Len(UnitKey) AndAlso Context.Flow.Escapes(OwnerId) = 0 AndAlso FileModeCurrentEffects(Slot, NodeId, OwnerId, Context, WorkLeft) = 0 Then
            Dim As LongInt OpenId = FileModePreviousOpen(Slot, UnitKey, OwnerId, Context, WorkLeft)
            If OpenId > 0 Then
                Dim As String RuntimeText = FileCallRuntime(OpenId)
                Dim As ULongInt ModeValue, AccessValue
                Dim As Integer Ordinal
                If FileCallModes(OpenId, RuntimeText, ModeValue, AccessValue, Ordinal, WorkLeft) AndAlso ModeValue = 0 AndAlso Context.Flow.Pending(OpenId) = 0 Then
                    Context.Flow.Pending(OpenId) = 1
                    Dim As String OpenComments = BinaryDocumentationNodeComments(RootPath, OpenId, WorkLeft)
                    If BinaryDocumentationFormat(CommentsText) = 0 AndAlso BinaryDocumentationFormat(OpenComments) = 0 Then Pending(ExpressionId) Or= 4
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
End Sub

#EndIf
' end of fb_linter_binary_documentation_transfers.bi
