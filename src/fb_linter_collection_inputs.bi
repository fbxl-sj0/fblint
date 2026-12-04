' Project: fb-linter native array use
' File: fb_linter_collection_inputs.bi
' Purpose: Close source array mutations against their compiler observations.
' Responsibilities: Local storage paths, source mutation closure and bounded use groups.
' This file intentionally does NOT infer collection APIs or remove side effects.
#Ifndef FB_LINTER_COLLECTION_INPUTS_BI
#Define FB_LINTER_COLLECTION_INPUTS_BI

Const COLLECTION_WORK_LIMIT As LongInt = 64000000
Const COLLECTION_SITE_LIMIT As LongInt = 100000

Type CollectionLocal
    DeclarationLocation As LongInt
    DeclarationStatement As LongInt
    Mutations As LongInt
    Blocked As Integer
End Type

Type CollectionUse
    KeyText As String
    SymbolId As LongInt
    StatementRow As LongInt
    LocationRow As LongInt
    BindingCount As LongInt
    ExpressionRow As LongInt
    ExpressionCount As LongInt
    Mutation As Integer
    Query As Integer
    NextHash As Long
End Type

Type CollectionMutationInput
    PropertyRow As LongInt
    SymbolId As LongInt
    StatementRow As LongInt
    LocationRow As LongInt
    DirectPlace As Integer
    Generated As Integer
    KindText As String
    RelationCount As Integer
    OriginCount As Integer
End Type

