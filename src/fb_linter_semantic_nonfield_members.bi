' Project: fb-linter compiler integration
' File: fb_linter_semantic_nonfield_members.bi
' Purpose: Validate compiler-selected non-field occurrence roles and receivers.
' Responsibilities: Binding/macro coverage, exact identities and module counts.
' Targets: Native schema-27 reader; no source-language reconstruction.
' Module API: Schema27ValidateNonfieldMembers.
' This file intentionally does NOT contain:
'     Member-name guesses or union diagnostic policy.
#Ifndef FB_LINTER_SEMANTIC_NONFIELD_MEMBERS_BI
#Define FB_LINTER_SEMANTIC_NONFIELD_MEMBERS_BI

' These are the schema's native symbol classes, independent of source names.
Const NONFIELD_SELECTION_FIELD_CLASS As LongInt = 12
Const NONFIELD_SELECTION_AGGREGATE_CLASS As LongInt = 10
Const NONFIELD_SELECTION_NAMESPACE_CLASS As LongInt = 8
Const NONFIELD_SELECTION_LIMIT As LongInt = 1000000
Const NONFIELD_SELECTION_WIRE_LIMIT As LongInt = 4294967295
Const NONFIELD_SELECTION_BINDING_PREFIX As String = "selected-nonfield-binding-"
Const NONFIELD_SELECTION_REFERENCE_PREFIX As String = "selected-nonfield-reference-"
Const NONFIELD_SELECTION_COUNT_PREFIX As String = "selected-nonfield-count:"

Private Function Schema27NonfieldNumber(ByRef Text As String, ByVal Minimum As LongInt, _
    ByRef Value As LongInt) As Integer
    If Schema20Decimal(Text, 0) = 0 OrElse FblintParseSemanticInteger(Text, Value) = 0 Then Return 0
    Return Value >= Minimum AndAlso Value <= NONFIELD_SELECTION_WIRE_LIMIT AndAlso Text = LTrim(Str(Value))
End Function

' Return -1 for a member, zero for an ordinary symbol and 1 for invalid
' ownership. Enum scopes are the only indirect declaration owners admitted;
' procedure locals do not become members of their enclosing type.
Private Function Schema27NonfieldMember(ByVal SymbolRow As LongInt) As Integer
    If SymbolRow = 0 Then Return 1
    If Schema27Number(SymbolRow, 3) = NONFIELD_SELECTION_FIELD_CLASS Then Return 0
    Dim As String OwnerText = Schema27Value(SymbolRow, 11)
    For Depth As Integer = 0 To 63
        If OwnerText = "0" Then Return 0
        Dim As LongInt OwnerRow = Schema27Find("S", OwnerText)
        If OwnerRow = 0 Then Return 1
        If Schema27Rows(OwnerRow).ModuleOrdinal <> Schema27Rows(SymbolRow).ModuleOrdinal Then Return 1
        Select Case Schema27Number(OwnerRow, 3)
            Case NONFIELD_SELECTION_AGGREGATE_CLASS: Return -1
            Case 9 ' Native ENUM scope; the compiler uses the same bounded walk.
                OwnerText = Schema27Value(OwnerRow, 11)
            Case Else: Return 0
        End Select
    Next Depth
    Return 1
End Function

