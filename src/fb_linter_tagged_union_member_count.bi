''
'' Project: fb-linter compiler-backed UDT policies
'' File: fb_linter_tagged_union_member_count.bi
'' Purpose: Compare structural tagged-union alternatives and enum tags.
'' Responsibilities: Exact type relationships, distinct values and options.
'' This file intentionally does NOT infer runtime tag-to-member correspondence,
'' rewrite layouts, renumber enums or treat union access as invalid by itself.
''
#Ifndef FB_LINTER_TAGGED_UNION_MEMBER_COUNT_BI
#Define FB_LINTER_TAGGED_UNION_MEMBER_COUNT_BI

Const TAGGED_UNION_WORK_LIMIT As LongInt = 64000000
Const TAGGED_UNION_MEMORY_LIMIT As LongInt = 256 * 1024 * 1024
Const TAGGED_UNION_SITE_LIMIT As LongInt = 100000

Type TaggedUnionFinding
    Site As FormalSpanFinding
    MessageText As String
End Type

'' -------------------------------------------------------------------------
'' Configuration
'' -------------------------------------------------------------------------

Function TaggedUnionAffixList(ByRef OptionName As String, _
    ByRef TextValue As String) As String
    If Len(TextValue) > 4096 Then
        Print "fb-linter: "; OptionName; " exceeds 4096 bytes"
        End 2
    End If
    If Len(TextValue) = 0 Then Return ""

    Dim As String ResultText, ItemText
    Dim As Integer StartAt = 1, EndAt
    Do While StartAt <= Len(TextValue)
        EndAt = InStr(StartAt, TextValue, ";")
        If EndAt = 0 Then EndAt = Len(TextValue) + 1
        ItemText = Trim(Mid(TextValue, StartAt, EndAt - StartAt))
        If Len(ItemText) < 1 OrElse Len(ItemText) > 128 Then
            Print "fb-linter: "; OptionName; _
                " requires nonempty affixes of at most 128 characters"
            End 2
        End If
        For Offset As Integer = 1 To Len(ItemText)
            Dim As Integer Code = Asc(ItemText, Offset)
            If (Code >= Asc("A") AndAlso Code <= Asc("Z")) OrElse _
               (Code >= Asc("a") AndAlso Code <= Asc("z")) OrElse _
               (Code >= Asc("0") AndAlso Code <= Asc("9")) OrElse _
               Code = Asc("_") OrElse Code = Asc(".") Then Continue For
            Print "fb-linter: "; OptionName; _
                " accepts identifier affixes separated by semicolons"
            End 2
        Next Offset
        If Len(ResultText) Then ResultText += ";"
        ResultText += ItemText
        StartAt = EndAt + 1
    Loop
    Return ResultText
End Function

Sub TaggedUnionValidateOptions()
    If Options.TaggedUnionCountingEnumHeuristic = 0 AndAlso _
       (Options.TaggedUnionCountingPrefixesSet OrElse _
        Options.TaggedUnionCountingSuffixesSet) Then
        Print "fb-linter: tagged-union counting prefixes/suffixes require the counting-enum heuristic"
        End 2
    End If
End Sub

Private Function TaggedUnionAffixMatches(ByRef IdentifierText As String, _
    ByRef AffixText As String, ByVal PrefixMode As Integer) As Integer
    Dim As String FoldedIdentifier = LCase(IdentifierText)
    Dim As Integer StartAt = 1, EndAt
    Do While StartAt <= Len(AffixText)
        EndAt = InStr(StartAt, AffixText, ";")
        If EndAt = 0 Then EndAt = Len(AffixText) + 1
        Dim As String OneAffix = LCase(Mid(AffixText, StartAt, EndAt - StartAt))
        If Len(OneAffix) <= Len(FoldedIdentifier) Then
            If PrefixMode Then
                If Left(FoldedIdentifier, Len(OneAffix)) = OneAffix Then Return -1
            Else
                If Right(FoldedIdentifier, Len(OneAffix)) = OneAffix Then Return -1
            End If
        End If
        StartAt = EndAt + 1
    Loop
    Return 0
End Function

'' -------------------------------------------------------------------------
'' Canonical structural relationships
'' -------------------------------------------------------------------------

