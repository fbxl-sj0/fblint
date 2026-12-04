' Project: fb-linter compiler integration
' File: fb_linter_semantic_logical_storage.bi
' Purpose: Validate original logical, comparison and string storage before lowering.
' Responsibilities: Typed forests, native EX ownership and capability coverage.
' This file intentionally does NOT create executable nodes or parse expressions.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_LOGICAL_STORAGE_BI
#Define FB_LINTER_SEMANTIC_LOGICAL_STORAGE_BI

Type LogicalStorage
    ExpressionRow As LongInt
    InputStorage As AssignmentStorage
End Type

' Native string inputs have no pointer indirection. The low nine dtype bits
' contain the primitive type and pointer depth; upper CONST flags are retained
' in the forest but do not make a string operation into another primitive.
Function Schema27StringInputs(ByVal ExpressionRow As LongInt) As Integer
    Dim As LongInt OriginalRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
    If Schema27Value(OriginalRow, 2) <> "binary" OrElse _
       Schema20Choice(Schema27Value(OriginalRow, 3), "|add|concatenate|") = 0 Then Return 0
    For FieldIndex As Integer = 4 To 5
        Dim As LongInt InputRow = Schema27Find("E", Schema27Value(OriginalRow, FieldIndex))
        If InputRow = 0 Then Return 0
        Dim As LongInt Dtype = Schema27Number(InputRow, 12) And &H1FFll
        If (Dtype And &H1E0) <> 0 Then Return 0
        Dim As String Primitive = Schema27PrimitiveName(Dtype, Schema27Rows(InputRow).ModuleOrdinal)
        If Schema20Choice(Primitive, "|zstring|wstring|string|fixed-string|") = 0 Then Return 0
    Next FieldIndex
    Return -1
End Function

