' Project: fb-linter private documentation
' File: fb_linter_private_doc_inputs.bi
' Purpose: Select native declaration subjects and their physical documentation owners.
' Responsibilities: Effective privacy, header identity and exact named source sites.
' This file intentionally does NOT parse BASIC declarations or infer privacy from names.
#Ifndef FB_LINTER_PRIVATE_DOC_INPUTS_BI
#Define FB_LINTER_PRIVATE_DOC_INPUTS_BI

Type PrivateDocItem
    SymbolId As LongInt
    HeaderSlot As LongInt
    Site As FormalSpanFinding
End Type

Type PrivateDocHeader
    IsContainer As Integer
    DeclarationLine As Integer
End Type

Private Function PrivateDocVisibility(ByVal SymbolId As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String, ByVal RequirePrivate As Integer = -1) As Integer
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then FailureText = "private documentation symbol is unavailable": Return 0
    With ContractSymbols(SymbolId)
        Select Case .ClassId
        Case 1, 2, 3, 9, 10, 12, 13
        Case Else: Return 0
        End Select
        If Len(.OriginText) = 0 Then FailureText = "private documentation source contract is incomplete": Return 0
        If .OriginText <> "source" Then Return 0
        ' Overrides can inherit documentation for the private missing-doc policy.
        ' Policies inspecting an explicitly written entry still need their own
        ' native header and original parameter names.
        If RequirePrivate AndAlso .ClassId = 3 AndAlso .OverrideId > 0 Then Return 0
        If Len(.VisibilityText) = 0 Then FailureText = "private documentation visibility is incomplete": Return 0
    End With
    Dim As LongInt CurrentId = SymbolId, Remaining = UBound(ContractSymbols)
    Dim As Integer IsPrivate
    Do While CurrentId > 0
        WorkLeft -= 1: Remaining -= 1
        If WorkLeft < 0 OrElse Remaining < 0 OrElse CurrentId > UBound(ContractSymbols) Then
            FailureText = "private documentation owner chain is incomplete": Return 0
        End If
        With ContractSymbols(CurrentId)
            ' Declarations inside a procedure body are local implementation
            ' details, not documentable module or aggregate items.
            If CurrentId <> SymbolId AndAlso (.ClassId = 3 OrElse .ClassId = 7) Then Return 0
            If .VisibilityText = "private" OrElse .VisibilityText = "protected" Then IsPrivate = -1
            CurrentId = .OwnerId
        End With
    Loop
    ' Existing private-only callers retain their privacy filter. Other explicit
    ' documentation policies can reuse the same source/local/generated checks.
    Return IsPrivate OrElse RequirePrivate = 0
End Function

Private Function PrivateDocAppend(ByVal SymbolId As LongInt, ByVal StatementRow As LongInt, _
    ByRef Site As FormalSpanFinding, Headers() As ProcedureTypeInput, ByRef HeaderCount As LongInt, _
    HeaderSlots() As Long, Metadata() As PrivateDocHeader, Items() As PrivateDocItem, _
    ByRef ItemCount As LongInt, ByRef FailureText As String) As Integer
    If StatementRow < 1 OrElse StatementRow > Schema27RowCount Then FailureText = "private documentation statement is missing": Return 0
    Dim As LongInt Slot = HeaderSlots(StatementRow)
    If Slot = 0 Then
        If HeaderCount >= PARAMETER_DOC_ITEM_LIMIT Then FailureText = "private documentation header limit exceeded": Return 0
        HeaderCount += 1: Slot = HeaderCount: HeaderSlots(StatementRow) = CLng(Slot)
        If Slot > UBound(Headers) Then
            Dim As LongInt Capacity = (UBound(Headers) + 1) * 2
            ReDim Preserve Headers(0 To Capacity), Metadata(0 To Capacity)
        End If
        Headers(Slot).StatementRow = StatementRow
        Metadata(Slot).IsContainer = (ContractSymbols(SymbolId).ClassId = 9 OrElse ContractSymbols(SymbolId).ClassId = 10)
        Metadata(Slot).DeclarationLine = Site.LineNumber
    End If
    If ItemCount >= PARAMETER_DOC_ITEM_LIMIT Then FailureText = "private documentation item limit exceeded": Return 0
    ItemCount += 1
    If ItemCount > UBound(Items) Then ReDim Preserve Items(0 To (UBound(Items) + 1) * 2)
    Items(ItemCount).SymbolId = SymbolId: Items(ItemCount).HeaderSlot = Slot: Items(ItemCount).Site = Site
    Return -1
End Function

