' Project: fb-linter object representation policy
' File: fb_linter_suspicious_memcmp.bi
' Purpose: Detect full-object memcmp calls whose values lack unique byte forms.
' Responsibilities: Prove C API identity, compared size and recursive layout.
' This file intentionally does NOT match procedure names, inspect partial byte
' comparisons, compare runtime values, or replace value/member comparisons.
'
' This rule supersedes the retired blanket FBL-MEM-005 behavior. A call is
' considered only when the compiler selected the external C memcmp function.
' The recursive predicate follows Clang's unique-object-representation model:
' integral values and pointers are unique, floating and string values are not,
' records must have no gaps, and every nested member must itself be unique.
#Ifndef FB_LINTER_SUSPICIOUS_MEMCMP_BI
#Define FB_LINTER_SUSPICIOUS_MEMCMP_BI

Const SUSPICIOUS_MEMCMP_RULE_ID As String = "FBL-MEM-005"
Const SUSPICIOUS_MEMCMP_WORK_LIMIT As LongInt = 32000000
Const SUSPICIOUS_MEMCMP_DEPTH_LIMIT As Integer = 64
Const SUSPICIOUS_MEMCMP_MAX_VALUE As LongInt = &H7FFFFFFF
Const SUSPICIOUS_MEMCMP_POINTER_MASK As LongInt = &H1E0
Const SUSPICIOUS_MEMCMP_TYPE_MASK As LongInt = 31
Const SUSPICIOUS_MEMCMP_QUALIFIED_TYPE_MASK As LongInt = &H1FF
Const SUSPICIOUS_MEMCMP_TYPE_UDT As LongInt = 20
Const SUSPICIOUS_MEMCMP_UNKNOWN As Integer = 0
Const SUSPICIOUS_MEMCMP_UNIQUE As Integer = 1
Const SUSPICIOUS_MEMCMP_NONUNIQUE As Integer = 2

Type SuspiciousMemcmpArrayInfo
    RankValue As LongInt
    RowCount As LongInt
    DimensionMask As LongInt
    ElementCount As LongInt
    Supported As Integer
    LowerBounds(0 To 7) As LongInt
    UpperBounds(0 To 7) As LongInt
End Type

Type SuspiciousMemcmpFinding
    Path As String
    LineNumber As LongInt
    ColumnNumber As LongInt
    MessageText As String
End Type

Private Function SuspiciousMemcmpNumber(ByVal RowIndex As LongInt, ByVal FieldIndex As Integer, _
    ByVal Minimum As LongInt, ByVal Maximum As LongInt, ByRef Result As LongInt) As Integer
    If RowIndex <= 0 Then Return 0
    Dim As String Text = Schema27Value(RowIndex, FieldIndex)
    If FblintParseSemanticInteger(Text, Result) = 0 OrElse Text <> LTrim(Str(Result)) Then Return 0
    Return (Result >= Minimum AndAlso Result <= Maximum)
End Function