Function IndexLogicalStorage(Stores() As LogicalStorage, ByRef StoreCount As LongInt, _
    NodeRows() As Long, ByRef NodeCount As LongInt, Slots() As Long, ByVal Comparisons As Integer = 0) As Integer
    ' All observations use the same bounded forest contract. The default mode
    ' retains the original short-circuit owner and coverage requirements.
    Dim As String StorageKey = IIf(Comparisons, "comparison-storage", "logical-storage")
    Dim As String TreeKey = IIf(Comparisons, "comparison-tree:", "logical-tree:")
    Dim As String Capability = IIf(Comparisons, "original-comparison-storage-trees", "original-logical-storage-trees")
    Dim As String Operations = IIf(Comparisons, _
        "|equal|not-equal|less-than|less-or-equal|greater-than|greater-or-equal|", "|logical-and|logical-or|")
    If Comparisons = 2 Then
        StorageKey = "string-storage": TreeKey = "string-tree:"
        Capability = "original-string-storage-trees": Operations = "|add|concatenate|"
    End If
    Dim As Integer TreeKeyLength = Len(TreeKey)
    StoreCount = 0: NodeCount = 0
    ReDim Stores(0 To 31): ReDim NodeRows(0 To 63): ReDim Slots(0 To Schema27RowCount)
    Dim As LongInt WorkLeft = 16000000
    For Phase As Integer = 0 To 1
        Dim As LongInt RowIndex = Schema27First("K")
        Do While RowIndex > 0
            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
            Dim As String Key = Schema27Value(RowIndex, 3)
            If Key = StorageKey OrElse Left(Key, TreeKeyLength) = TreeKey Then
                Dim As String Payload = Schema27Value(RowIndex, 4)
                WorkLeft -= Len(Key) + Len(Payload): If WorkLeft < 0 Then Return 0
                Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(RowIndex, 2))
                Dim As LongInt OriginalRow = Schema27Find("EX", Schema27Value(RowIndex, 2))
                Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
                If Schema27Value(RowIndex, 1) <> "expression" OrElse ExpressionRow = 0 OrElse _
                   Schema27Rows(ExpressionRow).ModuleOrdinal <> ModuleOrdinal OrElse _
                   Schema27Value(OriginalRow, 2) <> "binary" OrElse _
                   Schema20Choice(Schema27Value(OriginalRow, 3), Operations) = 0 OrElse _
                   Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), Capability), 3) <> "available" Then Return 0
                If Comparisons = 2 AndAlso Schema27StringInputs(ExpressionRow) = 0 Then Return 0
                If Phase = 0 AndAlso Key = StorageKey Then
                    Dim As LongInt LeftRoot, RightRoot, Count
                    If Slots(ExpressionRow) OrElse FblintTsvFieldCount(Payload) <> 3 OrElse _
                       AssignmentInputDecimal(FblintTsvField(Payload, 0), 1, LeftRoot) = 0 OrElse _
                       AssignmentInputDecimal(FblintTsvField(Payload, 1), 1, RightRoot) = 0 OrElse _
                       AssignmentInputDecimal(FblintTsvField(Payload, 2), 1, Count) = 0 Then Return 0
                    If LeftRoot <> 1 OrElse RightRoot <= LeftRoot OrElse RightRoot > Count OrElse _
                       Count < 2 OrElse Count > 65536 OrElse Count > Schema27RowCount - NodeCount Then Return 0
                    StoreCount += 1
                    If StoreCount > UBound(Stores) Then ReDim Preserve Stores(0 To (UBound(Stores) + 1) * 2 - 1)
                    Slots(ExpressionRow) = CLng(StoreCount)
                    With Stores(StoreCount)
                        .ExpressionRow = ExpressionRow
                        .InputStorage.PropertyRow = RowIndex: .InputStorage.NodeBase = NodeCount: .InputStorage.NodeCount = Count
                        .InputStorage.LeftRoot = LeftRoot: .InputStorage.RightRoot = RightRoot
                        .InputStorage.Input.LeftRow = Schema27Find("E", Schema27Value(OriginalRow, 4))
                        .InputStorage.Input.RightRow = Schema27Find("E", Schema27Value(OriginalRow, 5))
                        If .InputStorage.Input.LeftRow = 0 OrElse .InputStorage.Input.RightRow = 0 Then Return 0
                    End With
                    NodeCount += Count
                    Do While NodeCount > UBound(NodeRows)
                        ReDim Preserve NodeRows(0 To (UBound(NodeRows) + 1) * 2 - 1)
                    Loop
                ElseIf Phase = 1 AndAlso Left(Key, TreeKeyLength) = TreeKey Then
                    Dim As LongInt Slot = Slots(ExpressionRow), Identity, LeftId, RightId
                    If Slot = 0 OrElse Len(Key) > 32 OrElse _
                       AssignmentInputDecimal(Mid(Key, TreeKeyLength + 1), 1, Identity) = 0 Then Return 0
                    With Stores(Slot).InputStorage
                        If Identity > .NodeCount OrElse NodeRows(.NodeBase + Identity) Then Return 0
                        If AssignmentStorageNode(Payload, Identity, ModuleOrdinal, LeftId, RightId) = 0 OrElse _
                           LeftId > .NodeCount OrElse RightId > .NodeCount Then Return 0
                        NodeRows(.NodeBase + Identity) = CLng(RowIndex)
                    End With
                End If
            End If
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
    Next Phase
    Dim As LongInt OriginalRow = Schema27First("EX")
    Do While OriginalRow > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Schema27Value(OriginalRow, 2) = "binary" AndAlso _
           Schema20Choice(Schema27Value(OriginalRow, 3), Operations) Then
            Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(OriginalRow, 1))
            If ExpressionRow = 0 Then Return 0
            If Comparisons <> 2 OrElse Schema27StringInputs(ExpressionRow) Then
                If Schema27Value(Schema27Find("CAP", LTrim(Str(Schema27Rows(ExpressionRow).ModuleOrdinal)), _
                   Capability), 3) = "available" AndAlso Slots(ExpressionRow) = 0 Then Return 0
            End If
        End If
        OriginalRow = Schema27Rows(OriginalRow).NextTag
    Loop
    For Slot As LongInt = 1 To StoreCount
        With Stores(Slot).InputStorage
            Dim As Long Depths(0 To .NodeCount)
            For Identity As LongInt = 1 To .NodeCount
                Depths(Identity) = -1
            Next Identity
            Depths(.LeftRoot) = 0: Depths(.RightRoot) = 0
            For Identity As LongInt = 1 To .NodeCount
                WorkLeft -= 1: If WorkLeft < 0 Then Return 0
                Dim As LongInt NodeRow = NodeRows(.NodeBase + Identity)
                If NodeRow = 0 OrElse Depths(Identity) < 0 OrElse Depths(Identity) > 64 Then Return 0
                Dim As String Payload = Schema27Value(NodeRow, 4)
                If Depths(Identity) = 64 AndAlso FblintTsvField(Payload, 15) <> "opaque" Then Return 0
                If Identity = .LeftRoot OrElse Identity = .RightRoot Then
                    Dim As LongInt ExpressionRow = IIf(Identity = .LeftRoot, .Input.LeftRow, .Input.RightRow)
                    If FblintTsvField(Payload, 0) <> Schema27Value(ExpressionRow, 8) OrElse _
                       FblintTsvField(Payload, 1) <> Schema27Value(ExpressionRow, 12) OrElse _
                       FblintTsvField(Payload, 2) <> Schema27Value(ExpressionRow, 14) OrElse _
                       FblintTsvField(Payload, 3) <> Schema27Value(ExpressionRow, 13) Then Return 0
                End If
                For FieldIndex As Integer = 13 To 14
                    Dim As LongInt Child = ValLng(FblintTsvField(Payload, FieldIndex))
                    If Child Then
                        If Depths(Child) >= 0 Then Return 0
                        Depths(Child) = Depths(Identity) + 1
                    End If
                Next FieldIndex
            Next Identity
        End With
    Next Slot
    Return -1
End Function

Function Schema27ValidateLogicalStorage() As Integer
    Dim As LogicalStorage Stores()
    Dim As Long NodeRows(), Slots()
    Dim As LongInt StoreCount, NodeCount
    Return IndexLogicalStorage(Stores(), StoreCount, NodeRows(), NodeCount, Slots())
End Function

Function IndexComparisonStorage(Stores() As LogicalStorage, ByRef StoreCount As LongInt, _
    NodeRows() As Long, ByRef NodeCount As LongInt, Slots() As Long) As Integer
    Return IndexLogicalStorage(Stores(), StoreCount, NodeRows(), NodeCount, Slots(), -1)
End Function

Function Schema27ValidateComparisonStorage() As Integer
    Dim As LogicalStorage Stores()
    Dim As Long NodeRows(), Slots()
    Dim As LongInt StoreCount, NodeCount
    Return IndexComparisonStorage(Stores(), StoreCount, NodeRows(), NodeCount, Slots())
End Function

Function Schema27ValidateStringStorage() As Integer
    Dim As LogicalStorage Stores()
    Dim As Long NodeRows(), Slots()
    Dim As LongInt StoreCount, NodeCount
    Return IndexLogicalStorage(Stores(), StoreCount, NodeRows(), NodeCount, Slots(), 2)
End Function

#EndIf
' end of fb_linter_semantic_logical_storage.bi
