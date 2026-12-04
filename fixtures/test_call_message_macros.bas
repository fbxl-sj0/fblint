' Project: fb-linter regression fixtures
' File: test_call_message_macros.bas
' Purpose: Exercise macro-origin CallAndMessage diagnostics.
' Responsibilities: Receiver, scalar pointee and record argument invocations.
' This file intentionally does NOT execute its deliberately unsafe calls.

#Lang "fb"

Type MacroRecord
    FirstValue As Integer
    SecondValue As Integer
    Declare Function Total() As Integer
End Type

Function MacroRecord.Total() As Integer
    Return This.FirstValue + This.SecondValue
End Function

Private Sub ObservePointer(ByVal Value As Const Integer Ptr)
    If Value <> 0 AndAlso *Value = -1 Then Print *Value
End Sub

Private Sub ConsumeRecord(ByVal Value As MacroRecord)
    If Value.FirstValue = -1 Then Print Value.SecondValue
End Sub

#Macro InvokeReceiver(ReceiverValue)
    Print (ReceiverValue)->Total()
#EndMacro

#Macro ObserveScalar(ScalarValue)
    ObservePointer @(ScalarValue)
#EndMacro

#Macro PassRecord(RecordValue)
    ConsumeRecord RecordValue
#EndMacro

Private Sub MacroCases()
    Dim NullReceiver As MacroRecord Ptr
    Dim ScalarValue As Integer = Any
    Dim RecordValue As MacroRecord = Any

    InvokeReceiver(NullReceiver) ' EXPECT: FBL-PTR-001 null receiver
    ObserveScalar(ScalarValue) ' EXPECT: FBL-INIT-001 const pointer
    PassRecord(RecordValue) ' EXPECT: FBL-INIT-003 FirstValue
End Sub

If Command(0) = "__fb_linter_never_execute__" Then
    MacroCases
End If

' end of test_call_message_macros.bas
