' Project: fb-linter written type structure
' File: fb_linter_type_shape_inputs.bi
' Purpose: Validate the compiler's counted declaration type trees.
' Responsibilities: Opening/closing pairs, native parents, arrays and module closure.
' This file intentionally does NOT parse source or expand resolved type aliases.
#Ifndef FB_LINTER_TYPE_SHAPE_INPUTS_BI
#Define FB_LINTER_TYPE_SHAPE_INPUTS_BI

Const TYPE_SHAPE_WORK_LIMIT As LongInt = 64000000
Const TYPE_SHAPE_NODE_LIMIT As LongInt = 1000000
Const TYPE_SHAPE_DEPTH_LIMIT As Integer = 64
' These are the pinned compiler grammar limits, not target storage widths.
Const TYPE_SHAPE_POINTER_LIMIT As Integer = 8 ' FBC FB_DT_PTRLEVELS.
Const TYPE_SHAPE_ARRAY_LIMIT As Integer = 8 ' FBC FB_MAXARRAYDIMS.

Type TypeShapeInput
    Identity As LongInt
    RootId As LongInt
    ParentId As LongInt
    PropertyRow As LongInt
    StatementRow As LongInt
    SourceId As LongInt
    ModuleOrdinal As LongInt
    LocationRow As LongInt
    Children As LongInt
    ObservedChildren As LongInt
    Score As LongInt
    ParentSlot As Long
    RootSlot As Long
    NextHash As Long
    KindCode As Integer
    Pointers As Integer
    ArrayType As Integer
    ExplicitConvention As Integer
    ForeignLanguage As Integer
    Generated As Integer
    ExtraArray As Integer
End Type

Private Function TypeShapeNumber(ByRef TextValue As String, ByRef Value As LongInt, _
    ByVal Minimum As LongInt = 0, ByVal Maximum As LongInt = 0) As Integer
    If Maximum = 0 Then Maximum = Schema27RowCount
    If Len(TextValue) < 1 OrElse Len(TextValue) > 12 OrElse Schema20Decimal(TextValue, 0) = 0 OrElse _
       FblintParseSemanticInteger(TextValue, Value) = 0 Then Return 0
    Return Value >= Minimum AndAlso Value <= Maximum AndAlso TextValue = LTrim(Str(Value))
End Function

Private Function TypeShapeKey(ByVal ModuleOrdinal As LongInt, ByVal Identity As LongInt) As String
    Return Schema27Key("type-shape", LTrim(Str(ModuleOrdinal)), LTrim(Str(Identity)))
End Function

Private Function TypeShapeFind(ByVal ModuleOrdinal As LongInt, ByVal Identity As LongInt, _
    Inputs() As TypeShapeInput, Heads() As Long, ByRef WorkLeft As LongInt) As Long
    Dim As String KeyText = TypeShapeKey(ModuleOrdinal, Identity)
    Dim As Long Slot = Heads(Schema27Bucket(KeyText))
    Do While Slot > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Inputs(Slot).ModuleOrdinal = ModuleOrdinal AndAlso Inputs(Slot).Identity = Identity Then Return Slot
        Slot = Inputs(Slot).NextHash
    Loop
    Return 0
End Function

