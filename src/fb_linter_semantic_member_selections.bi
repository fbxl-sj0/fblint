' Project: fb-linter compiler integration
' File: fb_linter_semantic_member_selections.bi
' Purpose: Validate compiler-selected field occurrence roles and receivers.
' Responsibilities: Binding/macro coverage, exact identities and module counts.
' This file intentionally does NOT classify member syntax from source text.
#Ifndef FB_LINTER_SEMANTIC_MEMBER_SELECTIONS_BI
#Define FB_LINTER_SEMANTIC_MEMBER_SELECTIONS_BI

' These are the schema's native symbol classes, independent of source names.
Const MEMBER_SELECTION_FIELD_CLASS As LongInt = 12
Const MEMBER_SELECTION_AGGREGATE_CLASS As LongInt = 10
Const MEMBER_SELECTION_NAMESPACE_CLASS As LongInt = 8
Const MEMBER_SELECTION_LIMIT As LongInt = 1000000
Const MEMBER_SELECTION_WIRE_LIMIT As LongInt = 4294967295
Const MEMBER_SELECTION_BINDING_PREFIX As String = "selected-member-binding-"
Const MEMBER_SELECTION_REFERENCE_PREFIX As String = "selected-member-reference-"
Const MEMBER_SELECTION_COUNT_PREFIX As String = "selected-member-count:"

Private Function Schema27MemberNumber(ByRef Text As String, ByVal Minimum As LongInt, _
    ByRef Value As LongInt) As Integer
    If Schema20Decimal(Text, 0) = 0 OrElse FblintParseSemanticInteger(Text, Value) = 0 Then Return 0
    Return Value >= Minimum AndAlso Value <= MEMBER_SELECTION_WIRE_LIMIT AndAlso Text = LTrim(Str(Value))
End Function

