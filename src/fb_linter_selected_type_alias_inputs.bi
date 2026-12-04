' Project: fb-linter compiler integration
' File: fb_linter_selected_type_alias_inputs.bi
' Purpose: Validate selected typedef observations and configured byte exemptions.
' Responsibilities: Counted identities, exact alias chains and parameter proxies.
' This file intentionally does NOT recover a typedef from declaration spelling.
#Ifndef FB_LINTER_SELECTED_TYPE_ALIAS_INPUTS_BI
#Define FB_LINTER_SELECTED_TYPE_ALIAS_INPUTS_BI

Private Function SignedByteAliasIndex(Excluded() As UByte, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As Long Counts(), Offsets(), Closures(), Heads(), Targets(), NextEdges(), Queue()
    Dim As UByte Seen(), Marked()
    ReDim Counts(0 To Schema27Count("M")), Offsets(0 To Schema27Count("M")), Closures(0 To Schema27Count("M"))
    ReDim Excluded(0 To Schema27RowCount), Marked(0 To Schema27RowCount), Heads(0 To Schema27RowCount)
    ReDim Targets(0 To 2 * Schema27RowCount), NextEdges(0 To 2 * Schema27RowCount), Queue(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("K"), TotalCount, EdgeCount, QueueCount
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        If Left(KeyText, 17) = "type-alias-count:" Then
            Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal, ValueCount
            Dim As LongInt NamespaceRow = Schema27Find("S", Schema27Value(RowIndex, 2))
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse NamespaceRow = 0 OrElse _
               Schema27Number(NamespaceRow, 3) <> 8 OrElse Schema27Rows(NamespaceRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Closures(ModuleOrdinal) OrElse Mid(KeyText, 18) <> LTrim(Str(ModuleOrdinal)) OrElse _
               AssignmentInputDecimal(Schema27Value(RowIndex, 4), 0, ValueCount) = 0 OrElse ValueCount > Schema27RowCount Then Exit Do
            Counts(ModuleOrdinal) = CLng(ValueCount): Closures(ModuleOrdinal) = CLng(RowIndex)
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If RowIndex <> 0 Then FailureText = "selected typedef module closure is inconsistent": Return 0
    For ModuleOrdinal As LongInt = 1 To UBound(Counts)
        If Closures(ModuleOrdinal) = 0 Then FailureText = "selected typedef module closure is unavailable": Return 0
        Offsets(ModuleOrdinal) = CLng(TotalCount)
        TotalCount += Counts(ModuleOrdinal)
        If TotalCount > Schema27RowCount Then FailureText = "selected typedef count exceeds model bounds": Return 0
    Next ModuleOrdinal
    ReDim Seen(0 To TotalCount)
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As String RoleText = Schema27Value(RowIndex, 5)
        Dim As LongInt FromRow, ToRow
        If RoleText = "type-alias-input" Then
            Dim As LongInt Ordinal, ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
            Dim As String KindText = Schema27Value(RowIndex, 1), SubjectText = Schema27Value(RowIndex, 2)
            If Schema20Choice(KindText, "|symbol|expression|") = 0 OrElse Schema27Value(RowIndex, 3) <> "symbol" OrElse _
               AssignmentInputDecimal(Schema27Value(RowIndex, 6), 1, Ordinal) = 0 OrElse Ordinal > Counts(ModuleOrdinal) Then Exit Do
            Dim As LongInt PropertyRow = Schema27Find("K", KindText, SubjectText, "type-alias-input:" + LTrim(Str(Ordinal)))
            Dim As LongInt AliasRow = Schema27Find("S", Schema27Value(RowIndex, 4))
            Dim As LongInt SubjectRow = Schema27Find(IIf(KindText = "symbol", "S", "E"), SubjectText)
            If PropertyRow = 0 OrElse AliasRow = 0 OrElse SubjectRow = 0 OrElse _
               Schema27Number(AliasRow, 3) <> 13 OrElse Schema27Value(PropertyRow, 4) <> Schema27Value(RowIndex, 4) OrElse _
               Schema27Rows(PropertyRow).ModuleOrdinal <> ModuleOrdinal OrElse Schema27Rows(AliasRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Rows(SubjectRow).ModuleOrdinal <> ModuleOrdinal OrElse Seen(Offsets(ModuleOrdinal) + Ordinal) OrElse Marked(PropertyRow) Then Exit Do
            Seen(Offsets(ModuleOrdinal) + Ordinal) = 1: Marked(PropertyRow) = 1
            FromRow = AliasRow: ToRow = SubjectRow
        ElseIf RoleText = "canonical-symbol" AndAlso Schema27Value(RowIndex, 1) = "symbol" AndAlso Schema27Value(RowIndex, 3) = "symbol" Then
            FromRow = Schema27Find("S", Schema27Value(RowIndex, 2))
            ToRow = Schema27Find("S", Schema27Value(RowIndex, 4))
            If FromRow = 0 OrElse ToRow = 0 Then Exit Do
            If EdgeCount >= UBound(Targets) Then FailureText = "selected typedef edge limit exceeded": Return 0
            EdgeCount += 1: Targets(EdgeCount) = CLng(FromRow)
            NextEdges(EdgeCount) = Heads(ToRow): Heads(ToRow) = CLng(EdgeCount)
        ElseIf RoleText = "parsed-expression-source" AndAlso Schema27Value(RowIndex, 1) = "expression" AndAlso Schema27Value(RowIndex, 3) = "expression" Then
            FromRow = Schema27Find("E", Schema27Value(RowIndex, 4))
            ToRow = Schema27Find("E", Schema27Value(RowIndex, 2))
            If FromRow = 0 OrElse ToRow = 0 Then Exit Do
            If Schema27Value(FromRow, 12) <> Schema27Value(ToRow, 12) OrElse Schema27Value(FromRow, 14) <> Schema27Value(ToRow, 14) Then
                FromRow = 0: ToRow = 0
            End If
        ElseIf (RoleText = "pointer-dereference-input" OrElse RoleText = "pointer-index-input") AndAlso _
               Schema27Value(RowIndex, 1) = "expression" AndAlso Schema27Value(RowIndex, 3) = "expression" Then
            FromRow = Schema27Find("E", Schema27Value(RowIndex, 4))
            ToRow = Schema27Find("E", Schema27Value(RowIndex, 2))
            If FromRow = 0 OrElse ToRow = 0 Then Exit Do
            ' A pointee alias follows a proven dereference/index of that base
            ' type. A member selected after indexing a UDT is a different type.
            If (Schema27Number(FromRow, 12) And &H1E0) = 0 OrElse _
               (Schema27Number(ToRow, 12) And &H1FF) > 3 OrElse (Schema27Number(ToRow, 12) And &H1FF) < 2 OrElse _
               (Schema27Number(FromRow, 12) And 31) <> (Schema27Number(ToRow, 12) And 31) Then
                FromRow = 0: ToRow = 0
            End If
        End If
        If FromRow > 0 AndAlso ToRow > 0 Then
            If EdgeCount >= UBound(Targets) Then FailureText = "selected typedef edge limit exceeded": Return 0
            EdgeCount += 1: Targets(EdgeCount) = CLng(ToRow)
            NextEdges(EdgeCount) = Heads(FromRow): Heads(FromRow) = CLng(EdgeCount)
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If RowIndex <> 0 Then FailureText = "selected typedef observation is inconsistent": Return 0
    For Ordinal As LongInt = 1 To TotalCount
        WorkLeft -= 1
        If Seen(Ordinal) = 0 Then FailureText = "selected typedef observation is missing": Return 0
    Next Ordinal
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Left(Schema27Value(RowIndex, 3), 17) = "type-alias-input:" AndAlso Marked(RowIndex) = 0 Then Exit Do
        If Schema27Value(RowIndex, 1) = "expression" AndAlso _
           Schema20Choice(Schema27Value(RowIndex, 3), "|bound-value-symbol|constant-symbol|") Then
            Dim As LongInt SymbolRow = Schema27Find("S", Schema27Value(RowIndex, 4))
            Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 2))
            If SymbolRow = 0 OrElse ExpressionRow = 0 Then Exit Do
            If EdgeCount >= UBound(Targets) Then FailureText = "selected typedef edge limit exceeded": Return 0
            EdgeCount += 1: Targets(EdgeCount) = CLng(ExpressionRow)
            NextEdges(EdgeCount) = Heads(SymbolRow): Heads(SymbolRow) = CLng(EdgeCount)
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If RowIndex <> 0 Then FailureText = "selected typedef property has no independent observation": Return 0
    RowIndex = Schema27First("E")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As LongInt SymbolRow = Schema27Find("S", Schema27Value(RowIndex, 13))
        If SymbolRow > 0 Then
            If EdgeCount >= UBound(Targets) Then FailureText = "selected typedef edge limit exceeded": Return 0
            EdgeCount += 1: Targets(EdgeCount) = CLng(RowIndex)
            NextEdges(EdgeCount) = Heads(SymbolRow): Heads(SymbolRow) = CLng(EdgeCount)
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If RowIndex <> 0 Then FailureText = "selected typedef expression budget exceeded": Return 0
    ' A body parameter variable is an actual proxy identified by G, not a
    ' same-named local. Typedef policy follows that explicit native identity.
    RowIndex = Schema27First("G")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As LongInt ParameterRow = Schema27Find("S", Schema27Value(RowIndex, 2))
        Dim As LongInt VariableRow = Schema27Find("S", Schema27Value(RowIndex, 7))
        If VariableRow > 0 AndAlso ParameterRow > 0 Then
            If EdgeCount >= UBound(Targets) Then FailureText = "selected typedef edge limit exceeded": Return 0
            EdgeCount += 1: Targets(EdgeCount) = CLng(VariableRow)
            NextEdges(EdgeCount) = Heads(ParameterRow): Heads(ParameterRow) = CLng(EdgeCount)
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If RowIndex <> 0 OrElse WorkLeft < 0 Then FailureText = "selected typedef graph budget exceeded": Return 0
    If Len(Options.SignedByteIgnoredTypes) Then
        RowIndex = Schema27First("S")
        Do While RowIndex > 0
            WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
            If Schema27Number(RowIndex, 3) = 13 AndAlso Schema27Number(RowIndex, 5) = 0 AndAlso _
               Schema20Choice(LTrim(Str(Schema27Number(RowIndex, 4) And &H1FF)), "|2|3|") Then
                Dim As LongInt SymbolId = Schema27Number(RowIndex, 1)
                Dim As String QualifiedName
                If DeniedTypeQualifiedName(SymbolId, QualifiedName, WorkLeft) = 0 Then Exit Do
                If InStr(";" + UCase(Options.SignedByteIgnoredTypes) + ";", ";" + QualifiedName + ";") Then
                    Excluded(RowIndex) = 1: Queue(QueueCount) = CLng(RowIndex): QueueCount += 1
                End If
            End If
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
        If RowIndex <> 0 Then FailureText = "selected typedef policy name is unavailable": Return 0
    End If
    Dim As LongInt QueuePosition
    Do While QueuePosition < QueueCount
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "selected typedef propagation budget exceeded": Return 0
        Dim As LongInt Head = Heads(Queue(QueuePosition))
        QueuePosition += 1
        Do While Head > 0
            WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "selected typedef propagation budget exceeded": Return 0
            Dim As LongInt TargetRow = Targets(Head)
            If Excluded(TargetRow) = 0 Then
                Excluded(TargetRow) = 1: Queue(QueueCount) = CLng(TargetRow): QueueCount += 1
            End If
            Head = NextEdges(Head)
        Loop
    Loop
    Return -1
End Function

Private Function SignedByteExcluded(ByVal ExpressionRow As LongInt, Excluded() As UByte) As Integer
    If ExpressionRow = 0 Then Return 0
    If Excluded(ExpressionRow) Then Return -1
    Dim As String IdentityText = Schema27Value(ExpressionRow, 13)
    Dim As LongInt SymbolRow = Schema27Find("S", IdentityText)
    If SymbolRow > 0 AndAlso Excluded(SymbolRow) Then Return -1
    IdentityText = Schema27Value(Schema27Find("K", "expression", Schema27Value(ExpressionRow, 1), "bound-value-symbol"), 4)
    SymbolRow = Schema27Find("S", IdentityText)
    Return SymbolRow > 0 AndAlso Excluded(SymbolRow) <> 0
End Function

#EndIf
' end of fb_linter_selected_type_alias_inputs.bi
