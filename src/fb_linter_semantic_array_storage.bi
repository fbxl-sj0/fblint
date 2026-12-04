' Project: fb-linter compiler integration
' File: fb_linter_semantic_array_storage.bi
' Purpose: Validate array storage selected before descriptor and bound lowering.
' Responsibilities: Exact receivers, independent coverage and snapshot ownership.
' This file intentionally does NOT decide whether an array element executes.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_ARRAY_STORAGE_BI
#Define FB_LINTER_SEMANTIC_ARRAY_STORAGE_BI

Function Schema27ValidateArrayStorage(ByVal IndexRoots As Integer = -1) As Integer
    ' Row positions fit a 32-bit Long under SCHEMA27_ROW_LIMIT. These local
    ' indices use that width instead of duplicating 64-bit wire identities.
    Dim As Long Roots(), Selections(), Inputs(), TreeRoots(), ArrayModules()
    Dim As UByte Groups(), UsedRoots()
    ReDim Roots(0 To Schema27RowCount), Selections(0 To Schema27RowCount)
    ReDim Inputs(0 To Schema27RowCount), TreeRoots(0 To Schema27RowCount)
    ReDim ArrayModules(0 To Schema27RowCount)
    ReDim Groups(0 To Schema27RowCount), UsedRoots(0 To Schema27RowCount)
    Dim As LongInt WorkLeft = 8 * SCHEMA27_ROW_LIMIT
    ' A records use record ordinals in the shared index, because one symbol
    ' can have several dimensions. Index their actual symbol and module here.
    Dim As LongInt RowIndex = Schema27First("A")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt SymbolRow = Schema27Subject("symbol", Schema27Value(RowIndex, 1))
        If SymbolRow = 0 Then Return 0
        If ArrayModules(SymbolRow) <> 0 AndAlso ArrayModules(SymbolRow) <> Schema27Rows(RowIndex).ModuleOrdinal Then Return 0
        ArrayModules(SymbolRow) = Schema27Rows(RowIndex).ModuleOrdinal
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String RoleText = Schema27Value(RowIndex, 5)
        If Schema20Choice(RoleText, "|array-storage-root|array-storage-selection|array-storage-input|") Then
            Schema27Failure = "array storage relation " + RoleText + " at " + LTrim(Str(RowIndex))
            Dim As String SourceDomain = Schema27Value(RowIndex, 1), SourceText = Schema27Value(RowIndex, 2)
            Dim As String TargetDomain = Schema27Value(RowIndex, 3), TargetText = Schema27Value(RowIndex, 4)
            Dim As LongInt SourceRow = Schema27Subject(SourceDomain, SourceText)
            Dim As LongInt TargetRow = Schema27Subject(TargetDomain, TargetText)
            Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
            If SourceRow = 0 OrElse TargetRow = 0 OrElse Schema27Value(RowIndex, 6) <> "0" Then Return 0
            If Schema27Rows(SourceRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Rows(TargetRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "array-storage-inputs"), 3) <> "available" Then Return 0
            Select Case RoleText
            Case "array-storage-root"
                If SourceDomain <> "symbol" OrElse TargetDomain <> "node" OrElse Roots(TargetRow) <> 0 OrElse _
                   Schema27Number(SourceRow, 3) <> 12 OrElse ArrayModules(SourceRow) <> ModuleOrdinal OrElse _
                   Schema27Value(TargetRow, 3) <> "root" OrElse Schema27Value(TargetRow, 2) <> SourceText OrElse _
                   (Schema27Number(TargetRow, 8) And &H1E0ll) = 0 Then Return 0
                Dim As String StatementText = Schema27Value(Schema27Find("OWN", "node", TargetText), 3)
                If Len(StatementText) = 0 OrElse Schema27Value(Schema27Find("STE", StatementText), 3) <> "parsed" Then Return 0
                Roots(TargetRow) = RowIndex
            Case "array-storage-selection"
                If SourceDomain <> "symbol" OrElse TargetDomain <> "expression" OrElse Selections(TargetRow) <> 0 OrElse _
                   (Schema27Number(SourceRow, 3) <> 1 AndAlso Schema27Number(SourceRow, 3) <> 12) OrElse _
                   ArrayModules(SourceRow) <> ModuleOrdinal Then Return 0
                Selections(TargetRow) = SourceRow
            Case "array-storage-input"
                If SourceDomain <> "expression" OrElse TargetDomain <> "node" OrElse Inputs(SourceRow) <> 0 Then Return 0
                Inputs(SourceRow) = TargetRow
            End Select
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String PropertyText = Schema27Value(RowIndex, 3)
        If Left(PropertyText, 14) = "array-storage-" Then
            Schema27Failure = "array storage property " + PropertyText + " at " + LTrim(Str(RowIndex))
            Dim As LongInt ExpressionRow = Schema27Subject("expression", Schema27Value(RowIndex, 2))
            Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
            If Schema27Value(RowIndex, 1) <> "expression" OrElse ExpressionRow = 0 Then Return 0
            If Schema27Rows(ExpressionRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "array-storage-inputs"), 3) <> "available" Then Return 0
            Select Case PropertyText
            Case "array-storage-symbol": Groups(ExpressionRow) Or= 1
            Case "array-storage-kind": Groups(ExpressionRow) Or= 2
            Case "array-storage-receiver": Groups(ExpressionRow) Or= 4
            Case Else: Return 0
            End Select
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("E")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String IdentityText = Schema27Value(RowIndex, 1)
        Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
        If Groups(RowIndex) OrElse Selections(RowIndex) OrElse Inputs(RowIndex) Then
            Schema27Failure = "array storage group " + IdentityText
            If Groups(RowIndex) <> 7 OrElse Selections(RowIndex) = 0 Then Return 0
            Dim As String SymbolText = Schema27Value(Selections(RowIndex), 1)
            Dim As LongInt SymbolProperty = Schema27StorageProperty(RowIndex, "expression", IdentityText, "array-storage-symbol")
            Dim As LongInt KindProperty = Schema27StorageProperty(RowIndex, "expression", IdentityText, "array-storage-kind")
            Dim As LongInt ReceiverProperty = Schema27StorageProperty(RowIndex, "expression", IdentityText, "array-storage-receiver")
            If SymbolProperty = 0 OrElse KindProperty = 0 OrElse ReceiverProperty = 0 OrElse _
               Schema27Value(SymbolProperty, 4) <> SymbolText OrElse Schema20Decimal(Schema27Value(ReceiverProperty, 4), 0) = 0 Then Return 0
            Dim As String StatementText = Schema27Value(Schema27Find("OWN", "expression", IdentityText), 3)
            If Len(StatementText) = 0 OrElse Schema27Value(Schema27Find("STE", StatementText), 3) <> "parsed" Then Return 0
            If Schema27Number(Selections(RowIndex), 3) = 12 Then
                Dim As String ReceiverText = Schema27Value(ReceiverProperty, 4)
                Dim As LongInt ReceiverRow = Schema27Subject("node", ReceiverText)
                If Schema27Value(KindProperty, 4) <> "field" OrElse ReceiverRow = 0 Then Return 0
                If Roots(ReceiverRow) = 0 OrElse Inputs(RowIndex) <> ReceiverRow Then Return 0
                If Schema27Value(Roots(ReceiverRow), 2) <> SymbolText OrElse _
                   Schema27Rows(ReceiverRow).ModuleOrdinal <> ModuleOrdinal OrElse _
                   Schema27Value(Schema27Find("OWN", "node", ReceiverText), 3) <> StatementText Then Return 0
                UsedRoots(ReceiverRow) = 1
            ElseIf Schema27Value(KindProperty, 4) <> "variable" OrElse _
                   Schema27Value(ReceiverProperty, 4) <> "0" OrElse Inputs(RowIndex) <> 0 Then
                Return 0
            End If
            Dim As LongInt SubscriptProperty = Schema27Find("K", "expression", IdentityText, "array-subscript-symbol")
            Dim As LongInt BoundProperty = Schema27Find("K", "expression", IdentityText, "array-bound-symbol")
            If SubscriptProperty > 0 AndAlso Schema27Value(SubscriptProperty, 4) <> SymbolText Then Return 0
            If BoundProperty > 0 AndAlso Schema27Value(BoundProperty, 4) <> SymbolText Then Return 0
        ElseIf Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "array-storage-inputs"), 3) = "available" Then
            Schema27Failure = "array storage coverage " + IdentityText
            If Schema27Find("K", "expression", IdentityText, "array-subscript-symbol") > 0 OrElse _
               Schema27Find("K", "expression", IdentityText, "array-bound-symbol") > 0 Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' Parser snapshots are unphased. Treating their dereferences as executable
    ' reads would give false findings for addresses and folded bound queries.
    RowIndex = Schema27First("N")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema27Value(RowIndex, 3) = "root" Then
            If Roots(RowIndex) Then TreeRoots(RowIndex) = RowIndex
        Else
            Dim As LongInt ParentRow = Schema27Subject("node", Schema27Value(RowIndex, 2))
            If ParentRow = 0 Then Return 0
            TreeRoots(RowIndex) = TreeRoots(ParentRow)
        End If
        Dim As LongInt RootRow = TreeRoots(RowIndex)
        If RootRow > 0 Then
            Schema27Failure = "array storage tree " + Schema27Value(RowIndex, 1)
            If UsedRoots(RootRow) = 0 OrElse Schema27Rows(RowIndex).ModuleOrdinal <> Schema27Rows(RootRow).ModuleOrdinal OrElse _
               Schema27Find("NP", Schema27Value(RowIndex, 1)) > 0 OrElse _
               Schema27Value(Schema27Find("OWN", "node", Schema27Value(RowIndex, 1)), 3) <> _
               Schema27Value(Schema27Find("OWN", "node", Schema27Value(RootRow, 1)), 3) Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' Only fully checked roots can be admitted by the general flow validator.
    RowIndex = Schema27First("N")
    Do While RowIndex > 0
        If IndexRoots AndAlso Roots(RowIndex) > 0 Then
            Schema27Failure = "array storage root alias " + Schema27Value(RowIndex, 1)
            If Schema27AddAlias(Roots(RowIndex), Schema27Key("array-storage-root", Schema27Value(RowIndex, 1)), -1) = 0 Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

#EndIf
' end of fb_linter_semantic_array_storage.bi
