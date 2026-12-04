' Project: fb-linter regression fixtures
' File: test_call_message_include_root.bas
' Purpose: Compile and lint CallAndMessage diagnostics owned by an include.
' Responsibilities: Shared declarations, callees and include closure.
' This file intentionally does NOT contain the expected include diagnostics.

#Lang "fb"

Type IncludedRecord
    FirstValue As Integer
    SecondValue As Integer
    Declare Function Total() As Integer
End Type

Function IncludedRecord.Total() As Integer
    Return This.FirstValue + This.SecondValue
End Function

Private Sub ObserveIncludedPointer(ByVal Value As Const Integer Ptr)
    If Value <> 0 AndAlso *Value = -1 Then Print *Value
End Sub

Private Sub ConsumeIncludedRecord(ByVal Value As IncludedRecord)
    If Value.FirstValue = -1 Then Print Value.SecondValue
End Sub

#Include Once "test_call_message_include.bi"

If Command(0) = "__fb_linter_never_execute__" Then
    IncludedCallMessageCases
End If

' end of test_call_message_include_root.bas
