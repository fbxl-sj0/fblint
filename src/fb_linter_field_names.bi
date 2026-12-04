' Project: fb-linter type field naming policies
' File: fb_linter_field_names.bi
' Purpose: Review complete source-field groups and original declaration words.
' Responsibilities: Actual ownership, scalar types, thresholds and API safety.
' This file intentionally does NOT parse TYPE bodies, change layouts or rename APIs.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_FIELD_NAMES_BI
#Define FB_LINTER_FIELD_NAMES_BI

' Clippy compares underscore words. Native underscore spelling keeps those
' words; a FreeBASIC CamelCase field is adapted to the same word representation.
' The type conversion follows upstream to_snake_case, including acronym letters.
Function FieldNameSnake(ByRef Text As String) As String
    Dim As String ResultText
    For Offset As Integer = 1 To Len(Text)
        Dim As Integer Code = Asc(Text, Offset)
        If EnumNameUpper(Code) Then
            If Offset > 1 Then ResultText += "_"
            ResultText += Chr(Code + 32)
        Else
            ResultText += Chr(Code)
        End If
    Next Offset
    Return LCase(ResultText)
End Function

Sub FieldNameWords(ByRef WrittenName As String, ByVal TypeName As Integer, Words() As String, _
    ByRef Count As Integer, ByRef WorkLeft As LongInt)
    Dim As String Text = LCase(WrittenName)
    If TypeName OrElse InStr(WrittenName, "_") = 0 Then Text = FieldNameSnake(WrittenName)
    Dim As Integer FirstOffset = 1
    Count = 0: WorkLeft -= Len(Text) + 1
    If WorkLeft < 0 Then Exit Sub
    For Offset As Integer = 1 To Len(Text) + 1
        If Offset <= Len(Text) AndAlso Mid(Text, Offset, 1) <> "_" Then Continue For
        If Count >= ENUM_NAME_WORD_LIMIT Then WorkLeft = -1: Exit Sub
        Words(Count) = Mid(Text, FirstOffset, Offset - FirstOffset)
        Count += 1: FirstOffset = Offset + 1
    Next Offset
End Sub

Function FieldNameTypeRepetition(ByRef FieldText As String, ByRef TypeText As String, _
    ByRef WorkLeft As LongInt) As String
    Dim As String FieldWords(0 To ENUM_NAME_WORD_LIMIT), TypeWords(0 To ENUM_NAME_WORD_LIMIT)
    Dim As Integer FieldCount, TypeCount, PrefixHit = -1, SuffixHit = -1
    FieldNameWords FieldText, 0, FieldWords(), FieldCount, WorkLeft
    FieldNameWords TypeText, -1, TypeWords(), TypeCount, WorkLeft
    If WorkLeft < 0 OrElse TypeCount = 0 OrElse FieldCount < TypeCount Then Return ""
    For Slot As Integer = 0 To TypeCount - 1
        WorkLeft -= Len(TypeWords(Slot)) + Len(FieldWords(Slot)) + Len(FieldWords(FieldCount - TypeCount + Slot)) + 1
        If FieldWords(Slot) <> TypeWords(Slot) Then PrefixHit = 0
        If FieldWords(FieldCount - TypeCount + Slot) <> TypeWords(Slot) Then SuffixHit = 0
    Next Slot
    If FieldCount = TypeCount Then SuffixHit = 0
    If PrefixHit AndAlso SuffixHit Then Return "prefix and suffix"
    If PrefixHit Then Return "prefix"
    If SuffixHit Then Return "suffix"
    Return ""
End Function