Private Function Schema27MemberReceiver(ByVal FieldRow As LongInt, ByRef Payload As String, _
    ByVal ModuleOrdinal As LongInt) As Integer
    If FieldRow = 0 OrElse Schema27Number(FieldRow, 3) <> MEMBER_SELECTION_FIELD_CLASS OrElse _
       Schema27Rows(FieldRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
    Dim As String RoleText = FblintTsvField(Payload, 0)
    Dim As String ReceiverText = FblintTsvField(Payload, 1)
    Dim As LongInt ReceiverId
    If Schema27MemberNumber(ReceiverText, 0, ReceiverId) = 0 Then Return 0
    If RoleText = "symbol" Then Return ReceiverId = 0
    If Schema20Choice(RoleText, "|expression|type|") = 0 OrElse ReceiverId = 0 Then Return 0
    Dim As LongInt ReceiverRow = Schema27Find("S", ReceiverText)
    If ReceiverRow = 0 Then Return 0
    Return Schema27Number(ReceiverRow, 3) = MEMBER_SELECTION_AGGREGATE_CLASS AndAlso _
        Schema27Rows(ReceiverRow).ModuleOrdinal = ModuleOrdinal
End Function

Function Schema27ValidateMemberSelections() As Integer
    Dim As LongInt ModuleCount = Schema27Count("M")
    Dim As UByte Available(), Marked()
    Dim As LongInt Observed(), Closed()
    ReDim Available(0 To ModuleCount), Observed(0 To ModuleCount), Closed(0 To ModuleCount)
    Dim As Integer AnyAvailable
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        Dim As String ModuleText = LTrim(Str(ModuleOrdinal))
        Available(ModuleOrdinal) = Abs(Schema27Value(Schema27Find("CAP", ModuleText, "selected-member-roles"), 3) = "available")
        AnyAvailable Or= Available(ModuleOrdinal)
        Closed(ModuleOrdinal) = -1
    Next ModuleOrdinal
    ' Legacy producers add no row-sized allocation or binding/macro passes.
    ' An unexpected observation still fails instead of implying availability.
    If AnyAvailable Then ReDim Marked(0 To Schema27RowCount)
    Dim As LongInt WorkLeft = Schema27RowCount * 4 + 8000000
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        If Left(KeyText, 16) = "selected-member-" Then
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
            If Left(KeyText, Len(MEMBER_SELECTION_COUNT_PREFIX)) = MEMBER_SELECTION_COUNT_PREFIX Then
                Dim As String IdentityText = Mid(KeyText, Len(MEMBER_SELECTION_COUNT_PREFIX) + 1)
                Dim As LongInt CountValue
                If Schema27MemberNumber(IdentityText, 1, Identity) = 0 OrElse Identity <> ModuleOrdinal OrElse _
                   Schema27MemberNumber(Payload, 0, CountValue) = 0 OrElse CountValue > MEMBER_SELECTION_LIMIT OrElse _
                   Closed(ModuleOrdinal) >= 0 OrElse Schema27Number(OwnerRow, 3) <> MEMBER_SELECTION_NAMESPACE_CLASS OrElse _
                   Schema27Value(OwnerRow, 11) <> "0" Then Return 0
                Closed(ModuleOrdinal) = CountValue
            ElseIf Left(KeyText, Len(MEMBER_SELECTION_BINDING_PREFIX)) = MEMBER_SELECTION_BINDING_PREFIX Then
                Dim As String IdentityText = Mid(KeyText, Len(MEMBER_SELECTION_BINDING_PREFIX) + 1)
                If Schema27MemberNumber(IdentityText, 1, Identity) = 0 OrElse FblintTsvFieldCount(Payload) <> 2 Then Return 0
                SelectedRow = Schema27Find("B", IdentityText)
                If SelectedRow = 0 OrElse Schema27Rows(SelectedRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
                If Schema27Value(SelectedRow, 1) <> OwnerText OrElse Schema27Value(SelectedRow, 2) <> "reference" OrElse _
                   Marked(SelectedRow) OrElse Schema27MemberReceiver(OwnerRow, Payload, ModuleOrdinal) = 0 Then Return 0
                Marked(SelectedRow) = 1
                Observed(ModuleOrdinal) += 1
            ElseIf Left(KeyText, Len(MEMBER_SELECTION_REFERENCE_PREFIX)) = MEMBER_SELECTION_REFERENCE_PREFIX Then
                Dim As String IdentityText = Mid(KeyText, Len(MEMBER_SELECTION_REFERENCE_PREFIX) + 1)
                If Schema27MemberNumber(IdentityText, 1, Identity) = 0 OrElse FblintTsvFieldCount(Payload) <> 3 Then Return 0
                Dim As String RoleText = "reference-" + IdentityText
                SelectedRow = Schema27Find("MR", "symbol", OwnerText, RoleText)
                Dim As String ExpansionText = FblintTsvField(Payload, 2)
                Dim As LongInt ExpansionId
                If SelectedRow = 0 OrElse Schema27MemberNumber(ExpansionText, 1, ExpansionId) = 0 Then Return 0
                Dim As LongInt InvocationRow = Schema27Find("MI", ExpansionText)
                If InvocationRow = 0 OrElse Schema27Rows(InvocationRow).ModuleOrdinal <> ModuleOrdinal OrElse _
                   Schema27Value(SelectedRow, 3) <> ExpansionText OrElse Marked(SelectedRow) OrElse _
                   Schema27MemberReceiver(OwnerRow, Payload, ModuleOrdinal) = 0 Then Return 0
                Marked(SelectedRow) = 1
                Observed(ModuleOrdinal) += 1
            Else
                Return 0
            End If
            If Observed(ModuleOrdinal) > MEMBER_SELECTION_LIMIT Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If AnyAvailable = 0 Then Return WorkLeft >= 0
    ' Metadata alone is insufficient: every retained field B/MR reference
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
                    If Schema27Number(FieldRow, 3) = MEMBER_SELECTION_FIELD_CLASS AndAlso Marked(RowIndex) = 0 Then Return 0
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
' end of fb_linter_semantic_member_selections.bi
