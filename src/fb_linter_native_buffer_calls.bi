' Project: fb-linter native buffer API policies
' File: fb_linter_native_buffer_calls.bi
' Purpose: Prove fixed copy capacity and inspect constant temporary templates.
' Responsibilities: Original storage, selected subscripts and bounded C strings.
' This file intentionally does NOT infer heap capacity, aliases or runtime values.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_NATIVE_BUFFER_CALLS_BI
#Define FB_LINTER_NATIVE_BUFFER_CALLS_BI

' This is a query budget, not the compiler's maximum array rank.
Const NATIVE_BUFFER_RANK_LIMIT As Integer = 32

Function NativeBufferInputReceipt(ByRef Fact As SemanticExpressionFact, ByVal PropertyText As String, _
    ByRef Result As SemanticExpressionFact, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If SemanticExpressionUngroup(Fact, Result, WorkLeft) = 0 Then
        FailureText = "native buffer grouping is unavailable": Return 0
    End If
    For Depth As Integer = 0 To 127
        If SemanticValueSpendWork(WorkLeft, "native buffer provenance budget exceeded", FailureText) = 0 Then Return 0
        If Schema27Find("K", "expression", LTrim(Str(Result.Identity)), PropertyText) > 0 Then Return -1
        Dim As SemanticExpressionFact Previous
        If Result.OperatorRow > 0 OrElse SemanticExpressionPredecessor(Result, Previous) = 0 Then Return -1
        If Previous.Identity >= Result.Identity OrElse SemanticExpressionSameType(Result, Previous) = 0 OrElse _
           Previous.ClassId <> Result.ClassId OrElse Previous.SymbolId <> Result.SymbolId Then Return -1
        Result = Previous
    Next Depth
    FailureText = "native buffer provenance depth exceeded": Return 0
End Function

Function NativeBufferFixedCapacity(ByRef Fact As SemanticExpressionFact, ByRef Capacity As ULongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Capacity = 0
    Dim As SemanticExpressionFact StorageFact
    If NativeBufferInputReceipt(Fact, "pointer-address-kind", StorageFact, WorkLeft, FailureText) = 0 Then Return 0
    Dim As String IdentityText = LTrim(Str(StorageFact.Identity))
    If StorageFact.PointerDepth > 0 Then
        If Schema27Value(Schema27Find("K", "expression", IdentityText, "pointer-address-kind"), 4) <> "address-of" Then Return -1
        Dim As LongInt OperandId = ExpressionReceiptNumber(IdentityText, "pointer-address-operand")
        Dim As SemanticExpressionFact OperandFact
        If SemanticExpressionRead(OperandId, OperandFact) = 0 Then FailureText = "native buffer address operand is unavailable": Return 0
        StorageFact = OperandFact
    End If
    If NativeBufferInputReceipt(StorageFact, "array-subscript-symbol", StorageFact, WorkLeft, FailureText) = 0 Then Return 0
    If StorageFact.PointerDepth <> 0 OrElse StorageFact.SubtypeId <> 0 OrElse _
       Schema20Choice(StorageFact.Primitive, "|zstring|byte|ubyte|") = 0 OrElse _
       (StorageFact.ClassId <> 17 AndAlso StorageFact.ClassId <> 18 AndAlso StorageFact.ClassId <> 19) Then Return -1
    Dim As String SymbolText = LTrim(Str(StorageFact.SymbolId))
    Dim As LongInt SymbolRow = Schema27Find("T", SymbolText), TypeRow = Schema27Find("NT", "symbol", SymbolText, "value")
    ' NT gives the primitive character size. T gives the declared object's
    ' size, or one array element's size. A pointer's size proves no capacity.
    If Schema20Choice(Schema27Value(SymbolRow, 3), "|variable|field|") = 0 OrElse _
       Schema27Value(TypeRow, 4) <> StorageFact.Primitive OrElse Schema27Number(TypeRow, 6) <> 0 OrElse _
       Schema27Number(TypeRow, 5) <> 0 OrElse Schema27Number(TypeRow, 9) <> 1 Then Return -1
    Dim As LongInt ElementBytes = Schema27Number(SymbolRow, 13)
    If ElementBytes < 1 Then Return -1
    Dim As Integer Rank = 0
    Dim As LongInt BoundRows(0 To NATIVE_BUFFER_RANK_LIMIT - 1)
    Dim As LongInt RowIndex = Schema27First("A")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "native buffer bounds budget exceeded", FailureText) = 0 Then Return 0
        If Schema27Value(RowIndex, 1) = SymbolText Then
            If Schema27Value(RowIndex, 4) <> "fixed" Then Return -1
            Dim As LongInt RowRank = Schema27Number(RowIndex, 2), Ordinal = Schema27Number(RowIndex, 3)
            If RowRank < 1 OrElse RowRank > NATIVE_BUFFER_RANK_LIMIT Then Return -1
            If Ordinal < 0 OrElse Ordinal >= RowRank OrElse (Rank > 0 AndAlso Rank <> RowRank) Then
                FailureText = "native buffer array rank is inconsistent": Return 0
            End If
            Rank = CInt(RowRank)
            If BoundRows(Ordinal) > 0 Then
                For FieldNumber As Integer = 2 To 6
                    If Schema27Value(BoundRows(Ordinal), FieldNumber) <> Schema27Value(RowIndex, FieldNumber) Then
                        FailureText = "native buffer array bounds disagree": Return 0
                    End If
                Next FieldNumber
            End If
            BoundRows(Ordinal) = RowIndex
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As ULongInt ElementCount = 1, ElementOffset = 0
    If Rank > 0 Then
        Dim As SemanticExpressionFact SubscriptFact
        If NativeBufferInputReceipt(StorageFact, "array-subscript-symbol", SubscriptFact, WorkLeft, FailureText) = 0 Then Return 0
        IdentityText = LTrim(Str(SubscriptFact.Identity))
        If ExpressionReceiptNumber(IdentityText, "array-subscript-symbol") <> StorageFact.SymbolId OrElse _
           ExpressionReceiptNumber(IdentityText, "array-subscript-rank") <> Rank Then Return -1
        ' FBC lays out the rightmost dimension contiguously. Selected index
        ' constants include the compiler's target-width argument conversions.
        For Ordinal As Integer = 0 To Rank - 1
            If SemanticValueSpendWork(WorkLeft, "native buffer subscript budget exceeded", FailureText) = 0 Then Return 0
            If BoundRows(Ordinal) = 0 Then FailureText = "native buffer array bound is unavailable": Return 0
            Dim As LongInt LowerValue = Schema27Number(BoundRows(Ordinal), 5), UpperValue = Schema27Number(BoundRows(Ordinal), 6)
            If UpperValue < LowerValue Then Return -1
            Dim As ULongInt Span = CULngInt(UpperValue) - CULngInt(LowerValue)
            If Span >= &h7fffffffffffffffULL Then Return -1
            Span += 1
            If ElementCount > &h7fffffffffffffffULL \ Span Then Return -1
            Dim As SemanticExpressionFact IndexFact
            If SemanticExpressionRead(ExpressionReceiptNumber(IdentityText, _
                "array-subscript-selected-index:" + LTrim(Str(Ordinal))), IndexFact) = 0 Then
                FailureText = "native buffer selected index is unavailable": Return 0
            End If
            Dim As LongInt IndexValue
            If IndexFact.ClassId <> 16 OrElse Schema20Choice(IndexFact.ValueKind, "|signed|unsigned|") = 0 OrElse _
               FblintParseSemanticSignedInteger(IndexFact.ValueText, IndexValue) = 0 Then Return -1
            If IndexValue < LowerValue OrElse IndexValue > UpperValue Then Return -1
            ElementCount *= Span
            ElementOffset = ElementOffset * Span + (CULngInt(IndexValue) - CULngInt(LowerValue))
        Next Ordinal
        Dim As LongInt ReceiptCount
        If FblintParseSemanticSignedInteger(Schema27Value(Schema27Find("K", "symbol", SymbolText, "array-elements"), 4), ReceiptCount) = 0 OrElse _
           ReceiptCount < 1 OrElse CULngInt(ReceiptCount) <> ElementCount Then
            FailureText = "native buffer total extent is unavailable": Return 0
        End If
    ElseIf StorageFact.ClassId = 18 Then
        FailureText = "native buffer indexed storage lacks bounds": Return 0
    End If
    ' A constant payload cannot exceed this query's unit limit. Saturation
    ' avoids overflowing byte-size multiplication without overstating capacity.
    Dim As ULongInt RemainingElements = ElementCount - ElementOffset
    ' Each fixed ZString element is its own string buffer. Adjacent strings
    ' are not spare capacity, even though the array is contiguous in memory.
    If StorageFact.Primitive = "zstring" Then RemainingElements = 1
    Capacity = SEMANTIC_STRING_UNIT_LIMIT + 1
    If RemainingElements <= Capacity \ CULngInt(ElementBytes) Then Capacity = RemainingElements * CULngInt(ElementBytes)
    Return -1
End Function

Function NativeBufferCopyFits(ByRef Snapshot As SemanticCallIndex, ByVal Slot As LongInt, _
    ByRef Fits As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String, _
    ByVal HasCheckedBound As Integer = 0) As Integer
    Fits = 0
    Dim As SemanticExpressionFact Destination, SourceFact
    Dim As LongInt ArgumentSlot
    If SemanticCallArgument(Snapshot, Slot, 0, ArgumentSlot, Destination, WorkLeft, FailureText) = 0 OrElse _
       SemanticCallArgument(Snapshot, Slot, 1, ArgumentSlot, SourceFact, WorkLeft, FailureText) = 0 Then Return 0
    Dim As ULong Units()
    Dim As Integer UnitCount, Known
    If SemanticStringConstantUnits(SourceFact, 0, Units(), UnitCount, Known, WorkLeft, FailureText) = 0 Then Return 0
    If Known = 0 Then Return -1
    ' C strings terminate at the first NUL, unlike FB's length-delimited STRING.
    For Position As Integer = 0 To UnitCount - 1
        If Units(Position) = 0 Then UnitCount = Position: Exit For
    Next Position
    Dim As ULongInt Capacity
    If NativeBufferFixedCapacity(Destination, Capacity, WorkLeft, FailureText) = 0 Then Return 0
    Fits = (Capacity >= CULngInt(UnitCount) + 1)
    If Fits AndAlso HasCheckedBound Then
        Dim As SemanticExpressionFact BoundFact
        If SemanticCallArgument(Snapshot, Slot, 2, ArgumentSlot, BoundFact, WorkLeft, FailureText) = 0 Then Return 0
        Dim As LongInt ValueRow = Schema27Find("C", "node", _
            Schema27Value(Snapshot.Nodes(Snapshot.Nodes(ArgumentSlot).LeftSlot).RowIndex, 1))
        ' The selected size_t value, not the source's pre-conversion integer,
        ' limits a fortified copy. A smaller bound can deliberately abort.
        Fits = (Schema27Value(ValueRow, 3) = "unsigned" AndAlso _
            ValULng(Schema27Value(ValueRow, 4)) >= CULngInt(UnitCount) + 1)
    End If
    Return -1
End Function

Function NativeTemporaryTemplate(ByRef Snapshot As SemanticCallIndex, ByVal Slot As LongInt, _
    ByRef AliasText As String, ByRef MessageText As String, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    MessageText = ""
    Dim As SemanticExpressionFact TemplateFact
    Dim As LongInt ArgumentSlot
    If SemanticCallArgument(Snapshot, Slot, 0, ArgumentSlot, TemplateFact, WorkLeft, FailureText) = 0 Then Return 0
    Dim As ULong Units()
    Dim As Integer UnitCount, Known
    If SemanticStringConstantUnits(TemplateFact, 0, Units(), UnitCount, Known, WorkLeft, FailureText) = 0 Then Return 0
    If Known = 0 Then Return -1
    For Position As Integer = 0 To UnitCount - 1
        If Units(Position) = 0 Then UnitCount = Position: Exit For
    Next Position
    If AliasText = "mkstemps" Then
        Dim As SemanticExpressionFact SuffixFact
        If SemanticCallArgument(Snapshot, Slot, 1, ArgumentSlot, SuffixFact, WorkLeft, FailureText) = 0 Then Return 0
        Dim As LongInt ValueRow = Schema27Find("C", "node", _
            Schema27Value(Snapshot.Nodes(Snapshot.Nodes(ArgumentSlot).LeftSlot).RowIndex, 1))
        If Schema20Choice(Schema27Value(ValueRow, 3), "|signed|unsigned|") = 0 Then Return -1
        Dim As LongInt SuffixLength
        If FblintParseSemanticSignedInteger(Schema27Value(ValueRow, 4), SuffixLength) = 0 Then Return -1
        If SuffixLength < 0 OrElse SuffixLength > UnitCount Then
            MessageText = "temporary template has an invalid suffix length; it must fit inside the C string.": Return -1
        End If
        UnitCount -= CInt(SuffixLength)
    End If
    ' These APIs require six consecutive X bytes immediately before the suffix,
    ' not six X bytes scattered elsewhere in the pathname.
    Dim As Integer XCount = 0
    For Position As Integer = UnitCount - 1 To 0 Step -1
        If SemanticValueSpendWork(WorkLeft, "temporary template budget exceeded", FailureText) = 0 Then Return 0
        If Units(Position) <> Asc("X") Then Exit For
        XCount += 1
    Next Position
    If XCount < 6 Then MessageText = "temporary template lacks six consecutive X bytes immediately before its suffix; atomic creation will not accept this template."
    Return -1
End Function

#EndIf
' end of fb_linter_native_buffer_calls.bi
