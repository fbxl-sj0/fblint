' Project: fb-linter enum naming policies
' File: fb_linter_enum_names.bi
' Purpose: Review complete enum groups and their original declaration words.
' Responsibilities: Actual membership, public interfaces, thresholds and sites.
' This file intentionally does NOT infer enum membership, rename or renumber APIs.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_ENUM_NAMES_BI
#Define FB_LINTER_ENUM_NAMES_BI

' An accepted ASCII identifier has at most 128 characters, hence at most 128
' nonempty words. The extra slot keeps the bound independent of host width.
Const ENUM_NAME_WORD_LIMIT As Integer = 128

Function EnumNameUpper(ByVal Code As Integer) As Integer
    Return (Code >= Asc("A") AndAlso Code <= Asc("Z"))
End Function

Function EnumNameLower(ByVal Code As Integer) As Integer
    Return (Code >= Asc("a") AndAlso Code <= Asc("z"))
End Function

' Follow the upstream reverse camel-word boundary. Digits stay attached to
' their word; a trailing digit does not turn Foo1/Foo2 into a shared Foo affix.
' The compiler restricts identifiers to ASCII even in Unicode source files.
Function EnumNameWordStart(ByRef Text As String, ByVal FirstOffset As Integer) As Integer
    Dim As Integer LastOffset = Len(Text)
    If LastOffset = 0 OrElse EnumNameLower(Asc(Text, LastOffset)) = 0 Then Return LastOffset
    Dim As Integer Descending = -1
    For Offset As Integer = LastOffset - 2 To 0 Step -1
        If Offset < FirstOffset Then Exit For
        Dim As Integer Code = Asc(Text, Offset + 1)
        If Descending Then
            If EnumNameUpper(Code) Then
                Descending = 0: LastOffset = Offset
            ElseIf EnumNameLower(Code) = 0 Then
                Return LastOffset
            End If
        Else
            If EnumNameLower(Code) Then
                Descending = -1
            ElseIf EnumNameUpper(Code) Then
                LastOffset = Offset
            Else
                Return LastOffset
            End If
        End If
    Next Offset
    Return LastOffset
End Function

Sub EnumNameWords(ByRef WrittenName As String, Words() As String, ByRef Count As Integer, _
    ByRef WorkLeft As LongInt)
    Dim As String Text = NameRepetitionCamel(WrittenName)
    Dim As Integer FirstOffset, LastOffset = EnumNameWordStart(Text, 0)
    Count = 0
    Do
        WorkLeft -= Len(Text) + 1
        If WorkLeft < 0 Then Exit Sub
        If LastOffset > FirstOffset Then
            If Count >= ENUM_NAME_WORD_LIMIT Then WorkLeft = -1: Exit Sub
            Words(Count) = Mid(Text, FirstOffset + 1, LastOffset - FirstOffset)
            Count += 1
        End If
        If LastOffset >= Len(Text) Then Exit Do
        FirstOffset = LastOffset
        LastOffset = EnumNameWordStart(Text, FirstOffset + 1)
        If LastOffset <= FirstOffset Then WorkLeft = -1: Exit Sub
    Loop
End Sub

Function EnumNameExported(ByVal SymbolId As LongInt, ByRef WorkLeft As LongInt) As Integer
    Dim As LongInt Visits
    Do While SymbolId > 0
        WorkLeft -= 1: Visits += 1
        If WorkLeft < 0 OrElse SymbolId > UBound(ContractSymbols) OrElse Visits > UBound(ContractSymbols) Then
            WorkLeft = -1: Return -1
        End If
        With ContractSymbols(SymbolId)
            ' Public is the visibility fallback for locals too. A real body or
            ' lexical-scope owner makes a declaration non-exported regardless.
            If .ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse .ClassId = SYMBOL_POLICY_SCOPE_CLASS OrElse _
               .StorageText = "local" OrElse .VisibilityText <> "public" Then Return 0
            SymbolId = .OwnerId
        End With
    Loop
    Return -1
End Function

