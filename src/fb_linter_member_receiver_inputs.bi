' Project: fb-linter native member receiver inputs
' File: fb_linter_member_receiver_inputs.bi
' Purpose: Validate original record receivers independently of field owners.
' Responsibilities: Exact expression/statement/type identities and origin closure.
' This file intentionally does NOT infer receiver types from names or offsets.
#Ifndef FB_LINTER_MEMBER_RECEIVER_INPUTS_BI
#Define FB_LINTER_MEMBER_RECEIVER_INPUTS_BI

Const MEMBER_RECEIVER_INPUT_LIMIT As LongInt = 100000

Type MemberReceiverInput
    ExpressionId As LongInt
    StatementId As LongInt
    ReceiverId As LongInt
    FieldId As LongInt
    Dtype As LongInt
    ModuleOrdinal As LongInt
    HasOrigin As Integer
End Type

Private Function MemberReceiverDecimal(ByRef TextValue As String, ByVal Minimum As LongInt, _
    ByVal Maximum As LongInt, ByRef NumberValue As LongInt) As Integer
    If Schema20Decimal(TextValue, 0) = 0 OrElse FblintParseSemanticInteger(TextValue, NumberValue) = 0 Then Return 0
    Return NumberValue >= Minimum AndAlso NumberValue <= Maximum AndAlso LTrim(Str(NumberValue)) = TextValue
End Function

Function MemberReceiverAt(ByVal ExpressionId As LongInt, Inputs() As MemberReceiverInput, ByVal Count As LongInt) As LongInt
    Dim As LongInt First = 0, Last = Count - 1
    Do While First <= Last
        Dim As LongInt Middle = First + ((Last - First) \ 2)
        If Inputs(Middle).ExpressionId = ExpressionId Then Return Middle
        If Inputs(Middle).ExpressionId < ExpressionId Then First = Middle + 1 Else Last = Middle - 1
    Loop
    Return -1
End Function

' The native parser emits these groups in expression order. Bound and validate
' that order before binary lookup, keeping storage proportional to field uses
' rather than allocating a large array for every unrelated model record.
Function IndexMemberReceiverInputs(Inputs() As MemberReceiverInput, ByRef Count As LongInt, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Count = 0
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "member receiver group budget exceeded", FailureText) = 0 Then Return 0
        If Schema27Value(RowIndex, 3) = "member-receiver-input" Then
            If Count >= MEMBER_RECEIVER_INPUT_LIMIT Then FailureText = "member receiver group limit exceeded": Return 0
            Count += 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ReDim Inputs(0 To IIf(Count > 0, Count - 1, 0))
    Dim As LongInt Slot
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "member receiver input budget exceeded", FailureText) = 0 Then Return 0
        If Schema27Value(RowIndex, 3) = "member-receiver-input" Then
            Dim As String Payload = Schema27Value(RowIndex, 4)
            With Inputs(Slot)
                ' Native dtype is unsigned32; record identities are bounded
                ' signed32 wire values. Decimal round trips reject aliases.
                If Schema27Value(RowIndex, 1) <> "expression" OrElse FblintTsvFieldCount(Payload) <> 4 OrElse _
                   MemberReceiverDecimal(Schema27Value(RowIndex, 2), 1, 2147483647, .ExpressionId) = 0 OrElse _
                   MemberReceiverDecimal(FblintTsvField(Payload, 0), 0, 4294967295LL, .Dtype) = 0 OrElse _
                   MemberReceiverDecimal(FblintTsvField(Payload, 1), 1, 2147483647, .ReceiverId) = 0 OrElse _
                   MemberReceiverDecimal(FblintTsvField(Payload, 2), 1, 2147483647, .FieldId) = 0 OrElse _
                   MemberReceiverDecimal(FblintTsvField(Payload, 3), 1, 2147483647, .StatementId) = 0 Then
                    FailureText = "member receiver input has invalid identities": Return 0
                End If
                .ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
                Dim As LongInt ExpressionRow = Schema27Find("E", LTrim(Str(.ExpressionId)))
                Dim As LongInt ReceiverRow = Schema27Find("T", LTrim(Str(.ReceiverId)))
                Dim As LongInt FieldRow = Schema27Find("T", LTrim(Str(.FieldId)))
                Dim As LongInt StatementRow = Schema27Find("ST", LTrim(Str(.StatementId)))
                If ExpressionRow = 0 OrElse ReceiverRow = 0 OrElse FieldRow = 0 OrElse StatementRow = 0 OrElse _
                   (.Dtype And 31) <> 20 OrElse ((.Dtype And &H1E0) Shr 5) > SCHEMA27_NATIVE_POINTER_DEPTH_LIMIT OrElse _
                   Schema27Value(ReceiverRow, 3) <> "type" OrElse Schema27Value(FieldRow, 3) <> "field" OrElse _
                   Schema27Value(Schema27Find("STE", LTrim(Str(.StatementId))), 3) <> "parsed" OrElse _
                   Schema27Number(Schema27Find("OWN", "expression", LTrim(Str(.ExpressionId))), 3) <> .StatementId OrElse _
                   Schema27Rows(ExpressionRow).ModuleOrdinal <> .ModuleOrdinal OrElse _
                   Schema27Rows(ReceiverRow).ModuleOrdinal <> .ModuleOrdinal OrElse Schema27Rows(FieldRow).ModuleOrdinal <> .ModuleOrdinal OrElse _
                   Schema27Rows(StatementRow).ModuleOrdinal <> .ModuleOrdinal Then
                    FailureText = "member receiver native ownership is inconsistent": Return 0
                End If
                If Slot > 0 AndAlso .ExpressionId <= Inputs(Slot - 1).ExpressionId Then
                    FailureText = "member receiver expression order is inconsistent": Return 0
                End If
            End With
            Slot += 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "member receiver origin budget exceeded", FailureText) = 0 Then Return 0
        If Schema27Value(RowIndex, 5) = "member-receiver-type" Then
            Slot = MemberReceiverAt(Schema27Number(RowIndex, 2), Inputs(), Count)
            If Slot < 0 Then FailureText = "member receiver origin has no input": Return 0
            With Inputs(Slot)
                If .HasOrigin OrElse Schema27Value(RowIndex, 1) <> "expression" OrElse Schema27Value(RowIndex, 3) <> "symbol" OrElse _
                   Schema27Number(RowIndex, 4) <> .ReceiverId OrElse Schema27Number(RowIndex, 6) <> .FieldId OrElse _
                   Schema27Rows(RowIndex).ModuleOrdinal <> .ModuleOrdinal Then
                    FailureText = "member receiver independent origin disagrees": Return 0
                End If
                .HasOrigin = -1
            End With
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot = 0 To Count - 1
        If Inputs(Slot).HasOrigin = 0 Then FailureText = "member receiver origin closure is incomplete": Return 0
    Next Slot
    Return -1
End Function

#EndIf
' end of fb_linter_member_receiver_inputs.bi