' Closing payload: root, parent, statement, source, kind, written pointers,
' array flag, explicit convention, foreign language, children, generated,
' module ordinal. An opening retains the first four fields before recursion.
' Array uses retain root, statement, source, native rank and their own ordinal.
' Record counts are native module closures, not allocation requests. Count
' actual input rows first and keep every producer identity in a sparse index.
Function IndexTypeShapes(Inputs() As TypeShapeInput, ByRef InputCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt Modules = Schema27Count("M"), NodeCounts(), NodeClosures(), ArrayCounts(), ArrayClosures()
    ReDim NodeCounts(0 To Modules), NodeClosures(0 To Modules), ArrayCounts(0 To Modules), ArrayClosures(0 To Modules)
    For ModuleOrdinal As LongInt = 1 To Modules
        NodeClosures(ModuleOrdinal) = -1: ArrayClosures(ModuleOrdinal) = -1
        If ExpressionReceiptCapability(ModuleOrdinal, "written-type-shapes") = 0 Then
            FailureText = "written type structure capability is unavailable": Return 0
        End If
        If ExpressionReceiptCapability(ModuleOrdinal, "written-type-root-origins") = 0 Then
            FailureText = "written type root origins capability is unavailable": Return 0
        End If
    Next ModuleOrdinal
    InputCount = 0
    Dim As LongInt RowIndex = Schema27First("K"), OpeningCount
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "type shape count budget exceeded": Return 0
        Dim As String RoleText = Schema27Value(RowIndex, 3)
        If Left(RoleText, Len("type-shape-input:")) = "type-shape-input:" Then InputCount += 1
        If Left(RoleText, Len("type-shape-open:")) = "type-shape-open:" Then OpeningCount += 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If InputCount > TYPE_SHAPE_NODE_LIMIT OrElse OpeningCount <> InputCount Then
        FailureText = "written type opening/closing set is incomplete or exceeds its bound": Return 0
    End If
    ReDim Inputs(0 To InputCount)
    Dim As Long Heads(0 To SCHEMA27_HASH_SIZE - 1)
    Dim As UByte Ordinals()
    ReDim Ordinals(0 To InputCount)
    Dim As LongInt Slot
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "type shape input budget exceeded": Return 0
        Dim As String RoleText = Schema27Value(RowIndex, 3), Payload = Schema27Value(RowIndex, 4)
        Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
        If Left(RoleText, Len("type-shape-input:")) = "type-shape-input:" Then
            Slot += 1
            Dim As LongInt Values(0 To 11)
            If FblintTsvFieldCount(Payload) <> 12 Then FailureText = "written type input layout is invalid": Return 0
            For FieldIndex As Integer = 0 To 11
                If FieldIndex = 4 Then Continue For
                If TypeShapeNumber(FblintTsvField(Payload, FieldIndex), Values(FieldIndex)) = 0 Then
                    FailureText = "written type numeric input is invalid": Return 0
                End If
            Next FieldIndex
            With Inputs(Slot)
                If TypeShapeNumber(Mid(RoleText, Len("type-shape-input:") + 1), .Identity, 1) = 0 Then
                    FailureText = "written type identity is invalid": Return 0
                End If
                .RootId = Values(0): .ParentId = Values(1)
                .StatementRow = Schema27Find("ST", LTrim(Str(Values(2))))
                .SourceId = Values(3): .PropertyRow = RowIndex: .ModuleOrdinal = ModuleOrdinal
                .Pointers = CInt(Values(5)): .ArrayType = CInt(Values(6))
                .ExplicitConvention = CInt(Values(7)): .ForeignLanguage = CInt(Values(8))
                .Children = Values(9): .Generated = CInt(Values(10))
                Dim As LongInt SourceRow = Schema27Find("SRC", LTrim(Str(.SourceId)))
                Dim As LongInt OwnerRow = Schema27Subject("symbol", Schema27Value(RowIndex, 2))
                If .RootId < 1 OrElse .StatementRow = 0 OrElse SourceRow = 0 OrElse OwnerRow = 0 OrElse _
                   Schema27Value(RowIndex, 1) <> "symbol" OrElse Schema27Number(OwnerRow, 3) <> 8 OrElse _
                   Schema27Rows(.StatementRow).ModuleOrdinal <> ModuleOrdinal OrElse _
                   Schema27Number(SourceRow, 4) <> ModuleOrdinal OrElse _
                   Schema27Value(Schema27Find("STE", LTrim(Str(Values(2)))), 3) <> "parsed" OrElse _
                   .Pointers > TYPE_SHAPE_POINTER_LIMIT OrElse .ArrayType > 1 OrElse .ExplicitConvention > 1 OrElse .ForeignLanguage > 1 OrElse _
                   .Generated > 1 OrElse .Children > InputCount Then
                    FailureText = "written type ownership or native flags are invalid": Return 0
                End If
                Select Case FblintTsvField(Payload, 4)
                Case "primitive": .KindCode = 1
                Case "named": .KindCode = 2
                Case "callback": .KindCode = 3
                Case "typeof": .KindCode = 4
                Case Else: FailureText = "written type kind is unknown": Return 0
                End Select
                If .KindCode <> 3 AndAlso (.Children <> 0 OrElse .ExplicitConvention <> 0 OrElse .ForeignLanguage <> 0) Then
                    FailureText = "written non-callback type has callback structure": Return 0
                End If
                Dim As LongInt OpeningRow = Schema27Find("K", "symbol", Schema27Value(RowIndex, 2), _
                    "type-shape-open:" + LTrim(Str(.Identity)))
                Dim As String Opening = Schema27Value(OpeningRow, 4)
                If OpeningRow = 0 OrElse Schema27Rows(OpeningRow).ModuleOrdinal <> ModuleOrdinal OrElse _
                   FblintTsvFieldCount(Opening) <> 4 Then
                    FailureText = "written type opening receipt is unavailable": Return 0
                End If
                For FieldIndex As Integer = 0 To 3
                    If FblintTsvField(Opening, FieldIndex) <> FblintTsvField(Payload, FieldIndex) Then
                        FailureText = "written type opening and closing disagree": Return 0
                    End If
                Next FieldIndex
                .LocationRow = Schema27Find("LOC", "source-context", LTrim(Str(.SourceId)), RoleText)
                If .LocationRow > 0 AndAlso Schema27Number(.LocationRow, 4) <> .SourceId Then
                    FailureText = "written type location source disagrees": Return 0
                End If
                If .Generated = 0 AndAlso (.LocationRow = 0 OrElse _
                   Schema27Value(.LocationRow, 11) <> "mapped") Then
                    FailureText = "written type physical range is unavailable": Return 0
                End If
                If TypeShapeFind(ModuleOrdinal, .Identity, Inputs(), Heads(), WorkLeft) > 0 Then
                    FailureText = "written type identity is duplicated": Return 0
                End If
                Dim As String KeyText = TypeShapeKey(ModuleOrdinal, .Identity)
                Dim As Long Bucket = Schema27Bucket(KeyText)
                .NextHash = Heads(Bucket): Heads(Bucket) = CLng(Slot)
            End With
            ' Ordinals are module-local. Their exact set is checked below
            ' after per-module prefix offsets have been established.
            NodeCounts(ModuleOrdinal) += 1
        ElseIf Left(RoleText, Len("accepted-type-shape-count:")) = "accepted-type-shape-count:" OrElse _
               Left(RoleText, Len("accepted-type-shape-array-count:")) = "accepted-type-shape-array-count:" Then
            Dim As String PrefixText = IIf(Left(RoleText, Len("accepted-type-shape-array-count:")) = _
                "accepted-type-shape-array-count:", "accepted-type-shape-array-count:", "accepted-type-shape-count:")
            Dim As LongInt Identity, CountValue
            Dim As LongInt OwnerRow = Schema27Subject("symbol", Schema27Value(RowIndex, 2))
            If TypeShapeNumber(Mid(RoleText, Len(PrefixText) + 1), Identity, 1, Modules) = 0 OrElse _
               Identity <> ModuleOrdinal OrElse TypeShapeNumber(Payload, CountValue) = 0 OrElse _
               Schema27Value(RowIndex, 1) <> "symbol" OrElse OwnerRow = 0 OrElse Schema27Number(OwnerRow, 3) <> 8 Then
                FailureText = "written type module closure is invalid": Return 0
            End If
            If PrefixText = "accepted-type-shape-count:" Then
                If NodeClosures(ModuleOrdinal) >= 0 Then FailureText = "written type node closure is duplicated": Return 0
                NodeClosures(ModuleOrdinal) = CountValue
            Else
                If ArrayClosures(ModuleOrdinal) >= 0 Then FailureText = "written type array closure is duplicated": Return 0
                ArrayClosures(ModuleOrdinal) = CountValue
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As LongInt Offsets()
    ReDim Offsets(0 To Modules)
    For ModuleOrdinal As LongInt = 1 To Modules
        If NodeCounts(ModuleOrdinal) <> NodeClosures(ModuleOrdinal) OrElse ArrayClosures(ModuleOrdinal) < 0 Then
            FailureText = "written type node module set is incomplete": Return 0
        End If
        Offsets(ModuleOrdinal) = Offsets(ModuleOrdinal - 1) + NodeCounts(ModuleOrdinal - 1)
    Next ModuleOrdinal
    For Index As LongInt = 1 To InputCount
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "type shape parent budget exceeded": Return 0
        With Inputs(Index)
            Dim As LongInt Ordinal
            If TypeShapeNumber(FblintTsvField(Schema27Value(.PropertyRow, 4), 11), Ordinal, 1, NodeCounts(.ModuleOrdinal)) = 0 Then
                FailureText = "written type ordinal is invalid": Return 0
            End If
            Dim As LongInt OrdinalSlot = Offsets(.ModuleOrdinal) + Ordinal
            If OrdinalSlot > InputCount OrElse Ordinals(OrdinalSlot) Then FailureText = "written type ordinal is duplicated": Return 0
            Ordinals(OrdinalSlot) = 1
            .RootSlot = TypeShapeFind(.ModuleOrdinal, .RootId, Inputs(), Heads(), WorkLeft)
            If .RootSlot = 0 Then FailureText = "written type root is unavailable": Return 0
            If .ParentId = 0 Then
                If .Identity <> .RootId Then FailureText = "written type root identity disagrees": Return 0
            Else
                .ParentSlot = TypeShapeFind(.ModuleOrdinal, .ParentId, Inputs(), Heads(), WorkLeft)
                If .ParentSlot = 0 OrElse .ParentId >= .Identity Then FailureText = "written type parent is unavailable or unordered": Return 0
                With Inputs(.ParentSlot)
                    If .KindCode <> 3 OrElse .RootId <> Inputs(Index).RootId OrElse _
                       .StatementRow <> Inputs(Index).StatementRow OrElse .Generated < Inputs(Index).Generated Then
                        FailureText = "written type parent structure disagrees": Return 0
                    End If
                    .ObservedChildren += 1
                End With
            End If
        End With
    Next Index
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "type shape array budget exceeded": Return 0
        Dim As String RoleText = Schema27Value(RowIndex, 3)
        If Left(RoleText, Len("type-shape-array:")) = "type-shape-array:" Then
            Dim As String Payload = Schema27Value(RowIndex, 4)
            Dim As LongInt Values(0 To 4), ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal, Identity
            If TypeShapeNumber(Mid(RoleText, Len("type-shape-array:") + 1), Identity, 1) = 0 Then
                FailureText = "written type array receipt identity is invalid": Return 0
            End If
            If FblintTsvFieldCount(Payload) <> 5 Then FailureText = "written type array layout is invalid": Return 0
            For FieldIndex As Integer = 0 To 4
                If FieldIndex = 3 Then Continue For
                If TypeShapeNumber(FblintTsvField(Payload, FieldIndex), Values(FieldIndex), 1) = 0 Then
                    FailureText = "written type array identity is invalid": Return 0
                End If
            Next FieldIndex
            Dim As LongInt Dimensions
            Dim As String DimensionText = FblintTsvField(Payload, 3)
            If DimensionText = "-1" Then
                Dimensions = -1 ' FBC's accepted unsized/dynamic array rank.
            ElseIf TypeShapeNumber(DimensionText, Dimensions, 1, TYPE_SHAPE_ARRAY_LIMIT) = 0 Then
                FailureText = "written type array rank is invalid": Return 0
            End If
            Dim As Long RootSlot = TypeShapeFind(ModuleOrdinal, Values(0), Inputs(), Heads(), WorkLeft)
            Dim As LongInt SourceRow = Schema27Find("SRC", LTrim(Str(Values(2))))
            If RootSlot = 0 OrElse SourceRow = 0 Then FailureText = "written type array root/source is unavailable": Return 0
            With Inputs(RootSlot)
                If .ParentId <> 0 OrElse .ArrayType OrElse .StatementRow <> Schema27Find("ST", LTrim(Str(Values(1)))) OrElse _
                   Schema27Number(SourceRow, 4) <> ModuleOrdinal OrElse Schema27Value(RowIndex, 1) <> "symbol" OrElse _
                   Schema27Value(RowIndex, 2) <> Schema27Value(.PropertyRow, 2) Then
                    FailureText = "written type array ownership disagrees": Return 0
                End If
                .ExtraArray = 1
            End With
            ArrayCounts(ModuleOrdinal) += 1
            If Values(4) <> ArrayCounts(ModuleOrdinal) Then FailureText = "written type array ordinal is invalid": Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For ModuleOrdinal As LongInt = 1 To Modules
        If ArrayCounts(ModuleOrdinal) <> ArrayClosures(ModuleOrdinal) Then FailureText = "written type array module set is incomplete": Return 0
    Next ModuleOrdinal
    For Index As LongInt = 1 To InputCount
        If Inputs(Index).Children <> Inputs(Index).ObservedChildren Then FailureText = "written type child set is incomplete": Return 0
        If Inputs(Inputs(Index).RootSlot).ParentId <> 0 Then FailureText = "written type root is not a root": Return 0
    Next Index
    If WorkLeft < 0 Then FailureText = "type shape indexing budget exceeded": Return 0
    Return -1
End Function

#EndIf
' end of fb_linter_type_shape_inputs.bi