Function EnumNameCandidate(ByVal SymbolId As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    With ContractSymbols(SymbolId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_ENUM OrElse .OriginText <> "source" OrElse _
           (.Attributes And ENUM_SYMBOL_ANONYMOUS) <> 0 OrElse Len(.NameText) = 0 Then Return 0
        If DeniedNameForeignOwner(SymbolId, WorkLeft) Then Return 0
        If Options.AvoidBreakingExportedApi AndAlso EnumNameExported(SymbolId, WorkLeft) Then Return 0
        ' FBC rejects empty enum bodies. Zero here is missing retained U data,
        ' not proof that the group is below the configured threshold.
        If .EnumElementCount < 1 Then FailureText = "enum declared member count is unavailable": Return 0
        If .EnumElementCount < Options.EnumVariantNameThreshold Then Return 0
    End With
    Return -1
End Function

Function EnumNameTypeRepetition(ByRef ItemName As String, ByRef EnumName As String, _
    ByRef WorkLeft As LongInt) As String
    Dim As String ItemCamel = NameRepetitionCamel(ItemName)
    Dim As String EnumCamel = NameRepetitionCamel(EnumName)
    Dim As Integer PrefixHit, SuffixHit
    WorkLeft -= Len(ItemCamel) + Len(EnumCamel) + 1
    If WorkLeft < 0 OrElse Len(EnumCamel) = 0 Then Return ""
    If Len(ItemCamel) >= Len(EnumCamel) + 2 AndAlso _
       UCase(Left(ItemCamel, Len(EnumCamel))) = UCase(EnumCamel) Then
        Dim As Integer AfterCode = Asc(ItemCamel, Len(EnumCamel) + 1)
        Dim As Integer NextCode = Asc(ItemCamel, Len(EnumCamel) + 2)
        PrefixHit = (EnumNameLower(AfterCode) = 0 AndAlso (NextCode < Asc("0") OrElse NextCode > Asc("9")))
    End If
    If Len(ItemCamel) >= Len(EnumCamel) Then SuffixHit = (UCase(Right(ItemCamel, Len(EnumCamel))) = UCase(EnumCamel))
    If PrefixHit AndAlso SuffixHit Then Return "prefix and suffix"
    If PrefixHit Then Return "prefix"
    If SuffixHit Then Return "suffix"
    Return ""
End Function

Function EnumNameCommonAffix(ByVal FirstMember As LongInt, NextMembers() As LongInt, _
    Names() As NameRepetitionDeclaration, ByRef WorkLeft As LongInt) As String
    Dim As String Words(0 To ENUM_NAME_WORD_LIMIT), PrefixWords(0 To ENUM_NAME_WORD_LIMIT), SuffixWords(0 To ENUM_NAME_WORD_LIMIT)
    Dim As Integer WordCount, PrefixCount, SuffixCount, FirstSeen, HasPrefix
    Dim As LongInt SymbolId = FirstMember
    Do While SymbolId > 0
        EnumNameWords Names(SymbolId).WrittenName, Words(), WordCount, WorkLeft
        If WorkLeft < 0 OrElse WordCount <= 1 Then Return ""
        If FirstSeen = 0 Then
            PrefixCount = WordCount: SuffixCount = WordCount: FirstSeen = -1
            For Slot As Integer = 0 To WordCount - 1
                PrefixWords(Slot) = Words(Slot): SuffixWords(Slot) = Words(WordCount - Slot - 1)
            Next Slot
        Else
            If PrefixCount > WordCount Then PrefixCount = WordCount
            If SuffixCount > WordCount Then SuffixCount = WordCount
            For Slot As Integer = 0 To PrefixCount - 1
                WorkLeft -= Len(PrefixWords(Slot)) + Len(Words(Slot)) + 1
                If UCase(PrefixWords(Slot)) <> UCase(Words(Slot)) Then PrefixCount = Slot: Exit For
            Next Slot
            For Slot As Integer = 0 To SuffixCount - 1
                WorkLeft -= Len(SuffixWords(Slot)) + Len(Words(WordCount - Slot - 1)) + 1
                If UCase(SuffixWords(Slot)) <> UCase(Words(WordCount - Slot - 1)) Then SuffixCount = Slot: Exit For
            Next Slot
        End If
        If WorkLeft < 0 Then Return ""
        SymbolId = NextMembers(SymbolId)
    Loop
    Dim As String AffixText
    For Slot As Integer = 0 To PrefixCount - 1
        If PrefixWords(Slot) <> "" AndAlso PrefixWords(Slot) <> "_" Then HasPrefix = -1
        AffixText += PrefixWords(Slot)
    Next Slot
    If HasPrefix Then Return "prefix '" + AffixText + "'"
    AffixText = ""
    For Slot As Integer = SuffixCount - 1 To 0 Step -1
        AffixText += SuffixWords(Slot)
    Next Slot
    If Len(AffixText) Then Return "suffix '" + AffixText + "'"
    Return ""
End Function

Sub EnumNameStage(ByVal SymbolId As LongInt, ByRef MessageText As String, Names() As NameRepetitionDeclaration, _
    Pending() As FormalSpanFinding, Messages() As String, ByRef Count As Integer)
    If Count > UBound(Pending) Then
        ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2): ReDim Preserve Messages(0 To UBound(Pending))
    End If
    Pending(Count) = Names(SymbolId).Site: Messages(Count) = MessageText: Count += 1
End Sub

' -------------------------------------------------------------------------
' Complete membership and physical declaration evidence before publication
' -------------------------------------------------------------------------

Sub RunEnumNameChecks(ByRef RootPath As String)
    ' Rejected or unsupported models already have a semantic availability
    ' outcome. Ownership checks apply only to an accepted native model.
    If FblintCompilerIsAuthoritative() = 0 OrElse Schema27FactsComplete = 0 Then Exit Sub
    If SemanticEnumNameRulesEnabled() = 0 OrElse Options.SemanticAnalysis = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 OrElse ContractFactsComplete = 0 Then
        If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
            RecordAnalysisFailure "fb-linter: enum names require complete compiler ownership for " + RootPath
        Exit Sub
    End If
    Dim As LongInt WorkLeft = DENIED_API_WORK_LIMIT, SymbolId, RowIndex, GroupCount
    Dim As String FailureText
    Dim As LongInt Wanted(), FirstMembers(), NextMembers(), MemberCounts(), Aliases()
    Dim As NameRepetitionDeclaration Names()
    ReDim Wanted(0 To UBound(ContractSymbols)): ReDim FirstMembers(0 To UBound(ContractSymbols))
    ReDim NextMembers(0 To UBound(ContractSymbols)): ReDim MemberCounts(0 To UBound(ContractSymbols))
    ReDim Aliases(0 To UBound(ContractSymbols)): ReDim Names(0 To UBound(ContractSymbols))
    For SymbolId = 1 To UBound(ContractSymbols)
        WorkLeft -= 1
        If EnumNameCandidate(SymbolId, WorkLeft, FailureText) Then Wanted(SymbolId) = 1: GroupCount += 1
        If Len(FailureText) Then Exit For
        If WorkLeft < 0 Then FailureText = "enum naming ancestry is cyclic or work is exhausted": Exit For
    Next SymbolId
    If GroupCount = 0 AndAlso Len(FailureText) = 0 Then Exit Sub
    For SymbolId = 1 To UBound(ContractSymbols)
        If Len(FailureText) Then Exit For
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "enum membership work budget exceeded": Exit For
        With ContractSymbols(SymbolId)
            If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_CONST OrElse _
               EnumIsScalarType(.DataTypeId, FBLINT_SEMANTIC_FBC_DATATYPE_ENUM) = 0 Then Continue For
            Dim As LongInt EnumId = .SubTypeId
            If EnumId < 1 OrElse EnumId > UBound(Wanted) Then Continue For
            ' Imported names and ordinary Const aliases can have this subtype;
            ' only actual enum ownership proves an accepted declaration member.
            If Wanted(EnumId) <> 1 OrElse .OwnerId <> EnumId Then Continue For
            Wanted(SymbolId) = 2: NextMembers(SymbolId) = FirstMembers(EnumId)
            FirstMembers(EnumId) = SymbolId: MemberCounts(EnumId) += 1
        End With
    Next SymbolId
    RowIndex = Schema27First("H")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "enum canonical identity budget exceeded": Exit Do
        If Schema27Value(RowIndex, 5) = "canonical-symbol" Then _
            Aliases(Schema27Number(RowIndex, 2)) = Schema27Number(RowIndex, 4)
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("MR")
    Do While RowIndex > 0 AndAlso Len(FailureText) = 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "enum generated-name work budget exceeded": Exit Do
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(Schema27Value(RowIndex, 4), 12) = "declaration-" Then
            SymbolId = DeniedApiCanonical(Schema27Number(RowIndex, 2), Aliases(), WorkLeft)
            If SymbolId = 0 Then FailureText = "enum generated declaration identity is unavailable": Exit Do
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
        If WorkLeft < 0 Then FailureText = "enum physical declaration work budget exceeded": Exit Do
        If Schema27Value(RowIndex, 2) <> "declaration" Then RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
        SymbolId = DeniedApiCanonical(Schema27Number(RowIndex, 1), Aliases(), WorkLeft)
        If SymbolId = 0 Then FailureText = "enum physical declaration identity is unavailable": Exit Do
        If Wanted(SymbolId) = 0 OrElse Names(SymbolId).State = 1 Then RowIndex = Schema27Rows(RowIndex).NextTag: Continue Do
        If Wanted(SymbolId) = 2 AndAlso Names(ContractSymbols(SymbolId).SubTypeId).State = 1 Then
            Names(SymbolId).State = 1
        ElseIf Schema27Find("MR", "binding", LTrim(Str(BindingOrdinal)), "name") > 0 Then
            Names(SymbolId).State = 1
        ElseIf Names(SymbolId).State <> 2 Then
            OneSite(0).NameText = ContractSymbols(SymbolId).NameText
            Dim As LongInt LocationRow = Schema27Find("LOC", "binding", LTrim(Str(BindingOrdinal)), "range")
            If DeniedNameAtLocation(LocationRow, 0, OneSite(), SourceBytes(), VerifiedFiles(), _
                FileCount, WorkLeft, FailureText, @Names(SymbolId).WrittenName) = 0 Then Exit Do
            If PolicyNormalizeName(Names(SymbolId).WrittenName, -1) = 0 Then
                FailureText = "enum physical spelling is unsupported": Exit Do
            End If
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
        If WorkLeft < 0 Then FailureText = "enum group work budget exceeded": Exit For
        If Wanted(SymbolId) <> 1 OrElse Names(SymbolId).State = 1 Then Continue For
        If MemberCounts(SymbolId) <> ContractSymbols(SymbolId).EnumElementCount OrElse MemberCounts(SymbolId) = 0 Then
            FailureText = "enum group has incomplete actual member ownership": Exit For
        End If
        If Names(SymbolId).State <> 2 Then FailureText = "enum lacks physical declaration evidence": Exit For
        Dim As LongInt MemberId = FirstMembers(SymbolId)
        Dim As Integer Generated
        Do While MemberId > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then FailureText = "enum member evidence budget exceeded": Exit Do
            If Names(MemberId).State = 1 Then Generated = -1
            If Names(MemberId).State = 0 Then FailureText = "enum member lacks physical declaration evidence": Exit Do
            MemberId = NextMembers(MemberId)
        Loop
        If Generated OrElse Len(FailureText) Then Continue For
        Dim As String AffixText = EnumNameCommonAffix(FirstMembers(SymbolId), NextMembers(), Names(), WorkLeft)
        If Len(AffixText) Then
            Dim As String MessageText = "All members of enum '" + Names(SymbolId).WrittenName + "' share the whole-word " + _
                AffixText + "; review whether the enum already supplies that context."
            EnumNameStage SymbolId, MessageText, Names(), Pending(), Messages(), PendingCount
        End If
        MemberId = FirstMembers(SymbolId)
        Do While MemberId > 0
            WorkLeft -= 1
            If WorkLeft < 0 Then FailureText = "enum member naming work budget exceeded": Exit Do
            Dim As String RepeatKind = EnumNameTypeRepetition(Names(MemberId).WrittenName, Names(SymbolId).WrittenName, WorkLeft)
            If Len(RepeatKind) Then
                Dim As String MessageText = "Enum member '" + Names(MemberId).WrittenName + "' repeats enum '" + _
                    Names(SymbolId).WrittenName + "' as a " + RepeatKind + "; review the qualified API before renaming it."
                EnumNameStage MemberId, MessageText, Names(), Pending(), Messages(), PendingCount
            End If
            MemberId = NextMembers(MemberId)
        Loop
    Next SymbolId
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "enum word comparison work budget exceeded"
    If PendingCount > 0 AndAlso Len(FailureText) = 0 Then
        If PendingCount > WorkLeft \ _
           (CLngInt(FindingHashMaximumBucketCount) + PendingCount) Then _
            FailureText = "enum naming publication budget exceeded"
    End If
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    ConstantSourceSuppressionCount = 0
    ReDim ConstantSuppressionSources(0 To INITIAL_ARRAY_CAPACITY - 1)
    ReDim ConstantSourceSuppressions(0 To INITIAL_ARRAY_CAPACITY - 1)
    For Slot As Integer = 0 To PendingCount - 1
        ConstantReportAt Pending(Slot).Path, Pending(Slot).LineNumber, Pending(Slot).ColumnNumber, _
            "FBL-ENUM-006", Messages(Slot), "enum"
    Next Slot
End Sub

#EndIf
' end of fb_linter_enum_names.bi
