' Project: fb-linter integer rounding tests
' File: test_integer_rounding_contexts.bas
' Purpose: Exercise storage, return categories and overloaded operations.
' Responsibilities: Independent sites and copy-barrier negative controls.
' This file intentionally does NOT implement policy or run as a test program.
#lang "fb"
Dim Shared SavedNumber As Integer = 17
Function ReferenceNumber() ByRef As Integer
    Return SavedNumber
End Function
Function ValueNumber() As Integer
    Return SavedNumber
End Function
Declare Sub Mutate(ByRef EarlierName As Integer)
Sub Mutate(ByRef LaterName As Integer)
    LaterName = 99
End Sub
Type Payload
    NumberField As Integer
End Type
Type CustomNumber
    NumberField As Integer
End Type
Operator Int(ByRef Operand As CustomNumber) As Integer
    Return Operand.NumberField + 1
End Operator
Operator Fix(ByRef Operand As CustomNumber) As Integer
    Return Operand.NumberField - 1
End Operator
Dim RecordValue As Payload
Dim CustomValue As CustomNumber
Dim NumberPointer As Integer Ptr = @SavedNumber
Print Int(*NumberPointer), Fix(NumberPointer[0]) ' EXPECT-INTEGER-ROUND@7 EXPECT-INTEGER-ROUND@28
Print Int(RecordValue.NumberField) ' EXPECT-INTEGER-ROUND@7
Print Fix(ReferenceNumber()) ' EXPECT-INTEGER-ROUND@7
Mutate Int(*NumberPointer)
Mutate Fix(NumberPointer[0])
Mutate Int(RecordValue.NumberField)
Mutate Fix(ReferenceNumber())
Mutate Int(CInt(SavedNumber))
Mutate Fix(ValueNumber()) ' EXPECT-INTEGER-ROUND@8
Print Int(CustomValue), Fix(CustomValue)
Print SizeOf(Int(SavedNumber)) ' EXPECT-INTEGER-ROUND@14
' end of test_integer_rounding_contexts.bas