Function FieldNameCommonAffix(ByVal FirstMember As LongInt, NextMembers() As LongInt, _
    Names() As NameRepetitionDeclaration, ByRef WorkLeft As LongInt) As String
    Dim As String Words(0 To ENUM_NAME_WORD_LIMIT), PrefixWords(0 To ENUM_NAME_WORD_LIMIT), SuffixWords(0 To ENUM_NAME_WORD_LIMIT)
    Dim As Integer Count, PrefixCount, SuffixCount, FirstSeen
    Dim As LongInt SymbolId = FirstMember
    Do While SymbolId > 0
        FieldNameWords Names(SymbolId).WrittenName, 0, Words(), Count, WorkLeft
        If WorkLeft < 0 OrElse Count < 2 Then Return ""
        If FirstSeen = 0 Then
            PrefixCount = Count: SuffixCount = Count: FirstSeen = -1
            For Slot As Integer = 0 To Count - 1
                PrefixWords(Slot) = Words(Slot): SuffixWords(Slot) = Words(Count - Slot - 1)
            Next Slot
        Else
            If PrefixCount > Count Then PrefixCount = Count
            If SuffixCount > Count Then SuffixCount = Count
            For Slot As Integer = 0 To PrefixCount - 1
                WorkLeft -= Len(PrefixWords(Slot)) + Len(Words(Slot)) + 1
                If PrefixWords(Slot) <> Words(Slot) Then PrefixCount = Slot: Exit For
            Next Slot
            For Slot As Integer = 0 To SuffixCount - 1
                WorkLeft -= Len(SuffixWords(Slot)) + Len(Words(Count - Slot - 1)) + 1
                If SuffixWords(Slot) <> Words(Count - Slot - 1) Then SuffixCount = Slot: Exit For
            Next Slot
        End If
        If WorkLeft < 0 Then Return ""
        SymbolId = NextMembers(SymbolId)
    Loop
    Dim As String AffixText
    Dim As Integer HasWord
    For Slot As Integer = 0 To PrefixCount - 1
        If Slot > 0 Then AffixText += "_"
        AffixText += PrefixWords(Slot)
        If Len(PrefixWords(Slot)) Then HasWord = -1
    Next Slot
    If HasWord Then Return "prefix '" + AffixText + "'"
    AffixText = "": HasWord = 0
    For Slot As Integer = SuffixCount - 1 To 0 Step -1
        If Slot < SuffixCount - 1 Then AffixText += "_"
        AffixText += SuffixWords(Slot)
        If Len(SuffixWords(Slot)) Then HasWord = -1
    Next Slot
    If HasWord Then Return "suffix '" + AffixText + "'"
    Return ""
End Function