Private Function SuspiciousMemcmpIndexArrays(Arrays() As SuspiciousMemcmpArrayInfo, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ' Symbol identifiers are canonical keys, not dense row ordinals.  The
    ' contract table is sized from the model's validated maximum identifier.
    ReDim Arrays(0 To UBound(ContractSymbols))
    Dim As LongInt RowIndex = Schema27First("A")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "memory comparison work budget exceeded": Return 0
        Dim As LongInt SymbolId, RankValue, DimensionValue
        If SuspiciousMemcmpNumber(RowIndex, 1, 1, UBound(ContractSymbols), SymbolId) = 0 OrElse _
           SuspiciousMemcmpNumber(RowIndex, 2, -1, 8, RankValue) = 0 OrElse _
           SuspiciousMemcmpNumber(RowIndex, 3, -1, 7, DimensionValue) = 0 Then _
            FailureText = "array identity is invalid": Return 0
        With Arrays(SymbolId)
            If RankValue < 1 OrElse DimensionValue < 0 OrElse Schema27Value(RowIndex, 4) <> "fixed" Then
                .Supported = 0: .RankValue = RankValue: .RowCount += 1
            Else
                Dim As LongInt LowerBound, UpperBound
                If SuspiciousMemcmpNumber(RowIndex, 5, -SUSPICIOUS_MEMCMP_MAX_VALUE, _
                    SUSPICIOUS_MEMCMP_MAX_VALUE, LowerBound) = 0 OrElse _
                   SuspiciousMemcmpNumber(RowIndex, 6, -SUSPICIOUS_MEMCMP_MAX_VALUE, _
                    SUSPICIOUS_MEMCMP_MAX_VALUE, UpperBound) = 0 Then _
                    FailureText = "fixed array bounds are invalid": Return 0
                If UpperBound < LowerBound OrElse DimensionValue >= RankValue OrElse _
                   (.RankValue <> 0 AndAlso .RankValue <> RankValue) Then _
                    FailureText = "fixed array dimensions are inconsistent": Return 0
                If (.DimensionMask And (1 Shl DimensionValue)) <> 0 Then
                    ' Schema snapshots can repeat an unchanged array receipt.
                    ' Accept exact repetitions, but never merge conflicting bounds.
                    If .LowerBounds(DimensionValue) <> LowerBound OrElse _
                       .UpperBounds(DimensionValue) <> UpperBound Then _
                        FailureText = "fixed array dimensions are inconsistent": Return 0
                    RowIndex = Schema27Rows(RowIndex).NextTag
                    Continue Do
                End If
                Dim As LongInt Extent = UpperBound - LowerBound + 1
                If .RowCount = 0 Then .ElementCount = 1: .Supported = -1
                If .Supported AndAlso (Extent < 1 OrElse _
                   .ElementCount > SUSPICIOUS_MEMCMP_MAX_VALUE \ Extent) Then _
                    FailureText = "fixed array element count overflow": Return 0
                .RankValue = RankValue: .RowCount += 1
                .DimensionMask Or= 1 Shl DimensionValue
                .LowerBounds(DimensionValue) = LowerBound
                .UpperBounds(DimensionValue) = UpperBound
                If .Supported Then .ElementCount *= Extent
            End If
        End With
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For SymbolId As LongInt = 1 To UBound(Arrays)
        With Arrays(SymbolId)
            If .Supported AndAlso (.RowCount <> .RankValue OrElse _
               .DimensionMask <> (1 Shl .RankValue) - 1) Then _
                FailureText = "fixed array dimensions are incomplete": Return 0
        End With
    Next SymbolId
    Return -1
End Function

Private Function SuspiciousMemcmpScalarRepresentation(ByVal DataType As LongInt) As Integer
    If (DataType And SUSPICIOUS_MEMCMP_POINTER_MASK) <> 0 Then Return SUSPICIOUS_MEMCMP_UNIQUE
    Select Case DataType And SUSPICIOUS_MEMCMP_TYPE_MASK
    ' Boolean, integer, enum, character and pointer values use every object
    ' byte as value representation on the supported FreeBASIC targets.
    Case 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 24
        Return SUSPICIOUS_MEMCMP_UNIQUE
    ' Floating-point values admit multiple encodings for equal values.  Managed
    ' and fixed strings also have storage outside their value comparison contract.
    Case 15, 16, 17, 18, 26
        Return SUSPICIOUS_MEMCMP_NONUNIQUE
    End Select
    Return SUSPICIOUS_MEMCMP_UNKNOWN
End Function

Private Function SuspiciousMemcmpRepresentation(ByVal DataType As LongInt, ByVal SubTypeId As LongInt, _
    Arrays() As SuspiciousMemcmpArrayInfo, States() As UByte, _
    ByRef ReasonText As String, ByRef WorkLeft As LongInt, ByRef FailureText As String, _
    ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 Then FailureText = "memory comparison work budget exceeded": Return SUSPICIOUS_MEMCMP_UNKNOWN
    If Depth > SUSPICIOUS_MEMCMP_DEPTH_LIMIT Then _
        FailureText = "object representation nesting exceeds its limit": Return SUSPICIOUS_MEMCMP_UNKNOWN
    If (DataType And SUSPICIOUS_MEMCMP_POINTER_MASK) <> 0 Then Return SUSPICIOUS_MEMCMP_UNIQUE
    Dim As LongInt BaseType = DataType And SUSPICIOUS_MEMCMP_TYPE_MASK
    If BaseType <> SUSPICIOUS_MEMCMP_TYPE_UDT Then
        Dim As Integer ScalarResult = SuspiciousMemcmpScalarRepresentation(DataType)
        If ScalarResult = SUSPICIOUS_MEMCMP_NONUNIQUE Then
            If BaseType = 15 OrElse BaseType = 16 Then
                ReasonText = "contains a floating-point value with non-unique byte representations"
            Else
                ReasonText = "contains string storage whose bytes are not its complete value contract"
            End If
        End If
        Return ScalarResult
    End If
    If SubTypeId < 1 OrElse SubTypeId > UBound(States) OrElse _
       SubTypeId > UBound(ContractSymbols) Then Return SUSPICIOUS_MEMCMP_UNKNOWN
    Select Case States(SubTypeId)
    Case SUSPICIOUS_MEMCMP_UNIQUE: Return SUSPICIOUS_MEMCMP_UNIQUE
    Case SUSPICIOUS_MEMCMP_NONUNIQUE: ReasonText = "contains a nested type without a unique object representation": Return SUSPICIOUS_MEMCMP_NONUNIQUE
    Case 3: Return SUSPICIOUS_MEMCMP_UNKNOWN
    End Select
    States(SubTypeId) = 3

    Dim As String TypeText = LTrim(Str(SubTypeId))
    Dim As LongInt TypeRow = Schema27Find("T", TypeText)
    Dim As LongInt LayoutRow = Schema27Find("U", TypeText)
    Dim As LongInt FinalRow = Schema27Find("K", "symbol", TypeText, "layout-finalized")
    Dim As LongInt CountRow = Schema27Find("K", "symbol", TypeText, "declared-field-count")
    Dim As LongInt BaseId, TotalBytes, FieldCount
    Dim As String LayoutKind = Schema27Value(LayoutRow, 2)
    Dim As String TypeClass = Schema27Value(TypeRow, 3)
    If TypeRow = 0 OrElse LayoutRow = 0 OrElse FinalRow = 0 OrElse CountRow = 0 OrElse _
       (TypeClass <> "type" AndAlso TypeClass <> "union") OrElse _
       (TypeClass = "union") <> (ContractSymbols(SubTypeId).IsUnion <> 0) OrElse _
       (LayoutKind <> "type" AndAlso LayoutKind <> "union") OrElse _
       (LayoutKind = "union") <> (ContractSymbols(SubTypeId).IsUnion <> 0) OrElse _
       Schema27Value(FinalRow, 4) <> "1" Then States(SubTypeId) = 0: Return SUSPICIOUS_MEMCMP_UNKNOWN
    If SuspiciousMemcmpNumber(LayoutRow, 3, 0, UBound(ContractSymbols), BaseId) = 0 OrElse _
       SuspiciousMemcmpNumber(TypeRow, 13, 0, SUSPICIOUS_MEMCMP_MAX_VALUE, TotalBytes) = 0 OrElse _
       SuspiciousMemcmpNumber(CountRow, 4, 0, UBound(ContractSymbols), FieldCount) = 0 Then
        FailureText = "aggregate object representation is invalid": States(SubTypeId) = 0
        Return SUSPICIOUS_MEMCMP_UNKNOWN
    End If
    If BaseId <> 0 OrElse ContractSymbols(SubTypeId).VirtualTableElements > 0 Then
        ReasonText = "uses inheritance or virtual dispatch and is not a plain layout"
        States(SubTypeId) = SUSPICIOUS_MEMCMP_NONUNIQUE
        Return SUSPICIOUS_MEMCMP_NONUNIQUE
    End If
    If FieldCount = 0 Then
        ReasonText = "has storage without value-carrying fields"
        States(SubTypeId) = SUSPICIOUS_MEMCMP_NONUNIQUE
        Return SUSPICIOUS_MEMCMP_NONUNIQUE
    End If

    Dim As LongInt PreviousEnd
    For Ordinal As LongInt = 1 To FieldCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "memory comparison work budget exceeded": States(SubTypeId) = 0: Return SUSPICIOUS_MEMCMP_UNKNOWN
        Dim As LongInt FieldId, FieldRow, ElementBytes, FieldOffset, FieldType, FieldSubType
        Dim As LongInt ArrayRank, BitPosition, BitWidth, ElementCount = 1
        If SuspiciousMemcmpNumber(Schema27Find("K", "symbol", TypeText, _
            "declared-field:" + LTrim(Str(Ordinal))), 4, 1, UBound(ContractSymbols), FieldId) = 0 Then _
            FailureText = "aggregate field order is incomplete": States(SubTypeId) = 0: Return SUSPICIOUS_MEMCMP_UNKNOWN
        Dim As String FieldText = LTrim(Str(FieldId))
        FieldRow = Schema27Find("T", FieldText)
        If FieldRow = 0 OrElse Schema27Value(FieldRow, 3) <> "field" OrElse _
           Schema27Value(FieldRow, 8) <> TypeText Then _
            FailureText = "aggregate field ownership is invalid": States(SubTypeId) = 0: Return SUSPICIOUS_MEMCMP_UNKNOWN
        If SuspiciousMemcmpNumber(FieldRow, 6, 0, SUSPICIOUS_MEMCMP_MAX_VALUE, FieldType) = 0 OrElse _
           SuspiciousMemcmpNumber(FieldRow, 7, 0, UBound(ContractSymbols), FieldSubType) = 0 OrElse _
           SuspiciousMemcmpNumber(FieldRow, 13, 1, SUSPICIOUS_MEMCMP_MAX_VALUE, ElementBytes) = 0 OrElse _
           SuspiciousMemcmpNumber(FieldRow, 14, 0, SUSPICIOUS_MEMCMP_MAX_VALUE, FieldOffset) = 0 OrElse _
           SuspiciousMemcmpNumber(Schema27Find("K", "symbol", FieldText, "field-array-rank"), 4, 0, 8, ArrayRank) = 0 OrElse _
           SuspiciousMemcmpNumber(Schema27Find("K", "symbol", FieldText, "bit-position"), 4, 0, 255, BitPosition) = 0 OrElse _
           SuspiciousMemcmpNumber(Schema27Find("K", "symbol", FieldText, "bit-width"), 4, 0, 255, BitWidth) = 0 Then
            FailureText = "aggregate field representation is invalid": States(SubTypeId) = 0
            Return SUSPICIOUS_MEMCMP_UNKNOWN
        End If
        ' Bitfield containers require bit-accurate coverage. Until the model
        ' exposes unnamed padding bits, silence is safer than a byte-level guess.
        If BitPosition <> 0 OrElse BitWidth <> 0 Then States(SubTypeId) = 0: Return SUSPICIOUS_MEMCMP_UNKNOWN
        If ArrayRank = 0 Then
            If Arrays(FieldId).RowCount <> 0 Then _
                FailureText = "scalar field has array bounds": States(SubTypeId) = 0: Return SUSPICIOUS_MEMCMP_UNKNOWN
        Else
            If Arrays(FieldId).Supported = 0 OrElse Arrays(FieldId).RankValue <> ArrayRank Then _
                States(SubTypeId) = 0: Return SUSPICIOUS_MEMCMP_UNKNOWN
            ElementCount = Arrays(FieldId).ElementCount
        End If
        If ElementBytes > SUSPICIOUS_MEMCMP_MAX_VALUE \ ElementCount Then _
            FailureText = "aggregate field size overflow": States(SubTypeId) = 0: Return SUSPICIOUS_MEMCMP_UNKNOWN
        Dim As LongInt FieldBytes = ElementBytes * ElementCount
        If ContractSymbols(SubTypeId).IsUnion Then
            If FieldOffset <> 0 OrElse FieldBytes <> TotalBytes Then
                ReasonText = "has union members that do not occupy the complete representation"
                States(SubTypeId) = SUSPICIOUS_MEMCMP_NONUNIQUE
                Return SUSPICIOUS_MEMCMP_NONUNIQUE
            End If
        ElseIf FieldOffset <> PreviousEnd Then
            ReasonText = "contains padding bytes between or after value-carrying fields"
            States(SubTypeId) = SUSPICIOUS_MEMCMP_NONUNIQUE
            Return SUSPICIOUS_MEMCMP_NONUNIQUE
        End If
        Dim As String NestedReason
        Dim As Integer FieldResult = SuspiciousMemcmpRepresentation(FieldType, FieldSubType, _
            Arrays(), States(), NestedReason, WorkLeft, FailureText, Depth + 1)
        If Len(FailureText) Then States(SubTypeId) = 0: Return SUSPICIOUS_MEMCMP_UNKNOWN
        If FieldResult = SUSPICIOUS_MEMCMP_UNKNOWN Then States(SubTypeId) = 0: Return SUSPICIOUS_MEMCMP_UNKNOWN
        If FieldResult = SUSPICIOUS_MEMCMP_NONUNIQUE Then
            ReasonText = NestedReason
            States(SubTypeId) = SUSPICIOUS_MEMCMP_NONUNIQUE
            Return SUSPICIOUS_MEMCMP_NONUNIQUE
        End If
        If ContractSymbols(SubTypeId).IsUnion = 0 Then PreviousEnd = FieldOffset + FieldBytes
    Next Ordinal
    If ContractSymbols(SubTypeId).IsUnion = 0 AndAlso PreviousEnd <> TotalBytes Then
        ReasonText = "contains padding bytes between or after value-carrying fields"
        States(SubTypeId) = SUSPICIOUS_MEMCMP_NONUNIQUE
        Return SUSPICIOUS_MEMCMP_NONUNIQUE
    End If
    States(SubTypeId) = SUSPICIOUS_MEMCMP_UNIQUE
    Return SUSPICIOUS_MEMCMP_UNIQUE
End Function

Private Function SuspiciousMemcmpPointeeSize(ByRef Fact As SemanticExpressionFact, _
    ByRef SizeBytes As LongInt) As Integer
    If Fact.PointerDepth < 1 Then Return 0
    Dim As LongInt BaseType = Fact.Dtype And SUSPICIOUS_MEMCMP_TYPE_MASK
    If Fact.PointerDepth > 1 Then BaseType = 24
    If BaseType = SUSPICIOUS_MEMCMP_TYPE_UDT Then
        Return SuspiciousMemcmpNumber(Schema27Find("T", LTrim(Str(Fact.SubtypeId))), _
            13, 1, SUSPICIOUS_MEMCMP_MAX_VALUE, SizeBytes)
    End If
    Return SuspiciousMemcmpNumber(Schema27Find("Y", LTrim(Str(Fact.ModuleOrdinal)), _
        LTrim(Str(BaseType))), 4, 1, SUSPICIOUS_MEMCMP_MAX_VALUE, SizeBytes)
End Function

Private Function SuspiciousMemcmpOperandsCompatible(ByRef LeftFact As SemanticExpressionFact, _
    ByRef RightFact As SemanticExpressionFact) As Integer
    If LeftFact.PointerDepth < 1 OrElse RightFact.PointerDepth < 1 Then Return 0
    If LeftFact.PointerDepth <> RightFact.PointerDepth Then Return 0

    ' Const qualifiers do not alter object representation.  The base type and
    ' remaining pointer depth do, so compare those after removing the outer
    ' pointer accepted by memcmp's const void pointer parameters.
    Dim As LongInt LeftPointee = (LeftFact.Dtype - &H20) And _
        SUSPICIOUS_MEMCMP_QUALIFIED_TYPE_MASK
    Dim As LongInt RightPointee = (RightFact.Dtype - &H20) And _
        SUSPICIOUS_MEMCMP_QUALIFIED_TYPE_MASK
    If LeftPointee <> RightPointee Then Return 0
    If (LeftPointee And SUSPICIOUS_MEMCMP_TYPE_MASK) = SUSPICIOUS_MEMCMP_TYPE_UDT Then _
        Return (LeftFact.SubtypeId > 0 AndAlso LeftFact.SubtypeId = RightFact.SubtypeId)
    Return -1
End Function

Private Function SuspiciousMemcmpKnownSize(ByRef Snapshot As SemanticCallIndex, _
    ByVal ArgumentSlot As LongInt, ByRef SizeBytes As ULongInt, ByRef Known As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Known = 0: SizeBytes = 0
    If ArgumentSlot < 1 OrElse ArgumentSlot > Snapshot.NodeCount Then Return 0
    Dim As LongInt ValueSlot = Snapshot.Nodes(ArgumentSlot).LeftSlot
    If ValueSlot < 1 OrElse ValueSlot > Snapshot.NodeCount Then Return 0
    Dim As SemanticKnownBits Bits
    If SemanticNativeKnownBits(Snapshot, ValueSlot, Bits, WorkLeft, FailureText) = 0 Then Return 0
    If Bits.Bits < 1 OrElse Bits.Bits > 64 Then Return -1
    Dim As ULongInt Mask = SemanticKnownBitsMask(Bits.Bits)
    If (Bits.OneBits Or Bits.ZeroBits) <> Mask Then Return -1
    SizeBytes = Bits.OneBits And Mask
    Known = -1
    Return -1
End Function

Private Function SuspiciousMemcmpLocation(ByRef Snapshot As SemanticCallIndex, ByVal Slot As LongInt, _
    ByRef Path As String, ByRef LineNumber As LongInt, ByRef ColumnNumber As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Path = "": LineNumber = 0: ColumnNumber = 0
    Dim As LongInt LocationRow
    If SemanticCallMappedTargetLocation(Snapshot, Slot, LocationRow, WorkLeft, FailureText) = 0 Then Return 0
    If LocationRow > 0 AndAlso Schema27Value(LocationRow, 11) = "mapped" Then
        Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
        Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
        If SourceRow = 0 OrElse FileRow = 0 Then Return 0
        Path = Schema27Value(FileRow, 2)
        LineNumber = Schema27Number(LocationRow, 5)
        ColumnNumber = Schema27Number(LocationRow, 6) + 1
        Return (Len(Path) > 0 AndAlso LineNumber > 0 AndAlso ColumnNumber > 0)
    End If
    Dim As SemanticExpressionFact CallFact
    Dim As SemanticExpressionOrigin Origin
    If Snapshot.Nodes(Slot).SourceAmbiguous OrElse Snapshot.Nodes(Slot).ExpressionId < 1 OrElse _
       SemanticExpressionRead(Snapshot.Nodes(Slot).ExpressionId, CallFact) = 0 OrElse _
       SemanticExpressionGetOrigin(CallFact, Origin, WorkLeft) = 0 Then Return 0
    Path = Origin.Path: LineNumber = Origin.LineNumber: ColumnNumber = Origin.ColumnNumber
    Return (Len(Path) > 0 AndAlso LineNumber > 0 AndAlso ColumnNumber > 0)
End Function

Sub RunSuspiciousMemcmpChecks(ByRef RootPath As String)
    Dim As String RuleId = SUSPICIOUS_MEMCMP_RULE_ID
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse _
       RuleIsEnabled(RuleId, "mem") = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 OrElse ContractFactsComplete = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        If ExpressionReceiptCapability(ModuleOrdinal, "selected-call-argument-inputs") = 0 OrElse _
           ExpressionReceiptCapability(ModuleOrdinal, "procedure-linkage") = 0 OrElse _
           AggregateFieldOrderAvailable(ModuleOrdinal) = 0 Then
            RecordAnalysisFailure "fb-linter: suspicious memcmp inputs are unavailable for " + RootPath
            Exit Sub
        End If
    Next ModuleOrdinal
    If Schema27ValidateAggregateFields() = 0 Then
        RecordAnalysisFailure "fb-linter: aggregate field order is incomplete for " + RootPath
        Exit Sub
    End If

    Dim As LongInt WorkLeft = SUSPICIOUS_MEMCMP_WORK_LIMIT
    Dim As String FailureText
    Dim As SuspiciousMemcmpArrayInfo Arrays()
    If SuspiciousMemcmpIndexArrays(Arrays(), WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As SemanticCallIndex Snapshot
    If SemanticCallIndexBuild(Snapshot, WorkLeft, FailureText) = 0 Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    End If
    Dim As SuspiciousMemcmpFinding Pending()
    ReDim Pending(0 To INITIAL_ARRAY_CAPACITY - 1)
    Dim As LongInt PendingCount
    For Slot As LongInt = 1 To Snapshot.NodeCount
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "memory comparison work budget exceeded": Exit For
        Dim As String AliasText = SemanticCallExternalAlias(Snapshot, Slot, WorkLeft, FailureText)
        If Len(FailureText) Then Exit For
        If AliasText <> "memcmp" AndAlso AliasText <> "__builtin_memcmp" Then Continue For
        Dim As LongInt ProcedureId = Schema27Number(Snapshot.Nodes(Slot).RowIndex, 9)
        If SemanticCallFormal(ProcedureId, 0, "ptr") = 0 OrElse _
           SemanticCallFormal(ProcedureId, 1, "ptr") = 0 OrElse _
           SemanticCallFormal(ProcedureId, 2, "size") = 0 Then Continue For
        Dim As LongInt ArgumentSlots(0 To 2)
        Dim As SemanticExpressionFact Arguments(0 To 1), SizeFact
        If SemanticCallArgument(Snapshot, Slot, 0, ArgumentSlots(0), Arguments(0), WorkLeft, FailureText) = 0 OrElse _
           SemanticCallArgument(Snapshot, Slot, 1, ArgumentSlots(1), Arguments(1), WorkLeft, FailureText) = 0 OrElse _
           SemanticCallArgument(Snapshot, Slot, 2, ArgumentSlots(2), SizeFact, WorkLeft, FailureText) = 0 Then Exit For
        If SuspiciousMemcmpOperandsCompatible(Arguments(0), Arguments(1)) = 0 Then Continue For
        Dim As ULongInt ComparedBytes
        Dim As Integer SizeKnown
        If SuspiciousMemcmpKnownSize(Snapshot, ArgumentSlots(2), ComparedBytes, SizeKnown, WorkLeft, FailureText) = 0 Then Exit For
        Dim As String ReasonText, TypeText
        For ArgumentOrdinal As Integer = 0 To 1
            If Arguments(ArgumentOrdinal).PointerDepth < 1 Then Continue For
            Dim As LongInt BaseType = Arguments(ArgumentOrdinal).Dtype And SUSPICIOUS_MEMCMP_TYPE_MASK
            Dim As Integer NonStandard
            If BaseType = SUSPICIOUS_MEMCMP_TYPE_UDT AndAlso Arguments(ArgumentOrdinal).SubtypeId > 0 AndAlso _
               Arguments(ArgumentOrdinal).SubtypeId <= UBound(ContractSymbols) Then
                With ContractSymbols(Arguments(ArgumentOrdinal).SubtypeId)
                    NonStandard = (.BaseTypeId > 0 OrElse .VirtualTableElements > 0)
                    TypeText = .NameText
                End With
            Else
                TypeText = Arguments(ArgumentOrdinal).Primitive
            End If
            Dim As LongInt PointeeBytes
            If NonStandard = 0 Then
                If SizeKnown = 0 OrElse SuspiciousMemcmpPointeeSize(Arguments(ArgumentOrdinal), PointeeBytes) = 0 OrElse _
                   ComparedBytes < CULngInt(PointeeBytes) Then Continue For
            End If
            Dim As UByte States()
            ReDim States(0 To UBound(ContractSymbols))
            ReasonText = ""
            ' memcmp reads bytes from the immediate pointee. Removing one
            ' pointer level leaves a deeper pointer as a pointer value, which
            ' correctly has a unique representation on supported targets.
            Dim As LongInt PointeeType = Arguments(ArgumentOrdinal).Dtype - &H20
            Dim As Integer Representation = SuspiciousMemcmpRepresentation( _
                PointeeType, Arguments(ArgumentOrdinal).SubtypeId, _
                Arrays(), States(), ReasonText, _
                WorkLeft, FailureText)
            If Len(FailureText) Then Exit For
            If Representation <> SUSPICIOUS_MEMCMP_NONUNIQUE Then Continue For
            Dim As String SitePath
            Dim As LongInt SiteLine, SiteColumn
            If SuspiciousMemcmpLocation(Snapshot, Slot, SitePath, SiteLine, SiteColumn, _
               WorkLeft, FailureText) = 0 Then
                If Len(FailureText) = 0 Then FailureText = "suspicious memcmp location is unavailable"
                Exit For
            End If
            If PendingCount > UBound(Pending) Then _
                ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
            Pending(PendingCount).Path = SitePath
            Pending(PendingCount).LineNumber = SiteLine
            Pending(PendingCount).ColumnNumber = SiteColumn
            If NonStandard Then
                Pending(PendingCount).MessageText = "Compiler-selected memcmp receives " + TypeText + _
                    ", which " + ReasonText + "; compare its values or members explicitly."
            Else
                Pending(PendingCount).MessageText = "Compiler-selected memcmp compares the complete object representation of " + _
                    TypeText + ", which " + ReasonText + "; compare its values or members explicitly."
            End If
            PendingCount += 1
            Exit For
        Next ArgumentOrdinal
        If Len(FailureText) Then Exit For
    Next Slot
    If Len(FailureText) Then
        RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath
        Exit Sub
    End If

    BeginFindingPublicationPlan WorkLeft
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            If PlanFindingPublication(.Path, .LineNumber, .ColumnNumber, _
               RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Slot
    If FinishFindingPublicationPlan() = 0 Then
        RecordAnalysisFailure "fb-linter: suspicious memcmp publication budget exceeded for " + RootPath
        Exit Sub
    End If
    ConstantInitializeReporting
    For Slot As LongInt = 0 To PendingCount - 1
        With Pending(Slot)
            ConstantReportAt .Path, .LineNumber, .ColumnNumber, RuleId, _
                .MessageText, "mem", SEVERITY_WARNING
        End With
    Next Slot
End Sub

#EndIf
' end of fb_linter_suspicious_memcmp.bi
