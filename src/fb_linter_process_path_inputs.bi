' Project: fb-linter native process inputs
' File: fb_linter_process_path_inputs.bi
' Purpose: Resolve original filename inputs without source reconstruction.
' Responsibilities: Address receipt closure, character storage and formal defaults.
' This file intentionally does NOT select APIs or classify path spelling.
#Ifndef FB_LINTER_PROCESS_PATH_INPUTS_BI
#Define FB_LINTER_PROCESS_PATH_INPUTS_BI

Private Function ProcessPathAddressClosure(ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt Closed(), Observed(), ModuleCount = Schema27Count("M")
    Dim As UByte Seen()
    ReDim Closed(0 To ModuleCount), Observed(0 To ModuleCount), Seen(0 To Schema27RowCount)
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        Closed(ModuleOrdinal) = -1
        If ExpressionReceiptCapability(ModuleOrdinal, "pointer-address-input-closure") = 0 Then
            FailureText = "process paths require closed original address inputs": Return 0
        End If
    Next ModuleOrdinal
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then FailureText = "process path address closure budget exceeded": Return 0
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
        If Left(KeyText, Len("parsed-pointer-address-count:")) = "parsed-pointer-address-count:" Then
            Dim As LongInt ModuleRow = Schema27Find("M", Mid(KeyText, Len("parsed-pointer-address-count:") + 1))
            Dim As LongInt SymbolRow = Schema27Find("S", Schema27Value(RowIndex, 2))
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse Schema27Number(SymbolRow, 3) <> 8 OrElse _
               ModuleRow = 0 OrElse Schema27Rows(ModuleRow).ModuleOrdinal <> ModuleOrdinal OrElse Closed(ModuleOrdinal) <> -1 OrElse _
               FblintParseSemanticInteger(Schema27Value(RowIndex, 4), Closed(ModuleOrdinal)) = 0 Then
                FailureText = "process path address count is invalid": Return 0
            End If
        ElseIf Left(KeyText, Len("pointer-address-")) = "pointer-address-" Then
            Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 2))
            If Schema27Value(RowIndex, 1) <> "expression" OrElse ExpressionRow = 0 OrElse _
               Schema27Rows(ExpressionRow).ModuleOrdinal <> ModuleOrdinal Then
                FailureText = "process path address receipt has no expression": Return 0
            End If
            If KeyText = "pointer-address-kind" Then
                Dim As String KindText = Schema27Value(RowIndex, 4), IdentityText = Schema27Value(RowIndex, 2)
                Dim As SemanticExpressionFact Storage
                Dim As LongInt OperandRow = Schema27Find("K", "expression", IdentityText, "pointer-address-operand")
                Dim As LongInt TemporaryRow = Schema27Find("K", "expression", IdentityText, "pointer-address-temporary")
                Dim As LongInt DtypeRow = Schema27Find("K", "expression", IdentityText, "pointer-address-dtype")
                Dim As LongInt SubtypeRow = Schema27Find("K", "expression", IdentityText, "pointer-address-subtype")
                If Seen(ExpressionRow) OrElse Schema20Choice(KindText, "|strptr|varptr|address-of|") = 0 OrElse _
                   OperandRow = 0 OrElse TemporaryRow = 0 OrElse DtypeRow = 0 OrElse SubtypeRow = 0 OrElse _
                   SemanticExpressionRead(Schema27Number(OperandRow, 4), Storage) = 0 OrElse _
                   Storage.ModuleOrdinal <> ModuleOrdinal OrElse Storage.Dtype <> Schema27Number(DtypeRow, 4) OrElse _
                   Storage.SubtypeId <> Schema27Number(SubtypeRow, 4) OrElse _
                   Schema20Choice(Schema27Value(TemporaryRow, 4), "|0|1|") = 0 Then
                    FailureText = "process path address receipt is incomplete": Return 0
                End If
                Seen(ExpressionRow) = 1: Observed(ModuleOrdinal) += 1
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        If Closed(ModuleOrdinal) <> Observed(ModuleOrdinal) Then FailureText = "process path address count disagrees": Return 0
    Next ModuleOrdinal
    Return -1
End Function