Private Function CollectionCandidate(ByVal SymbolId As LongInt) As Integer
    With ContractSymbols(SymbolId)
        If .CanonicalId <> SymbolId OrElse .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR OrElse _
           .OriginText <> "source" OrElse .StorageText <> "local" OrElse .ArrayRank = 0 OrElse _
           (.Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_LOCAL) = 0 Then Return 0
        Dim As LongInt Rejected = FBLINT_SEMANTIC_SYMBOL_ATTRIB_SHARED Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_STATIC Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_EXTERN Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or _
            FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC
        If (.Attributes And Rejected) <> 0 OrElse .OwnerId < 1 OrElse .OwnerId > UBound(ContractSymbols) Then Return 0
        Dim As LongInt OwnerId = .OwnerId
        ' Native SCOPE symbols (class 15) own nested locals. The enclosing
        ' procedure owns opacity and the externally visible storage boundary.
        For Depth As Integer = 0 To MEMORY_SEMANTIC_DEPTH_LIMIT
            If OwnerId < 1 OrElse OwnerId > UBound(ContractSymbols) Then Return 0
            If ContractSymbols(OwnerId).ClassId <> 15 Then Exit For
            OwnerId = ContractSymbols(OwnerId).OwnerId
        Next Depth
        If OwnerId < 1 OrElse OwnerId > UBound(ContractSymbols) Then Return 0
        If ContractSymbols(OwnerId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse _
           ContractSymbols(OwnerId).BodyHasOpaqueCode OrElse ContractSymbols(OwnerId).OriginText <> "source" Then Return 0
    End With
    Return -1
End Function

Private Function CollectionUseKey(ByVal SymbolId As LongInt, ByVal StatementRow As LongInt) As String
    Return Schema27Key("collection", LTrim(Str(SymbolId)), LTrim(Str(StatementRow)))
End Function

Private Function CollectionUseSlot(ByVal SymbolId As LongInt, ByVal StatementRow As LongInt, _
    Uses() As CollectionUse, Heads() As Long, ByRef WorkLeft As LongInt) As LongInt
    Dim As String KeyText = CollectionUseKey(SymbolId, StatementRow)
    Dim As Long Slot = Heads(Schema27Bucket(KeyText))
    Do While Slot > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        If Uses(Slot).KeyText = KeyText Then Return Slot
        Slot = Uses(Slot).NextHash
    Loop
    Return 0
End Function

' Preserve value versus address evaluation. A pointer loaded from an array
' element is a query, even if the pointee is then written. A record element's
' inline field has an address derived from the element itself and is a store.
Private Function CollectionStorage(ByRef Storage As AssignmentStorage, ByVal NodeId As LongInt, _
    NodeRows() As Long, ByVal AddressMode As Integer, ByRef WorkLeft As LongInt, ByVal Depth As Integer = 0) As LongInt
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    If NodeId < 1 OrElse NodeId > Storage.NodeCount Then Return 0
    Dim As String Payload = Schema27Value(NodeRows(Storage.NodeBase + NodeId), 4)
    WorkLeft -= Len(Payload)
    If FblintTsvField(Payload, 15) <> "complete" Then Return 0
    Dim As LongInt ClassId = ValLng(FblintTsvField(Payload, 0)), LeftId = ValLng(FblintTsvField(Payload, 13))
    Dim As LongInt RightId = ValLng(FblintTsvField(Payload, 14))
    If ClassId = 5 Then
        If FblintTsvField(Payload, 8) <> "0" OrElse FblintTsvField(Payload, 9) <> "0" OrElse _
           FblintTsvField(Payload, 10) <> "0" Then Return 0
        Return CollectionStorage(Storage, LeftId, NodeRows(), AddressMode, WorkLeft, Depth + 1)
    End If
    If AddressMode Then
        If ClassId = 6 Then Return CollectionStorage(Storage, LeftId, NodeRows(), 0, WorkLeft, Depth + 1)
        If ClassId = 3 AndAlso FblintTsvField(Payload, 4) = "add" AndAlso LeftId > 0 AndAlso RightId > 0 Then
            Dim As String LeftPayload = Schema27Value(NodeRows(Storage.NodeBase + LeftId), 4)
            Dim As String RightPayload = Schema27Value(NodeRows(Storage.NodeBase + RightId), 4)
            Dim As LongInt LeftType = ValLng(FblintTsvField(LeftPayload, 1)), RightType = ValLng(FblintTsvField(RightPayload, 1))
            If (LeftType And &H1E0) AndAlso (RightType And &H1E0) = 0 Then _
                Return CollectionStorage(Storage, LeftId, NodeRows(), -1, WorkLeft, Depth + 1)
            If (RightType And &H1E0) AndAlso (LeftType And &H1E0) = 0 Then _
                Return CollectionStorage(Storage, RightId, NodeRows(), -1, WorkLeft, Depth + 1)
        End If
        Return 0
    End If
    Select Case ClassId
    Case 18
        Dim As LongInt SymbolId = EnumCanonicalSymbolId(ValLng(FblintTsvField(Payload, 3)))
        If SymbolId > 0 AndAlso SymbolId <= UBound(ContractSymbols) AndAlso ContractSymbols(SymbolId).ArrayRank <> 0 Then Return SymbolId
    Case 19
        Dim As LongInt FieldId = EnumCanonicalSymbolId(ValLng(FblintTsvField(Payload, 3)))
        If FieldId < 1 OrElse ContractSymbols(FieldId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD OrElse _
           (ContractSymbols(FieldId).Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF) <> 0 Then Return 0
        Return CollectionStorage(Storage, LeftId, NodeRows(), 0, WorkLeft, Depth + 1)
    Case 20
        Return CollectionStorage(Storage, LeftId, NodeRows(), -1, WorkLeft, Depth + 1)
    End Select
    Return 0
End Function

Private Function IndexCollectionMutations(Inputs() As CollectionMutationInput, ByRef InputCount As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As Long Counts(), Seen(), CountRows()
    ReDim Counts(0 To Schema27Count("M")), Seen(0 To Schema27Count("M")), CountRows(0 To Schema27Count("M"))
    ReDim Inputs(0 To 31)
    InputCount = 0
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Do
        Dim As String RoleText = Schema27Value(RowIndex, 3)
        Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
        If Left(RoleText, Len("native-array-mutation-count:")) = "native-array-mutation-count:" Then
            Dim As LongInt Count
            If RoleText <> "native-array-mutation-count:" + LTrim(Str(ModuleOrdinal)) OrElse _
               Schema27Value(RowIndex, 1) <> "symbol" OrElse CountRows(ModuleOrdinal) <> 0 OrElse _
               FblintParseSemanticInteger(Schema27Value(RowIndex, 4), Count) = 0 OrElse Count > Schema27RowCount OrElse Count > 1000000 OrElse _
               Schema27Value(RowIndex, 4) <> LTrim(Str(Count)) Then Exit Do
            Dim As LongInt Owner = Schema27Number(RowIndex, 2)
            If Owner < 1 OrElse Owner > UBound(ContractSymbols) OrElse ContractSymbols(Owner).ClassId <> 8 Then Exit Do
            Counts(ModuleOrdinal) = CLng(Count): CountRows(ModuleOrdinal) = CLng(RowIndex)
        ElseIf Left(RoleText, Len("native-array-mutation:")) = "native-array-mutation:" Then
            Dim As LongInt Ordinal, StatementId, SourceId, MacroId
            Dim As String Payload = Schema27Value(RowIndex, 4)
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse _
               FblintParseSemanticInteger(Mid(RoleText, Len("native-array-mutation:") + 1), Ordinal) = 0 OrElse Ordinal <> Seen(ModuleOrdinal) + 1 OrElse _
               RoleText <> "native-array-mutation:" + LTrim(Str(Ordinal)) OrElse FblintTsvFieldCount(Payload) <> 5 Then Exit Do
            If FblintParseSemanticInteger(FblintTsvField(Payload, 1), StatementId) = 0 OrElse StatementId < 1 OrElse _
               FblintParseSemanticInteger(FblintTsvField(Payload, 2), SourceId) = 0 OrElse SourceId < 1 OrElse _
               FblintParseSemanticInteger(FblintTsvField(Payload, 4), MacroId) = 0 Then Exit Do
            Dim As LongInt SymbolId = Schema27Number(RowIndex, 2), StatementRow = Schema27Find("ST", LTrim(Str(StatementId)))
            Dim As LongInt SourceRow = Schema27Find("SRC", LTrim(Str(SourceId)))
            Dim As String KindText = FblintTsvField(Payload, 0)
            Dim As String PlaceText = FblintTsvField(Payload, 3)
            If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) OrElse ContractSymbols(SymbolId).ArrayRank = 0 OrElse _
               StatementRow = 0 OrElse SourceRow = 0 OrElse _
               Schema27Rows(StatementRow).ModuleOrdinal <> ModuleOrdinal OrElse Schema27Rows(SourceRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Rows(Schema27Find("S", LTrim(Str(SymbolId)))).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Value(Schema27Find("STE", LTrim(Str(StatementId))), 3) <> "parsed" OrElse _
               Schema20Choice(PlaceText, "|variable|expanded|") = 0 OrElse _
               Schema20Choice(KindText, "|erase|redim|redim-preserve|") = 0 Then Exit Do
            If ContractSymbols(SymbolId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR Then Exit Do
            Dim As LongInt LocationRow = Schema27Find("LOC", "source-context", LTrim(Str(SourceId)), RoleText)
            Dim As LongInt MacroRow = Schema27Find("MR", "symbol", LTrim(Str(SymbolId)), RoleText)
            If MacroId = 0 Then
                If MacroRow <> 0 OrElse (PlaceText = "variable" AndAlso LocationRow = 0) Then Exit Do
                If LocationRow > 0 AndAlso Schema27Value(LocationRow, 4) <> LTrim(Str(SourceId)) Then Exit Do
            Else
                If MacroRow = 0 OrElse Schema27Number(MacroRow, 3) <> MacroId OrElse _
                   Schema27Find("MI", LTrim(Str(MacroId))) = 0 Then Exit Do
            End If
            Seen(ModuleOrdinal) += 1: InputCount += 1
            If InputCount > UBound(Inputs) Then ReDim Preserve Inputs(0 To (UBound(Inputs) + 1) * 2 - 1)
            With Inputs(InputCount)
                .PropertyRow = RowIndex: .SymbolId = SymbolId: .StatementRow = StatementRow
                .LocationRow = LocationRow: .DirectPlace = (PlaceText = "variable")
                .Generated = (MacroId <> 0 OrElse PlaceText = "expanded"): .KindText = KindText
            End With
        ElseIf Left(RoleText, Len("native-array-mutation")) = "native-array-mutation" Then
            Exit Do
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If RowIndex <> 0 OrElse WorkLeft < 0 Then FailureText = "array mutation observation is malformed": Return 0
    For ModuleOrdinal As LongInt = 1 To UBound(Counts)
        If CountRows(ModuleOrdinal) = 0 OrElse Counts(ModuleOrdinal) <> Seen(ModuleOrdinal) Then _
            FailureText = "array mutation coverage is incomplete": Return 0
    Next ModuleOrdinal
    ' An orphan relation or origin cannot survive removal of its property.
    For Phase As Integer = 0 To 2
        Dim As String Tag = IIf(Phase = 0, "H", IIf(Phase = 1, "LOC", "MR"))
        Dim As Integer RoleField = IIf(Phase = 0, 5, IIf(Phase = 1, 3, 4))
        RowIndex = Schema27First(Tag)
        Do While RowIndex > 0
            WorkLeft -= 1: If WorkLeft < 0 Then FailureText = "array mutation closure budget exceeded": Return 0
            Dim As String RoleText = Schema27Value(RowIndex, RoleField)
            If Left(RoleText, Len("native-array-mutation:")) = "native-array-mutation:" Then
                Dim As Integer Matched
                For Slot As LongInt = 1 To InputCount
                    WorkLeft -= 1: If WorkLeft < 0 Then Exit For
                    If Schema27Rows(RowIndex).ModuleOrdinal = Schema27Rows(Inputs(Slot).PropertyRow).ModuleOrdinal AndAlso _
                       Schema27Value(Inputs(Slot).PropertyRow, 3) = RoleText Then
                        If Phase = 0 Then
                            Inputs(Slot).RelationCount += 1
                            Matched = (Schema27Value(RowIndex, 1) = "symbol" AndAlso Schema27Number(RowIndex, 2) = Inputs(Slot).SymbolId AndAlso _
                                Schema27Value(RowIndex, 3) = "symbol" AndAlso Schema27Number(RowIndex, 4) = Inputs(Slot).SymbolId AndAlso _
                                Schema27Value(RowIndex, 6) = "0" AndAlso Inputs(Slot).RelationCount = 1)
                        ElseIf Phase = 1 Then
                            Inputs(Slot).OriginCount += 1
                            Matched = (RowIndex = Inputs(Slot).LocationRow)
                        Else
                            Matched = Inputs(Slot).Generated AndAlso Schema27Value(RowIndex, 1) = "symbol" AndAlso _
                                Schema27Number(RowIndex, 2) = Inputs(Slot).SymbolId
                        End If
                        Exit For
                    End If
                Next Slot
                If Matched = 0 Then FailureText = "array mutation observation has an orphan closure": Return 0
            End If
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
    Next Phase
    For Slot As LongInt = 1 To InputCount
        With Inputs(Slot)
            If .RelationCount <> 1 OrElse (.Generated = 0 AndAlso .OriginCount <> 1) Then _
                FailureText = "array mutation observation lacks a unique closure": Return 0
            If .Generated Then Continue For
            Dim As LongInt BindingOrdinal, MatchedBindings
            RowIndex = Schema27First("B")
            Do While RowIndex > 0
                WorkLeft -= 1: BindingOrdinal += 1
                If WorkLeft < 0 Then FailureText = "array mutation source join budget exceeded": Return 0
                If Schema27Number(RowIndex, 1) = .SymbolId AndAlso (Schema27Value(RowIndex, 2) = "reference" OrElse (.KindText <> "erase" AndAlso Schema27Value(RowIndex, 2) = "declaration")) Then
                    Dim As LongInt LocationRow = Schema27Find("LOC", "binding", LTrim(Str(BindingOrdinal)), "range")
                    Dim As LongInt OwnerRow = Schema27Find("OWN", "binding", LTrim(Str(BindingOrdinal)))
                    If LocationRow > 0 AndAlso OwnerRow > 0 AndAlso _
                       Schema27Value(OwnerRow, 3) = Schema27Value(.StatementRow, 1) AndAlso _
                       Schema27Value(LocationRow, 4) = Schema27Value(.LocationRow, 4) AndAlso _
                       Schema27Number(LocationRow, 9) >= Schema27Number(.LocationRow, 9) AndAlso _
                       Schema27Number(LocationRow, 10) <= Schema27Number(.LocationRow, 10) Then MatchedBindings += 1
                End If
                RowIndex = Schema27Rows(RowIndex).NextTag
            Loop
            If MatchedBindings <> 1 Then FailureText = "array mutation target disagrees with its source binding": Return 0
        End With
    Next Slot
    Return -1
End Function

#EndIf
' end of fb_linter_collection_inputs.bi