Private Function TaggedUnionGroupMap(Groups() As EnumDeclarationInput, _
    ByVal GroupCount As LongInt, GroupByEnum() As Long, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ReDim GroupByEnum(0 To UBound(ContractSymbols))
    For GroupSlot As LongInt = 1 To GroupCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "tagged-union enum group budget exceeded": Return 0
        Dim As LongInt EnumId = EnumCanonicalSymbolId( _
            Schema27Number(Groups(GroupSlot).SymbolRow, 1))
        If EnumId < 1 OrElse EnumId > UBound(GroupByEnum) Then
            FailureText = "tagged-union enum identity is unavailable": Return 0
        End If
        If GroupByEnum(EnumId) = 0 Then GroupByEnum(EnumId) = CLng(GroupSlot)
    Next GroupSlot
    Return -1
End Function

Private Function TaggedUnionCandidate(ByVal TypeId As LongInt, _
    ByRef EnumId As LongInt, ByRef UnionId As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    EnumId = 0: UnionId = 0
    If TypeId < 1 OrElse TypeId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(TypeId)
        If .CanonicalId <> TypeId OrElse _
           .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT OrElse _
           .IsUnion OrElse .OriginText <> "source" Then Return 0
        If .HasDeclaredFieldCount = 0 OrElse _
           Schema27Value(Schema27Find("K", "symbol", LTrim(Str(TypeId)), _
               "layout-finalized"), 4) <> "1" Then
            FailureText = "tagged-union root field closure is unavailable": Return 0
        End If
    End With

    Dim As Integer EnumFields, UnionFields
    For Ordinal As LongInt = 1 To ContractSymbols(TypeId).DeclaredFieldCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "tagged-union field budget exceeded": Return 0
        Dim As LongInt FieldId = EnumCanonicalSymbolId( _
            AggregateDeclaredFieldId(TypeId, Ordinal))
        If FieldId < 1 OrElse FieldId > UBound(ContractSymbols) Then
            FailureText = "tagged-union direct field identity is unavailable": Return 0
        End If
        With ContractSymbols(FieldId)
            If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD OrElse _
               .OwnerId <> TypeId OrElse .OriginText <> "source" OrElse _
               .HasFieldArrayRank = 0 Then
                FailureText = "tagged-union direct field shape is unavailable": Return 0
            End If
            If .FieldArrayRank <> 0 Then Continue For
            Dim As LongInt FieldType = EnumCanonicalSymbolId(.SubTypeId)
            If EnumIsScalarType(.DataTypeId, FBLINT_SEMANTIC_FBC_DATATYPE_ENUM) Then
                If FieldType > 0 AndAlso _
                   ContractSymbols(FieldType).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_ENUM AndAlso _
                   ContractSymbols(FieldType).OriginText = "source" Then
                    EnumFields += 1: EnumId = FieldType
                End If
            ElseIf FieldType > 0 Then
                ' The compiler datatype number can change between producers.
                ' The union symbol carries its own base type; compare against
                ' that identity and reject pointer-qualified fields.
                If ContractSymbols(FieldType).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT AndAlso _
                   ContractSymbols(FieldType).IsUnion AndAlso _
                   ContractSymbols(FieldType).OriginText = "source" AndAlso _
                   EnumIsScalarType(.DataTypeId, _
                       ContractSymbols(FieldType).DataTypeId And &H1F) Then
                    UnionFields += 1: UnionId = FieldType
                End If
            End If
        End With
    Next Ordinal
    If EnumFields <> 1 OrElse UnionFields <> 1 Then Return 0

    With ContractSymbols(UnionId)
        If .HasDeclaredFieldCount = 0 OrElse _
           Schema27Value(Schema27Find("K", "symbol", LTrim(Str(UnionId)), _
               "layout-finalized"), 4) <> "1" Then
            FailureText = "tagged-union payload field closure is unavailable": Return 0
        End If
        For Ordinal As LongInt = 1 To .DeclaredFieldCount
            WorkLeft -= 1
            If WorkLeft < 0 Then FailureText = "tagged-union payload budget exceeded": Return 0
            If AggregateDeclaredFieldId(UnionId, Ordinal) = 0 Then
                FailureText = "tagged-union payload membership is incomplete": Return 0
            End If
        Next Ordinal
    End With
    Return -1
End Function

Private Function TaggedUnionTagCount(ByVal EnumId As LongInt, _
    GroupByEnum() As Long, Groups() As EnumDeclarationInput, _
    Inputs() As EnumElementInput, ByRef CountingMemberId As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As LongInt
    CountingMemberId = 0
    If EnumId < 1 OrElse EnumId > UBound(EnumSummaries) OrElse _
       EnumId > UBound(GroupByEnum) OrElse GroupByEnum(EnumId) < 1 Then
        FailureText = "tagged-union enum declaration is unavailable": Return -1
    End If
    With EnumSummaries(EnumId)
        If .Complete = 0 OrElse .ValueCount < 1 OrElse _
           .FirstValue < 0 OrElse .FirstValue + .ValueCount > EnumValueCount Then
            FailureText = "tagged-union enum value closure is incomplete": Return -1
        End If
        Dim As LongInt DistinctCount
        Dim As String PreviousValue
        For SortedSlot As LongInt = .FirstValue To .FirstValue + .ValueCount - 1
            WorkLeft -= 1
            If WorkLeft < 0 Then FailureText = "tagged-union value budget exceeded": Return -1
            Dim As LongInt ValueSlot = EnumValueOrder(SortedSlot)
            If ValueSlot < 0 OrElse ValueSlot >= EnumValueCount OrElse _
               EnumValues(ValueSlot).EnumId <> EnumId Then
                FailureText = "tagged-union sorted value identity is inconsistent": Return -1
            End If
            If DistinctCount = 0 OrElse _
               EnumValues(ValueSlot).ValueText <> PreviousValue Then
                DistinctCount += 1
                PreviousValue = EnumValues(ValueSlot).ValueText
            End If
        Next SortedSlot
        If Options.TaggedUnionCountingEnumHeuristic = 0 Then Return DistinctCount

        Dim As LongInt GroupSlot = GroupByEnum(EnumId)
        If GroupSlot > UBound(Groups) OrElse Groups(GroupSlot).Count < 1 Then
            FailureText = "tagged-union final enumerator is unavailable": Return -1
        End If
        Dim As LongInt InputSlot = Groups(GroupSlot).Offset + Groups(GroupSlot).Count
        If InputSlot < 1 OrElse InputSlot > UBound(Inputs) Then
            FailureText = "tagged-union final enumerator index is invalid": Return -1
        End If
        Dim As LongInt MemberId = EnumCanonicalSymbolId( _
            Schema27Number(Inputs(InputSlot).SymbolRow, 1))
        If MemberId < 1 OrElse MemberId > UBound(ContractSymbols) OrElse _
           ContractSymbols(MemberId).SubTypeId <> EnumId Then
            FailureText = "tagged-union final enumerator identity is invalid": Return -1
        End If
        Dim As String MemberName = ContractSymbols(MemberId).NameText
        Dim As Integer CountingName = _
            TaggedUnionAffixMatches(MemberName, _
                Options.TaggedUnionCountingPrefixes, -1) OrElse _
            TaggedUnionAffixMatches(MemberName, _
                Options.TaggedUnionCountingSuffixes, 0)
        If CountingName Then
            Dim As String LastValue = EnumTargetValue( _
                ContractSymbols(MemberId).ConstantKey)
            If Len(LastValue) = 0 Then
                FailureText = "tagged-union final enumerator value is unavailable": Return -1
            End If
            If LastValue = LTrim(Str(DistinctCount - 1)) Then
                CountingMemberId = MemberId
                Return DistinctCount - 1
            End If
        End If
        Return DistinctCount
    End With
End Function

'' -------------------------------------------------------------------------
'' Physical sites and atomic publication
'' -------------------------------------------------------------------------

Private Function TaggedUnionSite(ByRef InputValue As TypeDeclarationSpelling, _
    ByRef Site As FormalSpanFinding, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As LongInt LocationRow = InputValue.LocationRow
    If InputValue.MacroId > 0 Then
        Dim As String MacroName
        If DeniedApiMacroSite(InputValue.MacroId, LocationRow, MacroName, _
            WorkLeft, FailureText) = 0 Then Return 0
    End If
    Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
    Dim As LongInt LineValue = Schema27Number(LocationRow, 5)
    Dim As LongInt ColumnValue = Schema27Number(LocationRow, 6)
    If Schema27Value(LocationRow, 11) <> "mapped" OrElse FileRow = 0 OrElse _
       LineValue < 1 OrElse LineValue > CONSTRUCT_METRIC_POSITION_LIMIT OrElse _
       ColumnValue < 0 OrElse ColumnValue >= CONSTRUCT_METRIC_POSITION_LIMIT Then
        FailureText = "tagged-union type has no physical declaration origin": Return 0
    End If
    Site.Path = Schema27Value(FileRow, 2)
    Site.LineNumber = CInt(LineValue)
    Site.ColumnNumber = CInt(ColumnValue + 1)
    Site.NameText = InputValue.WrittenName
    Return -1
End Function

Private Function TaggedUnionDisplayName(ByVal SymbolId As LongInt, _
    WrittenNames() As String) As String
    If SymbolId > 0 AndAlso SymbolId <= UBound(WrittenNames) AndAlso _
       Len(WrittenNames(SymbolId)) Then Return WrittenNames(SymbolId)
    If SymbolId > 0 AndAlso SymbolId <= UBound(ContractSymbols) Then _
        Return ContractSymbols(SymbolId).NameText
    Return "<unknown>"
End Function

Sub RunTaggedUnionMemberCountChecks(ByRef RootPath As String)
    Const RuleId As String = "FBL-UDT-003"
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled(RuleId, "udt") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse _
       ContractFactsComplete = 0 OrElse _
       CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: tagged-union member counts require complete compiler facts for " + RootPath
        Exit Sub
    End If

    Dim As String Capabilities(0 To 2) = {"type-declaration-spellings", _
        "aggregate-field-order", "enum-declaration-inputs"}
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        For CapabilitySlot As Integer = 0 To UBound(Capabilities)
            If ExpressionReceiptCapability(ModuleOrdinal, _
                Capabilities(CapabilitySlot)) = 0 Then
                RecordAnalysisFailure "fb-linter: tagged-union " + _
                    Capabilities(CapabilitySlot) + " facts are unavailable for " + RootPath
                Exit Sub
            End If
        Next CapabilitySlot
    Next ModuleOrdinal

    Dim As LongInt WorkLeft = TAGGED_UNION_WORK_LIMIT
    '' Index builders retain several row references and strings, while the
    '' consumer adds two symbol-sized lookup tables and staged findings.
    '' Charge conservative fixed storage before any rule-owned allocation.
    Dim As LongInt MemoryLeft = TAGGED_UNION_MEMORY_LIMIT - _
        CLngInt(Schema27RowCount) * 256 - _
        CLngInt(UBound(ContractSymbols) + 1) * 128
    If MemoryLeft < 0 Then
        RecordAnalysisFailure "fb-linter: tagged-union scratch memory limit exceeded for " + RootPath
        Exit Sub
    End If
    Dim As String FailureText
    If Schema27ValidateAggregateFields() = 0 Then _
        FailureText = "tagged-union aggregate membership is incomplete"

    Dim As TypeDeclarationSpelling TypeInputs()
    Dim As LongInt TypeInputCount
    If Len(FailureText) = 0 AndAlso _
       IndexTypeDeclarationSpellings(TypeInputs(), TypeInputCount) = 0 Then _
        FailureText = "tagged-union type spelling coverage is incomplete"

    Dim As EnumDeclarationInput Groups()
    Dim As EnumElementInput EnumInputs()
    Dim As LongInt GroupCount, EnumInputCount
    If Len(FailureText) = 0 AndAlso _
       IndexEnumDeclarations(Groups(), GroupCount, EnumInputs(), _
           EnumInputCount) = 0 Then _
        FailureText = "tagged-union enum declaration coverage is incomplete"
    If Len(FailureText) = 0 AndAlso _
       EnumBuildValueIndex(Groups(), GroupCount, EnumInputs(), _
           EnumInputCount, WorkLeft) = 0 Then _
        FailureText = "tagged-union enum values are incomplete"

    Dim As Long GroupByEnum()
    If Len(FailureText) = 0 Then _
        TaggedUnionGroupMap Groups(), GroupCount, GroupByEnum(), _
            WorkLeft, FailureText
    If Len(FailureText) Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    Dim As String WrittenNames()
    ReDim WrittenNames(0 To UBound(ContractSymbols))
    For InputSlot As LongInt = 1 To TypeInputCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "tagged-union spelling budget exceeded": Exit For
        Dim As LongInt SymbolId = EnumCanonicalSymbolId( _
            Schema27Number(TypeInputs(InputSlot).SymbolRow, 1))
        If SymbolId > 0 AndAlso Len(WrittenNames(SymbolId)) = 0 Then _
            WrittenNames(SymbolId) = TypeInputs(InputSlot).WrittenName
    Next InputSlot

    Dim As String SourceBytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt VerifiedFiles(0 To FORMAL_SPAN_FILE_LIMIT), ByteCount
    Dim As Integer FileCount
    If Len(FailureText) = 0 AndAlso _
       DeniedVerifySources(SourceBytes(), VerifiedFiles(), FileCount, ByteCount, _
           WorkLeft, FailureText) = 0 Then FailureText = "tagged-union " + FailureText

    Dim As TaggedUnionFinding Pending()
    Dim As LongInt PendingCount
    ReDim Pending(0 To 31)
    For InputSlot As LongInt = 1 To TypeInputCount
        If Len(FailureText) Then Exit For
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "tagged-union candidate budget exceeded": Exit For
        If TypeInputs(InputSlot).KindText <> "type" Then Continue For
        Dim As LongInt TypeId = EnumCanonicalSymbolId( _
            Schema27Number(TypeInputs(InputSlot).SymbolRow, 1))
        Dim As LongInt EnumId, UnionId
        If TaggedUnionCandidate(TypeId, EnumId, UnionId, WorkLeft, _
            FailureText) = 0 Then Continue For
        Dim As LongInt CountingMemberId
        Dim As LongInt TagCount = TaggedUnionTagCount(EnumId, GroupByEnum(), _
            Groups(), EnumInputs(), CountingMemberId, WorkLeft, FailureText)
        If Len(FailureText) Then Exit For
        Dim As LongInt MemberCount = ContractSymbols(UnionId).DeclaredFieldCount
        If MemberCount <= TagCount AndAlso _
           (Options.TaggedUnionStrict = 0 OrElse MemberCount >= TagCount) Then _
            Continue For
        If PendingCount >= TAGGED_UNION_SITE_LIMIT Then
            FailureText = "tagged-union finding limit exceeded": Exit For
        End If
        If PendingCount > UBound(Pending) Then _
            ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
        If TaggedUnionSite(TypeInputs(InputSlot), Pending(PendingCount).Site, _
            WorkLeft, FailureText) = 0 Then Exit For

        Dim As String EnumName = TaggedUnionDisplayName(EnumId, WrittenNames())
        Dim As String UnionName = TaggedUnionDisplayName(UnionId, WrittenNames())
        Dim As String MessageText = "Type '" + TypeInputs(InputSlot).WrittenName + _
            "' structurally pairs enum '" + EnumName + "' (" + _
            LTrim(Str(TagCount)) + " distinct tags) with union '" + UnionName + _
            "' (" + LTrim(Str(MemberCount)) + " direct data members). "
        If MemberCount > TagCount Then
            MessageText += "The payload has more alternatives than tags; add a real tag or remove/merge an alternative after verifying the runtime mapping. "
        Else
            MessageText += "Strict mode found more tags than payload alternatives; verify reserved or unused states and the runtime mapping. "
        End If
        If CountingMemberId > 0 Then
            MessageText += "Final enumerator '" + _
                TaggedUnionDisplayName(CountingMemberId, WrittenNames()) + _
                "' is treated as an auxiliary count marker by the configured case-insensitive heuristic. "
        End If
        MessageText += "No automatic enum or binary-layout rewrite is offered."
        Dim As LongInt PublicationBytes = Len(MessageText) + _
            Len(Pending(PendingCount).Site.Path) + _
            2 * SizeOf(TaggedUnionFinding)
        If PublicationBytes > MemoryLeft Then
            FailureText = "tagged-union publication memory limit exceeded": Exit For
        End If
        MemoryLeft -= PublicationBytes: WorkLeft -= PublicationBytes
        Pending(PendingCount).MessageText = MessageText
        PendingCount += 1
    Next InputSlot
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then _
        FailureText = "tagged-union work budget exceeded"
    If Len(FailureText) Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    BeginFindingPublicationPlan WorkLeft
    For FindingSlot As LongInt = 0 To PendingCount - 1
        With Pending(FindingSlot)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, _
                .Site.ColumnNumber, RuleId, .MessageText) = 0 Then Exit For
        End With
    Next FindingSlot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: tagged-union publication budget exceeded for " + RootPath
        Exit Sub
    End If
    ConstantInitializeReporting
    For FindingSlot As LongInt = 0 To PendingCount - 1
        With Pending(FindingSlot)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, _
                RuleId, .MessageText, "udt"
        End With
    Next FindingSlot
End Sub

#EndIf
'' end of fb_linter_tagged_union_member_count.bi
