' Project: fb-linter regression fixtures
' File: test_call_message_include.bi
' Purpose: Supply included CallAndMessage diagnostic sites.
' Responsibilities: Receiver, scalar pointee and record argument calls.
' This file intentionally does NOT declare the shared test types or callees.

Private Sub IncludedCallMessageCases()
    Dim NullReceiver As IncludedRecord Ptr
    Dim ScalarValue As Integer = Any
    Dim RecordValue As IncludedRecord = Any

    Print NullReceiver->Total() ' EXPECT: FBL-PTR-001 null receiver
    ObserveIncludedPointer @ScalarValue ' EXPECT: FBL-INIT-001 const pointer
    ConsumeIncludedRecord RecordValue ' EXPECT: FBL-INIT-003 FirstValue
End Sub

' end of test_call_message_include.bi