Private Function Schema27NonfieldReceiver(ByVal FieldRow As LongInt, ByRef Payload As String, _
    ByVal ModuleOrdinal As LongInt) As Integer
    If FieldRow = 0 OrElse Schema27NonfieldMember(FieldRow) <> -1 OrElse _
       Schema27Rows(FieldRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
    Dim As String RoleText = FblintTsvField(Payload, 0)
    Dim As String ReceiverText = FblintTsvField(Payload, 1)
    Dim As LongInt ReceiverId
    If Schema27NonfieldNumber(ReceiverText, 0, ReceiverId) = 0 Then Return 0
    If RoleText = "symbol" Then Return ReceiverId = 0
    If Schema20Choice(RoleText, "|expression|type|") = 0 OrElse ReceiverId = 0 Then Return 0
    Dim As LongInt ReceiverRow = Schema27Find("S", ReceiverText)
    If ReceiverRow = 0 Then Return 0
    Return Schema27Number(ReceiverRow, 3) = NONFIELD_SELECTION_AGGREGATE_CLASS AndAlso _
        Schema27Rows(ReceiverRow).ModuleOrdinal = ModuleOrdinal
End Function

Function Schema27ValidateNonfieldMembers() As Integer
    Dim As LongInt ModuleCount = Schema27Count("M")
    Dim As UByte Available(), Marked()
    Dim As LongInt Observed(), Closed()
    ReDim Available(0 To ModuleCount), Observed(0 To ModuleCount), Closed(0 To ModuleCount)
    Dim As Integer AnyAvailable
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        Dim As String ModuleText = LTrim(Str(ModuleOrdinal))
        Available(ModuleOrdinal) = Abs(Schema27Value(Schema27Find("CAP", ModuleText, "selected-nonfield-member-roles"), 3) = "available")
        AnyAvailable Or= Available(ModuleOrdinal)
        Closed(ModuleOrdinal) = -1
    Next ModuleOrdinal
    ' Legacy producers add no row-sized allocation or binding/macro passes.
    ' An unexpected observation still fails instead of implying availability.
    Dim As Integer MarkedReady
    Dim As LongInt WorkLeft = Schema27RowCount * 4 + 8000000
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        If Left(KeyText, 18) = "selected-nonfield-" Then
            Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
            If ModuleOrdinal < 1 OrElse ModuleOrdinal > ModuleCount Then Return 0
            If Available(ModuleOrdinal) = 0 OrElse Schema27Value(RowIndex, 1) <> "symbol" OrElse _
               Schema27Rows(RowIndex).AliasIndex <> 0 OrElse Len(KeyText) > 64 Then Return 0
            Dim As String OwnerText = Schema27Value(RowIndex, 2)
            Dim As String Payload = Schema27Value(RowIndex, 4)
            If Len(Payload) > 128 Then Return 0
            Dim As LongInt OwnerRow = Schema27Find("S", OwnerText)
            If OwnerRow = 0 OrElse Schema27Rows(OwnerRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
            Dim As LongInt Identity, SelectedRow
            If Left(KeyText, Len(NONFIELD_SELECTION_COUNT_PREFIX)) = NONFIELD_SELECTION_COUNT_PREFIX Then
                Dim As String IdentityText = Mid(KeyText, Len(NONFIELD_SELECTION_COUNT_PREFIX) + 1)
                Dim As LongInt CountValue
                If Schema27NonfieldNumber(IdentityText, 1, Identity) = 0 OrElse Identity <> ModuleOrdinal OrElse _
                   Schema27NonfieldNumber(Payload, 0, CountValue) = 0 OrElse CountValue > NONFIELD_SELECTION_LIMIT OrElse _
                   Closed(ModuleOrdinal) >= 0 OrElse Schema27Number(OwnerRow, 3) <> NONFIELD_SELECTION_NAMESPACE_CLASS OrElse _
                   Schema27Value(OwnerRow, 11) <> "0" Then Return 0
                Closed(ModuleOrdinal) = CountValue
            ElseIf Left(KeyText, Len(NONFIELD_SELECTION_BINDING_PREFIX)) = NONFIELD_SELECTION_BINDING_PREFIX Then
                Dim As String IdentityText = Mid(KeyText, Len(NONFIELD_SELECTION_BINDING_PREFIX) + 1)
                If Schema27NonfieldNumber(IdentityText, 1, Identity) = 0 OrElse FblintTsvFieldCount(Payload) <> 2 Then Return 0
                SelectedRow = Schema27Find("B", IdentityText)
                If SelectedRow = 0 OrElse Schema27Rows(SelectedRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
                If MarkedReady = 0 Then
                    ReDim Marked(0 To Schema27RowCount): MarkedReady = -1
                End If
                If Schema27Value(SelectedRow, 1) <> OwnerText OrElse Schema27Value(SelectedRow, 2) <> "reference" OrElse _
                   Marked(SelectedRow) OrElse Schema27NonfieldReceiver(OwnerRow, Payload, ModuleOrdinal) = 0 Then Return 0
                Marked(SelectedRow) = 1
                Observed(ModuleOrdinal) += 1
            ElseIf Left(KeyText, Len(NONFIELD_SELECTION_REFERENCE_PREFIX)) = NONFIELD_SELECTION_REFERENCE_PREFIX Then
                Dim As String IdentityText = Mid(KeyText, Len(NONFIELD_SELECTION_REFERENCE_PREFIX) + 1)
                If Schema27NonfieldNumber(IdentityText, 1, Identity) = 0 OrElse FblintTsvFieldCount(Payload) <> 3 Then Return 0
                Dim As String RoleText = "reference-" + IdentityText
                SelectedRow = Schema27Find("MR", "symbol", OwnerText, RoleText)
                Dim As String ExpansionText = FblintTsvField(Payload, 2)
                Dim As LongInt ExpansionId
                If SelectedRow = 0 OrElse Schema27NonfieldNumber(ExpansionText, 1, ExpansionId) = 0 Then Return 0
                If MarkedReady = 0 Then
                    ReDim Marked(0 To Schema27RowCount): MarkedReady = -1
                End If
                Dim As LongInt InvocationRow = Schema27Find("MI", ExpansionText)
                If InvocationRow = 0 OrElse Schema27Rows(InvocationRow).ModuleOrdinal <> ModuleOrdinal OrElse _
                   Schema27Value(SelectedRow, 3) <> ExpansionText OrElse Marked(SelectedRow) OrElse _
                   Schema27NonfieldReceiver(OwnerRow, Payload, ModuleOrdinal) = 0 Then Return 0
                Marked(SelectedRow) = 1
                Observed(ModuleOrdinal) += 1
            Else
                Return 0
            End If
            If Observed(ModuleOrdinal) > NONFIELD_SELECTION_LIMIT Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If AnyAvailable = 0 Then Return WorkLeft >= 0
    ' Metadata alone is insufficient: every retained non-field B/MR reference
    ' must be claimed by exactly one matching role observation.
    Dim As String Tags(0 To 1) = {"B", "MR"}
    For TagIndex As Integer = 0 To UBound(Tags)
        RowIndex = Schema27First(Tags(TagIndex))
        Do While RowIndex > 0 AndAlso WorkLeft >= 0
            WorkLeft -= 1
            Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
            If ModuleOrdinal < 1 OrElse ModuleOrdinal > ModuleCount Then Return 0
            If Available(ModuleOrdinal) Then
                Dim As String FieldText
                If TagIndex = 0 Then
                    If Schema27Value(RowIndex, 2) = "reference" Then FieldText = Schema27Value(RowIndex, 1)
                ElseIf Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(Schema27Value(RowIndex, 4), 10) = "reference-" Then
                    FieldText = Schema27Value(RowIndex, 2)
                End If
                If Len(FieldText) Then
                    Dim As LongInt FieldRow = Schema27Find("S", FieldText)
                    Dim As Integer Membership = Schema27NonfieldMember(FieldRow)
                    If Membership > 0 Then Return 0
                    If Membership < 0 AndAlso (MarkedReady = 0 OrElse Marked(RowIndex) = 0) Then Return 0
                End If
            End If
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
    Next TagIndex
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        If Available(ModuleOrdinal) AndAlso Closed(ModuleOrdinal) <> Observed(ModuleOrdinal) Then Return 0
    Next ModuleOrdinal
    Return WorkLeft >= 0
End Function

#EndIf
' end of fb_linter_semantic_nonfield_members.bi
