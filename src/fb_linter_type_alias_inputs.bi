' Project: fb-linter compiler integration
' File: fb_linter_type_alias_inputs.bi
' Purpose: Index complete typedef selections and their exact declaration sites.
' Responsibilities: Count closure, independent observations and native source tags.
' This file intentionally does NOT infer a declaration from a symbol's first binding.
#Ifndef FB_LINTER_TYPE_ALIAS_INPUTS_BI
#Define FB_LINTER_TYPE_ALIAS_INPUTS_BI

Type SelectedTypeAliasInput
    PropertyRow As LongInt
    SubjectRow As LongInt
    AliasRow As LongInt
    SitePropertyRow As LongInt
    SiteReference As LongInt
    Rank As LongInt
    SiteKind As String
    Origin As AssignmentStorage
    IsValueDeclaration As Integer
End Type

Private Function IndexSelectedTypeAliasInputs(Inputs() As SelectedTypeAliasInput, _
    ByRef InputCount As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As Long Counts(), Offsets(), Closures()
    Dim As UByte Seen(), Marked()
    ReDim Counts(0 To Schema27Count("M")), Offsets(0 To Schema27Count("M")), Closures(0 To Schema27Count("M"))
    ReDim Marked(0 To Schema27RowCount)
    ReDim Inputs(0 To 31): InputCount = 0
    Dim As LongInt RowIndex = Schema27First("K"), TotalCount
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
    If RowIndex <> 0 Then FailureText = "typedef selection module closure is inconsistent": Return 0
    For ModuleOrdinal As LongInt = 1 To UBound(Counts)
        If Closures(ModuleOrdinal) = 0 Then FailureText = "typedef selection module closure is unavailable": Return 0
        Offsets(ModuleOrdinal) = CLng(TotalCount): TotalCount += Counts(ModuleOrdinal)
        If TotalCount > Schema27RowCount Then FailureText = "typedef selection count exceeds model bounds": Return 0
    Next ModuleOrdinal
    ReDim Seen(0 To TotalCount)
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        If Schema27Value(RowIndex, 5) = "type-alias-input" Then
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
            InputCount += 1
            If InputCount > UBound(Inputs) Then ReDim Preserve Inputs(0 To (UBound(Inputs) + 1) * 2 - 1)
            With Inputs(InputCount)
                .PropertyRow = PropertyRow: .SubjectRow = SubjectRow: .AliasRow = AliasRow
                If KindText = "symbol" AndAlso Schema20Choice(Schema27Value(SubjectRow, 3), "|1|2|4|12|") Then
                    .SitePropertyRow = Schema27Find("K", "symbol", SubjectText, "type-alias-declaration-site:" + LTrim(Str(Ordinal)))
                    Dim As String Payload = Schema27Value(.SitePropertyRow, 4)
                    If .SitePropertyRow = 0 OrElse Schema27Rows(.SitePropertyRow).ModuleOrdinal <> ModuleOrdinal OrElse _
                       Marked(.SitePropertyRow) OrElse FblintTsvFieldCount(Payload) <> 3 Then Exit Do
                    Marked(.SitePropertyRow) = 1: .SiteKind = FblintTsvField(Payload, 0)
                    If AssignmentInputDecimal(FblintTsvField(Payload, 1), 1, .SiteReference) = 0 OrElse _
                       FblintParseSemanticSignedInteger(FblintTsvField(Payload, 2), .Rank) = 0 OrElse _
                       .Rank < -1 OrElse .Rank > 8 OrElse FblintTsvField(Payload, 2) <> LTrim(Str(.Rank)) Then Exit Do
                    Dim As LongInt SymbolId = Schema27Number(SubjectRow, 1)
                    If Schema27Number(SubjectRow, 3) <> 4 Then
                        If .Rank <> ContractSymbols(SymbolId).ArrayRank Then Exit Do
                    Else
                        ' FBC accepted-mode3 is BYDESC; its descriptor has nonzero/unknown rank.
                        Dim As LongInt ModeRow = Schema27Find("K", "symbol", SubjectText, "formal-accepted-mode")
                        If ModeRow = 0 OrElse ((Schema27Number(ModeRow, 4) = 3) <> (.Rank <> 0)) Then Exit Do
                    End If
                    Dim As String ReferenceText = LTrim(Str(.SiteReference))
                    Select Case .SiteKind
                    Case "binding"
                        Dim As LongInt BindingRow = Schema27Subject("binding", ReferenceText)
                        If BindingRow = 0 OrElse Schema27Value(BindingRow, 1) <> SubjectText OrElse _
                           Schema27Rows(BindingRow).ModuleOrdinal <> ModuleOrdinal Then Exit Do
                        .Origin.LocationRow = Schema27Find("LOC", "binding", ReferenceText, "range")
                        .Origin.MacroOriginRow = Schema27Find("MR", "binding", ReferenceText, "name")
                        If Schema27Number(BindingRow, 3) = 0 AndAlso .Origin.MacroOriginRow > 0 Then .Origin.LocationRow = 0
                        .IsValueDeclaration = (Schema27Value(BindingRow, 2) = "declaration")
                    Case "macro-declaration", "macro-reference"
                        Dim As String RoleText = IIf(.SiteKind = "macro-declaration", "declaration-", "reference-") + ReferenceText
                        .Origin.MacroOriginRow = Schema27Find("MR", "symbol", SubjectText, RoleText)
                        If .SiteKind = "macro-declaration" AndAlso Schema27Number(.Origin.MacroOriginRow, 3) <> .SiteReference Then Exit Do
                        .IsValueDeclaration = (.SiteKind = "macro-declaration")
                    Case "formal-source"
                        Dim As LongInt ContextRow = Schema27Find("SRC", ReferenceText)
                        If Schema27Number(SubjectRow, 3) <> 4 OrElse ContextRow = 0 OrElse _
                           Schema27Rows(ContextRow).ModuleOrdinal <> ModuleOrdinal OrElse _
                           Schema27Value(Schema27Find("K", "symbol", SubjectText, "formal-span-kind"), 4) <> "generated" Then Exit Do
                        .Origin.MacroOriginRow = Schema27Find("MR", "symbol", SubjectText, "formal-start")
                        If .Origin.MacroOriginRow = 0 Then
                            .Origin.LocationRow = Schema27Find("LOC", "source-context", ReferenceText, "type-alias-formal-source:" + SubjectText)
                            If Schema27Value(.Origin.LocationRow, 4) <> ReferenceText Then Exit Do
                        End If
                        .IsValueDeclaration = -1
                    Case "formal"
                        Dim As LongInt DeclarationRow = Schema27Find("DCL", ReferenceText)
                        If DeclarationRow = 0 OrElse Schema27Value(DeclarationRow, 2) <> SubjectText OrElse _
                           Schema27Rows(DeclarationRow).ModuleOrdinal <> ModuleOrdinal OrElse Schema27Number(SubjectRow, 3) <> 4 OrElse _
                           Schema20Choice(Schema27Value(DeclarationRow, 3), "|parameter-prototype|parameter-definition|") = 0 Then Exit Do
                        Dim As String SpanKind = Schema27Value(Schema27Find("K", "symbol", SubjectText, "formal-span-kind"), 4)
                        If SpanKind = "physical" Then .Origin.LocationRow = Schema27Find("LOC", "declaration", ReferenceText, "formal")
                        If SpanKind <> "physical" AndAlso SpanKind <> "generated" Then Exit Do
                        .Origin.MacroOriginRow = Schema27Find("MR", "symbol", SubjectText, "formal-start")
                        If SpanKind = "generated" AndAlso .Origin.MacroOriginRow = 0 Then _
                            .Origin.LocationRow = Schema27Find("LOC", "declaration", ReferenceText, "formal-generated")
                        .IsValueDeclaration = -1
                    Case Else: Exit Do
                    End Select
                    If .Origin.LocationRow = 0 AndAlso .Origin.MacroOriginRow = 0 Then Exit Do
                End If
            End With
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If RowIndex <> 0 Then FailureText = "typedef selection or declaration site is inconsistent": Return 0
    For Ordinal As LongInt = 1 To TotalCount
        WorkLeft -= 1: If WorkLeft < 0 OrElse Seen(Ordinal) = 0 Then FailureText = "typedef selection observation is missing": Return 0
    Next Ordinal
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        If (Left(KeyText, 17) = "type-alias-input:" OrElse Left(KeyText, 28) = "type-alias-declaration-site:") AndAlso Marked(RowIndex) = 0 Then Exit Do
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If RowIndex <> 0 Then FailureText = "typedef property lacks its independent source observation": Return 0
    Return -1
End Function

#EndIf
' end of fb_linter_type_alias_inputs.bi
