' Project: fb-linter compiler procedure inputs
' File: fb_linter_semantic_abi_policy.bi
' Purpose: Validate original convention and managed-string ABI header flags.
' Responsibilities: Native header pairing and complete policy occurrences.
' This file intentionally does NOT recover declaration choices from text.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_ABI_POLICY_BI
#Define FB_LINTER_SEMANTIC_ABI_POLICY_BI

Type AbiPolicyInput
    Header As ProcedureAbiInput
    PropertyRow As LongInt
    HasWrittenConvention As Integer
    HasDynamicString As Integer
End Type

Function IndexAbiPolicyInputs(Policies() As AbiPolicyInput, ByRef PolicyCount As LongInt) As Integer
    PolicyCount = 0
    Dim As ProcedureAbiInput Headers()
    Dim As CallbackConventionInput Callbacks()
    Dim As LongInt HeaderCount, CallbackCount, WorkLeft = PROCEDURE_INPUT_WORK_LIMIT
    If IndexProcedureCallbacks(Headers(), HeaderCount, Callbacks(), CallbackCount) = 0 Then Return 0
    ReDim Policies(0 To HeaderCount)
    Dim As Long Slots()
    Dim As UByte Marked()
    ReDim Slots(0 To Schema27RowCount), Marked(0 To HeaderCount)
    For Slot As LongInt = 1 To HeaderCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Slots(Headers(Slot).PropertyRow) = CLng(Slot)
        Policies(Slot).Header = Headers(Slot)
    Next Slot
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String Key = Schema27Value(RowIndex, 3)
        If Left(Key, 17) = "abi-policy-input:" Then
            Dim As LongInt Identity
            If Len(Key) > 64 OrElse AssignmentInputDecimal(Mid(Key, 18), 1, Identity) = 0 Then Return 0
            Dim As LongInt HeaderRow = Schema27Find("K", "symbol", Schema27Value(RowIndex, 2), "procedure-abi-input:" + LTrim(Str(Identity)))
            If HeaderRow = 0 Then Return 0
            Dim As LongInt Slot = Slots(HeaderRow)
            If Slot < 1 OrElse Slot > HeaderCount Then Return 0
            Dim As String Payload = Schema27Value(RowIndex, 4)
            WorkLeft -= Len(Key) + Len(Payload): If WorkLeft < 0 Then Return 0
            Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
            If Schema27Value(RowIndex, 1) <> "symbol" OrElse Policies(Slot).PropertyRow <> 0 OrElse _
               Schema27Rows(HeaderRow).ModuleOrdinal <> ModuleOrdinal OrElse _
               Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "procedure-abi-policy-inputs"), 3) <> "available" OrElse _
               FblintTsvFieldCount(Payload) <> 2 OrElse Schema20Flag(FblintTsvField(Payload, 0)) = 0 OrElse _
               Schema20Flag(FblintTsvField(Payload, 1)) = 0 Then Return 0
            Policies(Slot).PropertyRow = RowIndex
            Policies(Slot).HasWrittenConvention = (FblintTsvField(Payload, 0) = "1")
            Policies(Slot).HasDynamicString = (FblintTsvField(Payload, 1) = "1")
            PolicyCount += 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String Role = Schema27Value(RowIndex, 5)
        If Left(Role, 17) = "abi-policy-input:" Then
            Dim As LongInt Identity
            If Len(Role) > 64 OrElse AssignmentInputDecimal(Mid(Role, 18), 1, Identity) = 0 Then Return 0
            Dim As String Owner = Schema27Value(RowIndex, 2)
            Dim As LongInt HeaderRow = Schema27Find("K", "symbol", Owner, "procedure-abi-input:" + LTrim(Str(Identity)))
            If HeaderRow = 0 Then Return 0
            Dim As LongInt Slot = Slots(HeaderRow)
            If Slot < 1 OrElse Slot > HeaderCount Then Return 0
            If Policies(Slot).PropertyRow = 0 OrElse Marked(Slot) <> 0 OrElse _
               Schema27Value(RowIndex, 1) <> "symbol" OrElse Schema27Value(RowIndex, 3) <> "symbol" OrElse _
               Schema27Value(RowIndex, 4) <> Owner OrElse _
               Schema27Value(RowIndex, 6) <> Schema27Value(Policies(Slot).Header.StatementRow, 1) OrElse _
               Schema27Rows(RowIndex).ModuleOrdinal <> Schema27Rows(HeaderRow).ModuleOrdinal Then Return 0
            Marked(Slot) = 1
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For Slot As LongInt = 1 To HeaderCount
        Dim As LongInt ModuleOrdinal = Schema27Rows(Headers(Slot).PropertyRow).ModuleOrdinal
        If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "procedure-abi-policy-inputs"), 3) = "available" AndAlso _
           (Policies(Slot).PropertyRow = 0 OrElse Marked(Slot) = 0) Then Return 0
    Next Slot
    ' Preserve header slots for older modules whose policy capability is
    ' unavailable. Consumers require availability before using those slots.
    PolicyCount = HeaderCount
    Return -1
End Function

Function Schema27ValidateAbiPolicyInputs() As Integer
    Dim As AbiPolicyInput Policies()
    Dim As LongInt PolicyCount
    Return IndexAbiPolicyInputs(Policies(), PolicyCount)
End Function

#EndIf
' end of fb_linter_semantic_abi_policy.bi