' A pointer cast preserves an address; it does not transcode its storage.
' Only original intrinsic addresses and matching character-width views reach
' the constant reader. @String instead addresses a descriptor and is excluded.
Private Function ProcessPathStringStorage(ByRef PointerFact As SemanticExpressionFact, _
    ByRef Storage As SemanticExpressionFact, ByRef StorageBytes As Integer, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As SemanticExpressionFact Current = PointerFact
    For Depth As Integer = 0 To SEMANTIC_EXPRESSION_MACRO_DEPTH
        WorkLeft -= 1: If WorkLeft < 0 Then Exit For
        Dim As String IdentityText = LTrim(Str(Current.Identity))
        Dim As LongInt KindRow = Schema27Find("K", "expression", IdentityText, "pointer-address-kind")
        If KindRow Then
            Dim As LongInt OperandRow = Schema27Find("K", "expression", IdentityText, "pointer-address-operand")
            If SemanticExpressionRead(Schema27Number(OperandRow, 4), Storage) = 0 Then
                FailureText = "process path original storage is unavailable": Return 0
            End If
            If Storage.PointerDepth <> 0 OrElse Storage.SubtypeId <> 0 Then Return 0
            Dim As String KindText = Schema27Value(KindRow, 4)
            Dim As LongInt TemporaryRow = Schema27Find("K", "expression", IdentityText, "pointer-address-temporary")
            If Schema27Value(TemporaryRow, 4) <> "0" Then Return 0
            If Schema20Choice(Storage.Primitive, "|string|fixed-string|fixstr|zstring|wstring|") = 0 Then Return 0
            If Storage.Primitive = "string" AndAlso KindText <> "strptr" Then Return 0
            StorageBytes = 1
            If Storage.Primitive = "wstring" Then StorageBytes = CInt(Schema27Number( _
                Schema27Find("Y", LTrim(Str(Storage.ModuleOrdinal)), "7"), 4))
            If StorageBytes <> 1 AndAlso StorageBytes <> 2 AndAlso StorageBytes <> 4 Then
                FailureText = "process path storage character width is invalid": Return 0
            End If
            Return -1
        End If
        Dim As SemanticExpressionOperation Operation
        If SemanticExpressionGetOperation(Current, Operation) Then
            If Operation.Family = "group" Then
                Current = Operation.OriginalLeft
            ElseIf Operation.Family = "cast" AndAlso Schema27Value(Current.RowIndex, 11) <> "overloaded" AndAlso _
                   Current.PointerDepth = 1 AndAlso Operation.OriginalLeft.PointerDepth = 1 AndAlso _
                   Current.SubtypeId = 0 AndAlso Operation.OriginalLeft.SubtypeId = 0 Then
                Current = Operation.OriginalLeft
            Else
                Return 0
            End If
        Else
            Dim As SemanticExpressionFact Previous
            If SemanticExpressionPredecessor(Current, Previous) = 0 Then Return 0
            If Previous.Identity >= Current.Identity OrElse SemanticExpressionSameType(Current, Previous) = 0 Then Return 0
            Current = Previous
        End If
    Next Depth
    FailureText = "process path storage provenance budget exceeded": Return 0
End Function

' An explicit narrow pointer view reads stored bytes, not converted text.
' Character words come from the target-sized native constant reader. The
' compiler target's byte order, rather than the source file encoding, selects
' their layout. A final source-character terminator guarantees a byte zero.
Private Function ProcessPathNarrowView(Units() As ULong, ByRef Count As Integer, _
    ByVal StorageBytes As Integer, ByVal ModuleOrdinal As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As String ByteOrder = Schema27Value(Schema27Find("Q", LTrim(Str(ModuleOrdinal))), 7)
    If (StorageBytes <> 2 AndAlso StorageBytes <> 4) OrElse _
       (ByteOrder <> "little" AndAlso ByteOrder <> "big") Then
        FailureText = "process path memory view target layout is unavailable": Return 0
    End If
    Dim As ULong Bytes()
    Dim As Integer Capacity = SEMANTIC_STRING_UNIT_LIMIT, ByteCount
    If Count < Capacity \ StorageBytes - 1 Then Capacity = (Count + 1) * StorageBytes
    ReDim Bytes(0 To Capacity - 1)
    For Position As Integer = 0 To Count
        Dim As ULong UnitValue
        If Position < Count Then UnitValue = Units(Position)
        For ByteIndex As Integer = 0 To StorageBytes - 1
            WorkLeft -= 1
            If WorkLeft < 0 OrElse ByteCount >= Capacity Then
                FailureText = "process path memory view budget exceeded": Return 0
            End If
            Dim As Integer ShiftBits = ByteIndex * 8
            If ByteOrder = "big" Then ShiftBits = (StorageBytes - ByteIndex - 1) * 8
            Dim As ULong ByteValue = (UnitValue Shr ShiftBits) And 255UL
            If ByteValue = 0 Then
                If ByteCount = 0 Then
                    Erase Units: Count = 0: Return -1
                End If
                ReDim Units(0 To ByteCount - 1)
                For Slot As Integer = 0 To ByteCount - 1
                    Units(Slot) = Bytes(Slot)
                Next Slot
                Count = ByteCount: Return -1
            End If
            Bytes(ByteCount) = ByteValue: ByteCount += 1
        Next ByteIndex
    Next Position
    FailureText = "process path memory view has no character terminator": Return 0
End Function

' Constructor values can remain runtime CALL nodes even with constant inputs.
' Concatenation must happen before the final C-string truncation: CHR(0) is
' data in an FB String, while a WString operand is already zero terminated.
' Only primitive, built-in string operations participate. User calls and
' locale-dependent character conversions remain unknown.
Private Function ProcessPathValueUnits(ByRef Fact As SemanticExpressionFact, Units() As ULong, _
    ByRef Count As Integer, ByRef Known As Integer, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String, ByVal Depth As Integer = 0) As Integer
    If Depth > SEMANTIC_EXPRESSION_MACRO_DEPTH OrElse WorkLeft < 1 Then
        FailureText = "process path string evaluation budget exceeded": Return 0
    End If
    Dim As Integer SourceBytes
    If Fact.Primitive = "wstring" Then SourceBytes = CInt(Schema27Number( _
        Schema27Find("Y", LTrim(Str(Fact.ModuleOrdinal)), "7"), 4))
    If SemanticStringConstantUnits(Fact, SourceBytes, Units(), Count, Known, WorkLeft, FailureText) = 0 Then Return 0
    If Known Then Return -1
    If Fact.PointerDepth <> 0 OrElse Fact.SubtypeId <> 0 OrElse _
       Schema20Choice(Fact.Primitive, "|string|fixed-string|fixstr|zstring|wstring|") = 0 OrElse _
       Schema27Value(Fact.RowIndex, 11) = "overloaded" Then Return -1
    Dim As SemanticExpressionOperation Operation
    If SemanticExpressionGetOperation(Fact, Operation) = 0 Then Return -1
    If Operation.Family <> "binary" OrElse _
       (Operation.OperatorText <> "add" AndAlso Operation.OperatorText <> "concatenate") Then Return -1
    If Operation.OriginalLeft.PointerDepth <> 0 OrElse Operation.OriginalLeft.SubtypeId <> 0 OrElse _
       Operation.OriginalRight.PointerDepth <> 0 OrElse Operation.OriginalRight.SubtypeId <> 0 OrElse _
       Schema20Choice(Operation.OriginalLeft.Primitive, "|string|fixed-string|fixstr|zstring|wstring|") = 0 OrElse _
       Schema20Choice(Operation.OriginalRight.Primitive, "|string|fixed-string|fixstr|zstring|wstring|") = 0 Then Return -1
    Dim As ULong LeftUnits(), RightUnits()
    Dim As Integer LeftCount, RightCount, LeftKnown, RightKnown
    If ProcessPathValueUnits(Operation.OriginalLeft, LeftUnits(), LeftCount, LeftKnown, WorkLeft, FailureText, Depth + 1) = 0 OrElse _
       ProcessPathValueUnits(Operation.OriginalRight, RightUnits(), RightCount, RightKnown, WorkLeft, FailureText, Depth + 1) = 0 Then Return 0
    If LeftKnown = 0 OrElse RightKnown = 0 Then Return -1
    If LeftCount > SEMANTIC_STRING_UNIT_LIMIT - RightCount Then
        FailureText = "process path concatenation unit limit exceeded": Return 0
    End If
    Dim As Integer Capacity = LeftCount + RightCount
    If Capacity = 0 Then Known = -1: Count = 0: Return -1
    ReDim Units(0 To Capacity - 1): Count = 0
    For Operand As Integer = 0 To 1
        Dim As SemanticExpressionFact Child
        Dim As Integer ChildCount
        If Operand = 0 Then
            Child = Operation.OriginalLeft: ChildCount = LeftCount
        Else
            Child = Operation.OriginalRight: ChildCount = RightCount
        End If
        Dim As Integer ChildBytes
        If Child.Primitive = "wstring" Then ChildBytes = CInt(Schema27Number( _
            Schema27Find("Y", LTrim(Str(Child.ModuleOrdinal)), "7"), 4))
        For Position As Integer = 0 To ChildCount - 1
            WorkLeft -= 1
            If WorkLeft < 0 Then FailureText = "process path concatenation budget exceeded": Return 0
            Dim As ULong UnitValue
            If Operand = 0 Then UnitValue = LeftUnits(Position) Else UnitValue = RightUnits(Position)
            If SourceBytes <> 0 AndAlso UnitValue = 0 Then Exit For
            If (SourceBytes <> 0) <> (ChildBytes <> 0) AndAlso UnitValue > 127 Then
                Count = 0: Erase Units: Return -1
            End If
            Units(Count) = UnitValue: Count += 1
        Next Position
    Next Operand
    Known = -1
    Return -1
End Function

Private Function ProcessPathArgument(ByRef Calls As SemanticCallIndex, ByVal CallSlot As LongInt, _
    ByVal Ordinal As Integer, ByRef Argument As SemanticExpressionFact, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt ArgumentSlot
    If SemanticCallSelectedArgument(Calls, CallSlot, Ordinal, ArgumentSlot, WorkLeft, FailureText) = 0 Then Return 0
    Dim As LongInt RowIndex = Calls.Nodes(ArgumentSlot).RowIndex
    Select Case Schema27Property(Schema27Value(RowIndex, 1), "default-argument")
    Case "0"
        If SemanticCallArgumentInput(Schema27Number(RowIndex, 1), Argument) Then Return -1
    Case "1"
        Dim As String FormalText = Schema27Value(RowIndex, 9)
        Dim As LongInt DefaultRow = Schema27Find("K", "symbol", FormalText, "formal-default-expression")
        If SemanticExpressionRead(Schema27Number(DefaultRow, 4), Argument) Then Return -1
    End Select
    FailureText = "process path original or formal-default argument is unavailable": Return 0
End Function

#EndIf
' end of fb_linter_process_path_inputs.bi