Private Function PrivateDocInputs(Headers() As ProcedureTypeInput, ByRef HeaderCount As LongInt, _
    Metadata() As PrivateDocHeader, Items() As PrivateDocItem, ByRef ItemCount As LongInt, _
    SourceBytes() As String, VerifiedFiles() As LongInt, _
    ByVal FileCount As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String, ByVal RequirePrivate As Integer = -1) As Integer
    ReDim Headers(0 To 31), Metadata(0 To 31), Items(0 To 31)
    Dim As Long HeaderSlots()
    ReDim HeaderSlots(0 To Schema27RowCount)
    Dim As IdentifierHintInput Hints()
    Dim As LongInt HintCount
    If IndexIdentifierHints(Hints(), HintCount, WorkLeft, FailureText) = 0 Then Return 0
    For Slot As LongInt = 1 To HintCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        With Hints(Slot)
            If .RoleText <> "declaration" OrElse .MacroId > 0 Then Continue For
            If ContractSymbols(.SymbolId).ClassId = 3 OrElse PrivateDocVisibility(.SymbolId, WorkLeft, FailureText, RequirePrivate) = 0 Then
                If Len(FailureText) Then Return 0
                Continue For
            End If
            Dim As FormalSpanFinding Site
            Dim As String TokenText, ExpectedText = .Spelling
            If .SuffixCode > 0 Then ExpectedText += Chr(.SuffixCode)
            If UnusedRoundingLocation(.LocationRow, Site, TokenText, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Return 0
            If UCase(TokenText) <> UCase(ExpectedText) Then FailureText = "private documentation name token disagrees": Return 0
            Dim As LongInt LocationRow = Schema27Find("LOC", "statement", Schema27Value(.StatementRow, 1), "range")
            If Schema27Value(LocationRow, 11) <> "mapped" Then FailureText = "private documentation declaration range is missing": Return 0
            If Schema27Rows(.StatementRow).ModuleOrdinal <> Schema27Rows(.PropertyRow).ModuleOrdinal OrElse _
               Schema27Value(.StatementRow, 5) <> LTrim(Str(.SourceId)) OrElse _
               Schema27Value(LocationRow, 4) <> LTrim(Str(.SourceId)) OrElse _
               Schema27Number(LocationRow, 9) > Schema27Number(.LocationRow, 9) OrElse _
               Schema27Number(LocationRow, 10) < Schema27Number(.LocationRow, 10) Then
                FailureText = "private documentation declaration ownership disagrees": Return 0
            End If
            If PrivateDocAppend(.SymbolId, .StatementRow, Site, Headers(), HeaderCount, HeaderSlots(), Metadata(), Items(), ItemCount, FailureText) = 0 Then Return 0
        End With
    Next Slot
    Erase Hints
    Dim As ProcedureAbiInput AbiHeaders()
    Dim As CallbackConventionInput Callbacks()
    Dim As LongInt AbiHeaderCount, CallbackCount
    If IndexProcedureCallbacks(AbiHeaders(), AbiHeaderCount, Callbacks(), CallbackCount) = 0 Then
        FailureText = "private documentation procedure origins are incomplete": Return 0
    End If
    For Slot As LongInt = 1 To AbiHeaderCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        With AbiHeaders(Slot)
            Dim As String SymbolText = Schema27Value(.PropertyRow, 2), OriginKey = Schema27Value(.PropertyRow, 3)
            If Schema27Number(Schema27Find("MR", "symbol", SymbolText, OriginKey), 3) > 0 Then HeaderSlots(.StatementRow) = -1
        End With
    Next Slot
    Dim As ProcedureTypeInput Procedures()
    Dim As LongInt ProcedureCount
    If IndexProcedureTypes(Procedures(), ProcedureCount) = 0 Then FailureText = "private documentation procedure coverage is incomplete": Return 0
    For Slot As LongInt = 1 To ProcedureCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        With Procedures(Slot)
            If HeaderSlots(.StatementRow) = -1 Then Continue For
            Dim As LongInt SymbolId = Schema27Number(.PropertyRow, 2)
            If PrivateDocVisibility(SymbolId, WorkLeft, FailureText, RequirePrivate) = 0 Then
                If Len(FailureText) Then Return 0
                Continue For
            End If
            Dim As String StatementText = Schema27Value(.StatementRow, 1)
            Dim As LongInt LocationRow = Schema27Find("LOC", "statement", StatementText, "range")
            If Schema27Value(LocationRow, 11) <> "mapped" Then
                FailureText = "private documentation procedure range is missing": Return 0
            End If
            Dim As KeywordContinuationCursor Cursor
            If KeywordContinuationLocation(LocationRow, Cursor, SourceBytes(), VerifiedFiles(), FileCount, WorkLeft, FailureText) = 0 Then Return 0
            Dim As FormalSpanFinding Site
            Site.Path = Schema27Value(Cursor.FileRow, 2): Site.LineNumber = Cursor.LineNumber: Site.ColumnNumber = Cursor.ColumnNumber + 1
            If PrivateDocAppend(SymbolId, .StatementRow, Site, Headers(), HeaderCount, HeaderSlots(), Metadata(), Items(), ItemCount, FailureText) = 0 Then Return 0
        End With
    Next Slot
    Return WorkLeft >= 0 AndAlso Len(FailureText) = 0
End Function

#EndIf
' end of fb_linter_private_doc_inputs.bi
