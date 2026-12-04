' Project: fb-linter declaration ordering
' File: fb_linter_declaration_order_inputs.bi
' Purpose: Close the compiler's accepted declaration journal before ordering it.
' Responsibilities: Native receipts, lexical containers and fresh physical sites.
' This file intentionally does NOT parse declarations or infer ABI layout order.
#Ifndef FB_LINTER_DECLARATION_ORDER_INPUTS_BI
#Define FB_LINTER_DECLARATION_ORDER_INPUTS_BI

Const DECLARATION_ORDER_LIMIT As LongInt = 100000
Const DECLARATION_ORDER_WORK As LongInt = 134217728
Const DECLARATION_ORDER_SCRATCH As LongInt = 64ll * 1024 * 1024

Type DeclarationOrderInput
    Site As FormalSpanFinding
    SourceId As LongInt
    ScopeId As LongInt
    FirstByte As LongInt
    AcceptedOrdinal As LongInt
    KindText As String
    NameText As String
    IsBarrier As Integer
End Type

' A top-level declaration can be inside nested namespaces or an EXTERN block.
' Procedure bodies, local SCOPEs and layout-bearing type/union/enum containers
' have different ordering and visibility contracts and are not module items.
Private Function DeclarationOrderScope(ByVal StatementRow As LongInt, ByRef ScopeId As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If StatementRow = 0 Then Return 0
    ScopeId = Schema27Number(StatementRow, 3)
    Dim As LongInt CurrentId = ScopeId, Depth
    Do While CurrentId > 0
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > 256 Then FailureText = "declaration ordering lexical depth exceeded": Return 0
        Dim As LongInt RowIndex = Schema27Find("BLK", LTrim(Str(CurrentId)))
        If RowIndex = 0 Then FailureText = "declaration ordering container is unavailable": Return 0
        Dim As String KindText = Schema27Value(RowIndex, 5)
        If KindText <> "namespace" AndAlso KindText <> "extern" Then Return 0
        CurrentId = Schema27Number(RowIndex, 2)
    Loop
    Return -1
End Function

Private Function DeclarationOrderSite(ByVal LocationRow As LongInt, ByRef Item As DeclarationOrderInput, _
    SourceBytes() As String, VerifiedFiles() As LongInt, ByVal FileCount As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As KeywordContinuationCursor Cursor
    If KeywordContinuationLocation(LocationRow, Cursor, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then
        If Len(FailureText) = 0 Then FailureText = "declaration ordering physical origin unavailable"
        Return 0
    End If
    Dim As LongInt LastByte = Schema27Number(LocationRow, 10)
    If LastByte <= Cursor.Offset OrElse LastByte > Cursor.Limit OrElse _
       Cursor.LineNumber > CONSTRUCT_METRIC_POSITION_LIMIT OrElse Cursor.ColumnNumber >= CONSTRUCT_METRIC_POSITION_LIMIT Then
        FailureText = "declaration ordering physical range invalid": Return 0
    End If
    Item.SourceId = Schema27Number(Cursor.SourceRow, 1): Item.FirstByte = Cursor.Offset
    Item.Site.Path = Schema27Value(Cursor.FileRow, 2)
    Item.Site.LineNumber = Cursor.LineNumber: Item.Site.ColumnNumber = Cursor.ColumnNumber + 1
    Cursor.Limit = LastByte
    Do While Cursor.Offset < Cursor.Limit
        If KeywordContinuationAdvance(SourceBytes(Cursor.FileSlot), Cursor, WorkLeft, FailureText) = 0 Then Return 0
    Loop
    If Cursor.LineNumber <> Schema27Number(LocationRow, 7) OrElse Cursor.ColumnNumber <> Schema27Number(LocationRow, 8) Then
        FailureText = "declaration ordering bytes disagree with physical coordinates": Return 0
    End If
    Return -1
End Function

Private Function DeclarationOrderCollect(Inputs() As DeclarationOrderInput, ByRef InputCount As LongInt, _
    SourceBytes() As String, VerifiedFiles() As LongInt, ByVal FileCount As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ' Independent header closure prevents an edited journal/count pair from
    ' hiding a procedure occurrence while leaving its other native receipts.
    Dim As ProcedureAbiInput Headers()
    Dim As CallbackConventionInput Callbacks()
    Dim As LongInt HeaderCount, CallbackCount
    If IndexProcedureCallbacks(Headers(), HeaderCount, Callbacks(), CallbackCount) = 0 Then
        FailureText = "declaration ordering procedure closure incomplete": Return 0
    End If
    Erase Headers: Erase Callbacks
    Dim As LongInt BindingRows(), BindingCount = Schema27Count("B"), BindingOrdinal
    ReDim BindingRows(0 To BindingCount)
    Dim As UByte SeenRows()
    ReDim SeenRows(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("B")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        BindingOrdinal += 1: BindingRows(BindingOrdinal) = RowIndex
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ReDim Inputs(0 To 31): InputCount = 0
    Dim As LongInt TotalEvents, TotalCounts, OrdinalBase, InputBytes
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As LongInt CountRow, CountValue, OwnerId
        RowIndex = Schema27First("K")
        Do While RowIndex > 0
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            If Schema27Rows(RowIndex).ModuleOrdinal = ModuleOrdinal AndAlso _
               Schema27Value(RowIndex, 3) = "accepted-source-declaration-count:" + LTrim(Str(ModuleOrdinal)) Then
                If CountRow Then FailureText = "declaration ordering count is repeated": Return 0
                CountRow = RowIndex
            End If
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
        If CountRow = 0 OrElse FblintParseSemanticInteger(Schema27Value(CountRow, 4), CountValue) = 0 OrElse _
           CountValue < 0 OrElse CountValue > DECLARATION_ORDER_LIMIT - TotalCounts Then
            FailureText = "declaration ordering module closure unavailable": Return 0
        End If
        OwnerId = Schema27Number(CountRow, 2)
        If Schema27Value(CountRow, 1) <> "symbol" OrElse Schema27Number(Schema27Find("S", LTrim(Str(OwnerId))), 3) <> 8 OrElse _
           ContractSymbols(OwnerId).OwnerId <> 0 Then
            FailureText = "declaration ordering module owner invalid": Return 0
        End If
        SeenRows(CountRow) = 1
        TotalCounts += CountValue
        For Ordinal As LongInt = 1 To CountValue
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            RowIndex = Schema27Find("K", "symbol", LTrim(Str(OwnerId)), "accepted-source-declaration:" + LTrim(Str(Ordinal)))
            If RowIndex = 0 OrElse Schema27Rows(RowIndex).ModuleOrdinal <> ModuleOrdinal Then
                FailureText = "declaration ordering accepted ordinal missing": Return 0
            End If
            Dim As String Payload = Schema27Value(RowIndex, 4), RouteText = FblintTsvField(Payload, 0)
            Dim As LongInt Numbers(1 To 7)
            If FblintTsvFieldCount(Payload) <> 8 Then FailureText = "declaration ordering accepted event malformed": Return 0
            For FieldSlot As Integer = 1 To 7
                If FblintParseSemanticInteger(FblintTsvField(Payload, FieldSlot), Numbers(FieldSlot)) = 0 OrElse Numbers(FieldSlot) < 0 Then
                    FailureText = "declaration ordering accepted identity invalid": Return 0
                End If
            Next FieldSlot
            Dim As LongInt ReceiptId = Numbers(1), SymbolId = Numbers(2), SymbolRow = Schema27Find("S", LTrim(Str(SymbolId)))
            Dim As LongInt StatementRow = Schema27Find("ST", LTrim(Str(Numbers(5)))), SourceId = Numbers(6)
            Dim As LongInt SourceRow = Schema27Find("SRC", LTrim(Str(SourceId))), ContextRow = Schema27Find("CTX", LTrim(Str(Numbers(7))))
            If ReceiptId = 0 OrElse SymbolRow = 0 OrElse SourceRow = 0 OrElse ContextRow = 0 OrElse _
               Schema27Number(SymbolRow, 3) <> Numbers(3) OrElse Schema27Rows(SymbolRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Rows(SourceRow).ModuleOrdinal <> ModuleOrdinal OrElse Schema27Rows(ContextRow).ModuleOrdinal <> ModuleOrdinal Then
                FailureText = "declaration ordering accepted ownership invalid": Return 0
            End If
            If Numbers(5) > 0 Then
                If StatementRow = 0 OrElse Schema27Rows(StatementRow).ModuleOrdinal <> ModuleOrdinal Then
                    FailureText = "declaration ordering statement context contradicts event": Return 0
                End If
            End If
            Dim As LongInt ReceiptRow, LocationRow, MacroId
            Dim As String KindText, NameText
            Select Case RouteText
            Case "binding"
                If ReceiptId > BindingCount Then FailureText = "declaration ordering binding unavailable": Return 0
                ReceiptRow = BindingRows(ReceiptId)
                If Schema27Value(ReceiptRow, 2) <> "declaration" OrElse Schema27Number(ReceiptRow, 1) <> SymbolId Then
                    FailureText = "declaration ordering binding contradicts event": Return 0
                End If
                LocationRow = Schema27Find("LOC", "binding", LTrim(Str(ReceiptId)), "range")
                MacroId = Schema27Number(Schema27Find("MR", "binding", LTrim(Str(ReceiptId)), "name"), 3)
                Select Case Numbers(3)
                Case 1: KindText = "variable"
                Case 2: KindText = "constant"
                Case 8: KindText = "namespace"
                Case 9: KindText = "enum"
                Case 10: KindText = "type"
                Case 13: KindText = "type-alias"
                End Select
                If Len(KindText) Then PolicyCanonicalName SymbolId, NameText
            Case "declaration"
                ReceiptRow = Schema27Find("DCL", LTrim(Str(ReceiptId)))
                If Schema27Number(ReceiptRow, 2) <> SymbolId Then FailureText = "declaration ordering declaration contradicts event": Return 0
                LocationRow = Schema27Find("LOC", "declaration", LTrim(Str(ReceiptId)), "range")
                MacroId = Schema27Number(Schema27Find("MR", "declaration", LTrim(Str(ReceiptId)), "name"), 3)
                If Left(Schema27Value(ReceiptRow, 3), 10) = "procedure-" Then
                    If Numbers(3) <> 3 Then FailureText = "declaration ordering procedure class invalid": Return 0
                    KindText = IIf(Schema27Value(ReceiptRow, 3) = "procedure-prototype", "prototype", "procedure")
                    NameText = UCase(Schema27Value(ReceiptRow, 4))
                    If KindText = "procedure" Then
                        Select Case ContractSymbols(SymbolId).ProcedureKind
                        Case "constructor", "destructor": KindText = ContractSymbols(SymbolId).ProcedureKind: NameText = ""
                        Case "operator": KindText = "operator": NameText = ""
                        End Select
                    End If
                End If
            Case "macro-point"
                ReceiptRow = Schema27Find("MR", "symbol", LTrim(Str(SymbolId)), "declaration-" + LTrim(Str(ReceiptId)))
                If Schema27Number(ReceiptRow, 3) <> ReceiptId OrElse Schema27Find("MI", LTrim(Str(ReceiptId))) = 0 Then
                    FailureText = "declaration ordering expansion contradicts event": Return 0
                End If
                MacroId = ReceiptId
                Select Case Numbers(3)
                Case 1, 2, 3, 8, 9, 10, 13: KindText = "generated"
                End Select
            Case Else
                FailureText = "declaration ordering route unknown": Return 0
            End Select
            If ReceiptRow = 0 OrElse Schema27Rows(ReceiptRow).ModuleOrdinal <> ModuleOrdinal Then
                FailureText = "declaration ordering receipt unavailable": Return 0
            End If
            If RouteText = "binding" OrElse RouteText = "declaration" Then
                ' A type is accepted after parsing its body. Its acceptance
                ' counter/configuration can therefore differ from the opening
                ' statement. OWN and ORIG are the exact receipt relationships;
                ' acceptance timing must not be mistaken for lexical position.
                Dim As LongInt OwnRow = Schema27Find("OWN", RouteText, LTrim(Str(ReceiptId)))
                Dim As LongInt OriginRow = Schema27Find("ORIG", RouteText, LTrim(Str(ReceiptId)))
                If (OwnRow > 0 OrElse Numbers(5) > 0) AndAlso Schema27Number(OwnRow, 3) <> Numbers(5) Then
                    FailureText = "declaration ordering receipt statement contradicts event": Return 0
                End If
                If OriginRow = 0 OrElse Schema27Number(OriginRow, 3) <> SourceId Then
                    FailureText = "declaration ordering receipt source contradicts event": Return 0
                End If
            End If
            If SeenRows(ReceiptRow) AndAlso RouteText <> "macro-point" Then
                FailureText = "declaration ordering receipt repeated": Return 0
            End If
            SeenRows(ReceiptRow) = 1
            Dim As LongInt ScopeId
            If Len(KindText) = 0 OrElse DeclarationOrderScope(StatementRow, ScopeId, WorkLeft, FailureText) = 0 Then
                If Len(FailureText) Then Return 0
                Continue For
            End If
            Dim As DeclarationOrderInput Item
            Item.ScopeId = ScopeId: Item.KindText = KindText: Item.NameText = NameText
            Item.AcceptedOrdinal = OrdinalBase + Ordinal
            If MacroId > 0 Then
                Dim As String AnchorText
                If DeniedApiMacroSite(MacroId, LocationRow, AnchorText, WorkLeft, FailureText) = 0 Then Return 0
                Item.IsBarrier = -1
            End If
            If DeclarationOrderSite(LocationRow, Item, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Return 0
            If Schema27Rows(Schema27Find("SRC", LTrim(Str(Item.SourceId)))).ModuleOrdinal <> ModuleOrdinal Then
                FailureText = "declaration ordering physical source crosses modules": Return 0
            End If
            If RouteText = "binding" AndAlso Item.IsBarrier = 0 Then
                Dim As FormalSpanFinding OneSite(0 To 0)
                OneSite(0).NameText = NameText
                If DeniedNameAtLocation(LocationRow, 0, OneSite(), SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Return 0
            End If
            ' Account for copied path/name bytes and dynamic-array growth.
            ' Long generated paths must not multiply into unbounded storage.
            InputBytes += 512 + Len(Item.Site.Path) + Len(Item.NameText) + Len(Item.KindText)
            If InputBytes > DECLARATION_ORDER_SCRATCH Then FailureText = "declaration ordering record memory limit exceeded": Return 0
            If InputCount > UBound(Inputs) Then ReDim Preserve Inputs(0 To (UBound(Inputs) + 1) * 2 - 1)
            Inputs(InputCount) = Item: InputCount += 1
        Next Ordinal
        OrdinalBase += CountValue
    Next ModuleOrdinal
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Left(Schema27Value(RowIndex, 3), Len("accepted-source-declaration:")) = "accepted-source-declaration:" Then TotalEvents += 1
        If Left(Schema27Value(RowIndex, 3), Len("accepted-source-declaration-count:")) = "accepted-source-declaration-count:" AndAlso _
           SeenRows(RowIndex) = 0 Then FailureText = "declaration ordering orphan module count": Return 0
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If TotalEvents <> TotalCounts Then FailureText = "declaration ordering event closure incomplete": Return 0
    ' Close against independent native declaration routes, including quiet
    ' locals and formals. Reducing a count cannot silently drop their events.
    RowIndex = Schema27First("B")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 2) = "declaration" AndAlso SeenRows(RowIndex) = 0 Then FailureText = "declaration ordering binding omitted": Return 0
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("DCL")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If SeenRows(RowIndex) = 0 Then FailureText = "declaration ordering declaration omitted": Return 0
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("MR")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String RoleText = Schema27Value(RowIndex, 4)
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(RoleText, 12) = "declaration-" Then
            ' Other native roles include declaration-type-input:<group>:<n>.
            ' Only the numeric expansion role belongs to this journal route.
            Dim As String ExpansionText = Mid(RoleText, 13)
            If Schema20Decimal(ExpansionText, 0) Then
                If ValLng(ExpansionText) <> Schema27Number(RowIndex, 3) OrElse SeenRows(RowIndex) = 0 Then
                    FailureText = "declaration ordering macro declaration omitted": Return 0
                End If
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

#EndIf
' end of fb_linter_declaration_order_inputs.bi