Function FieldNameExported(ByVal SymbolId As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt Visits
    Do While SymbolId > 0
        WorkLeft -= 1: Visits += 1
        If WorkLeft < 0 OrElse SymbolId > UBound(ContractSymbols) OrElse Visits > UBound(ContractSymbols) Then
            WorkLeft = -1: Return -1
        End If
        With ContractSymbols(SymbolId)
            ' Protected members form an interface for external derived types.
            ' A real procedure/scope owner still proves that a type is local.
            If .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse .ClassId = SYMBOL_POLICY_SCOPE_CLASS OrElse _
               .StorageText = "local" OrElse (.VisibilityText <> "public" AndAlso .VisibilityText <> "protected") Then Return 0
            SymbolId = .OwnerId
        End With
    Loop
    Return -1
End Function

Function FieldNameCandidate(ByVal SymbolId As LongInt, ByRef WorkLeft As LongInt) As Integer
    With ContractSymbols(SymbolId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT OrElse .IsUnion OrElse .OriginText <> "source" OrElse _
           (.Attributes And ENUM_SYMBOL_ANONYMOUS) <> 0 OrElse Len(.NameText) = 0 Then Return 0
        If DeniedNameForeignOwner(SymbolId, WorkLeft) Then Return 0
    End With
    Return -1
End Function

' -------------------------------------------------------------------------
' Complete membership, independent per-field policy and atomic publication
' -------------------------------------------------------------------------

Sub RunFieldNameChecks(ByRef RootPath As String)
    If SemanticFieldNameRulesEnabled() = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
            RecordAnalysisFailure "fb-linter: field names require complete compiler ownership for " + RootPath
        Exit Sub
    End If
    Dim As LongInt WorkLeft = DENIED_API_WORK_LIMIT, SymbolId, RowIndex, GroupCount
    Dim As Integer HasCountCapability
    Dim As String FailureText
    Dim As LongInt Wanted(), FirstMembers(), NextMembers(), MemberCounts(), Aliases()
    ReDim Wanted(0 To UBound(ContractSymbols)): ReDim FirstMembers(0 To UBound(ContractSymbols))
    ReDim NextMembers(0 To UBound(ContractSymbols)): ReDim MemberCounts(0 To UBound(ContractSymbols))
    ReDim Aliases(0 To UBound(ContractSymbols))
    For SymbolId = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If ContractSymbols(SymbolId).HasDeclaredFieldCount Then HasCountCapability = -1
        If FieldNameCandidate(SymbolId, WorkLeft) Then Wanted(SymbolId) = 1: GroupCount += 1
        If WorkLeft < 0 Then FailureText = "field naming ancestry is cyclic or work is exhausted": Exit For
    Next SymbolId
    If GroupCount = 0 AndAlso Len(FailureText) = 0 Then Exit Sub
    If HasCountCapability = 0 AndAlso Len(FailureText) = 0 Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
            RecordAnalysisFailure "fb-linter: field names require finalized declared-field-count receipts for " + RootPath
        Exit Sub
    End If
    For SymbolId = 1 To UBound(ContractSymbols)
        If Len(FailureText) Then Exit For
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "field membership work budget exceeded": Exit For
        With ContractSymbols(SymbolId)
            If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD OrElse .OriginText <> "source" Then Continue For
            Dim As LongInt OwnerId = .OwnerId
            If OwnerId < 1 OrElse OwnerId > UBound(Wanted) OrElse Wanted(OwnerId) <> 1 Then Continue For
            NextMembers(SymbolId) = FirstMembers(OwnerId): FirstMembers(OwnerId) = SymbolId: MemberCounts(OwnerId) += 1
        End With
    Next SymbolId
    ' Validate counts even below the threshold. A falsified small count must
    ' not silently hide a larger group. A method-only derived type can be zero.
    For SymbolId = 1 To UBound(Wanted)
        If Len(FailureText) Then Exit For
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "field count validation work budget exceeded": Exit For
        If Wanted(SymbolId) <> 1 Then Continue For
        If ContractSymbols(SymbolId).HasDeclaredFieldCount = 0 OrElse _
           MemberCounts(SymbolId) <> ContractSymbols(SymbolId).DeclaredFieldCount Then
            FailureText = "type has incomplete declared source-field membership": Exit For
        End If
        If MemberCounts(SymbolId) = 0 OrElse MemberCounts(SymbolId) < Options.StructFieldNameThreshold Then Wanted(SymbolId) = 0
    Next SymbolId
    For SymbolId = 1 To UBound(ContractSymbols)
        If Len(FailureText) Then Exit For
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "field rank validation work budget exceeded": Exit For
        With ContractSymbols(SymbolId)
            If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD OrElse .OriginText <> "source" Then Continue For
            Dim As LongInt OwnerId = .OwnerId
            If OwnerId < 1 OrElse OwnerId > UBound(Wanted) OrElse Wanted(OwnerId) <> 1 Then Continue For
            If .HasFieldArrayRank = 0 OrElse .FieldArrayRank <> .ArrayRank Then
                FailureText = "field lacks a consistent explicit array-rank receipt": Exit For
            End If
            Wanted(SymbolId) = 2
        End With
    Next SymbolId
    Dim As NameRepetitionDeclaration Names()
    ReDim Names(0 To UBound(ContractSymbols))
    RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "field canonical identity budget exceeded": Exit Do
        If Schema27Value(RowIndex, 5) = "canonical-symbol" Then _
            Aliases(Schema27Number(RowIndex, 2)) = Schema27Number(RowIndex, 4)
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("MR")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "field generated-name work budget exceeded": Exit Do
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(Schema27Value(RowIndex, 4), 12) = "declaration-" Then
            SymbolId = DeniedApiCanonical(Schema27Number(RowIndex, 2), Aliases(), WorkLeft)
            If SymbolId = 0 Then FailureText = "field generated declaration identity is unavailable": Exit Do
            If Wanted(SymbolId) Then Names(SymbolId).State = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount, BindingOrdinal
    Dim As Integer FileCount
    If Len(FailureText) = 0 Then DeniedVerifySources SourceBytes(), VerifiedFiles(), FileCount, ByteCount, WorkLeft, FailureText
    Dim As FormalSpanFinding OneSite(0 To 0)
    RowIndex = Schema27First("B")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1: BindingOrdinal += 1
        If WorkLeft < 0 Then FailureText = "field physical declaration work budget exceeded": Exit Do
        If Schema27Value(RowIndex, 2) <> "declaration" Then RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
        SymbolId = DeniedApiCanonical(Schema27Number(RowIndex, 1), Aliases(), WorkLeft)
        If SymbolId = 0 Then FailureText = "field physical declaration identity is unavailable": Exit Do
        If Wanted(SymbolId) = 0 OrElse Names(SymbolId).State = 1 Then RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
        If Wanted(SymbolId) = 2 AndAlso Names(ContractSymbols(SymbolId).OwnerId).State = 1 Then
            Names(SymbolId).State = 1
        ElseIf Schema27Find("MR", "binding", LTrim(Str(BindingOrdinal)), "name") > 0 Then
            Names(SymbolId).State = 1
        ElseIf Names(SymbolId).State <> 2 Then
            OneSite(0).NameText = ContractSymbols(SymbolId).NameText
            Dim As LongInt LocationRow = Schema27Find("LOC", "binding", LTrim(Str(BindingOrdinal)), "range")
            If DeniedNameAtLocation(LocationRow, 0, OneSite(), SourceBytes(), VerifiedFiles(), _
                FileCount, WorkLeft, FailureText, @Names(SymbolId).WrittenName) = 0 Then Exit Do
            If PolicyNormalizeName(Names(SymbolId).WrittenName, -1) = 0 Then FailureText = "field physical spelling is unsupported": Exit Do
            Names(SymbolId).Site = OneSite(0): Names(SymbolId).State = 2
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As FormalSpanFinding Pending()
    Dim As String Messages()
    Dim As Integer PendingCount
    ReDim Pending(0 To 31): ReDim Messages(0 To 31)
    For SymbolId = 1 To UBound(Wanted)
        If Len(FailureText) Then Exit For
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "field group work budget exceeded": Exit For
        If Wanted(SymbolId) <> 1 OrElse Names(SymbolId).State = 1 Then Continue For
        If Names(SymbolId).State <> 2 Then FailureText = "type lacks physical declaration evidence": Exit For
        Dim As LongInt MemberId = FirstMembers(SymbolId)
        Dim As Integer Generated, Exported, AllBoolean = -1
        Do While MemberId > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then FailureText = "field evidence budget exceeded": Exit Do
            If Names(MemberId).State = 1 Then Generated = -1
            If Names(MemberId).State = 0 Then FailureText = "field lacks physical declaration evidence": Exit Do
            With ContractSymbols(MemberId)
                ' FBC's scalar Boolean datatype is slot 1 in symbols/symb.bi.
                ' An explicit rank-zero receipt distinguishes it from arrays.
                If EnumIsScalarType(.DataTypeId, 1) = 0 OrElse .FieldArrayRank <> 0 Then AllBoolean = 0
            End With
            If Options.AvoidBreakingExportedApi AndAlso FieldNameExported(MemberId, WorkLeft) Then Exported = -1
            MemberId = NextMembers(MemberId)
        Loop
        If Len(FailureText) Then Exit For
        ' The Boolean exemption and any exported/generated member suppress only
        ' common-affix advice. Eligible individual fields remain independent.
        If Generated = 0 AndAlso Exported = 0 AndAlso AllBoolean = 0 AndAlso MemberCounts(SymbolId) > 1 Then
            Dim As String AffixText = FieldNameCommonAffix(FirstMembers(SymbolId), NextMembers(), Names(), WorkLeft)
            If Len(AffixText) Then
                Dim As String MessageText = "All declared fields of type '" + Names(SymbolId).WrittenName + "' share the whole-word " + _
                    AffixText + "; review whether the type already supplies that context."
                EnumNameStage SymbolId, MessageText, Names(), Pending(), Messages(), PendingCount
            End If
        End If
        MemberId = FirstMembers(SymbolId)
        Do While MemberId > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then FailureText = "individual field naming work budget exceeded": Exit Do
            If Names(MemberId).State = 2 AndAlso _
               (Options.AvoidBreakingExportedApi = 0 OrElse FieldNameExported(MemberId, WorkLeft) = 0) Then
                Dim As String RepeatKind = FieldNameTypeRepetition(Names(MemberId).WrittenName, Names(SymbolId).WrittenName, WorkLeft)
                If Len(RepeatKind) Then
                    Dim As String MessageText = "Field '" + Names(MemberId).WrittenName + "' repeats type '" + _
                        Names(SymbolId).WrittenName + "' as a " + RepeatKind + "; review the member API before renaming it."
                    EnumNameStage MemberId, MessageText, Names(), Pending(), Messages(), PendingCount
                End If
            End If
            MemberId = NextMembers(MemberId)
        Loop
    Next SymbolId
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "field word comparison work budget exceeded"
    If PendingCount > 0 AndAlso Len(FailureText) = 0 Then
        If PendingCount > WorkLeft \ _
           (CLngInt(FindingHashMaximumBucketCount) + PendingCount) Then _
            FailureText = "field naming publication budget exceeded"
    End If
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Slot As Integer = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            "FBL-DECL-026", Messages(Slot), "decl"
    Next Slot
End Sub

#EndIf
' end of fb_linter_field_names.bi
