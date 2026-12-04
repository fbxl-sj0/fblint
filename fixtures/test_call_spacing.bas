' Project: fb-linter call spacing qualification
' File: test_call_spacing.bas
' Purpose: Distinguish parsed applications and declarations from grouping/text.
' Responsibilities: Calls, indexes, prototypes, intrinsics, macros and negatives.
' This file intentionally does NOT remove whitespace or infer call bindings.
#lang "fb"
Function Echo (ByVal value As Integer) As Integer ' GAP: Echo
    Return value
End Function
Sub Touch () ' GAP: Touch
End Sub
Dim As Integer result_value, numbers (0 To 3) ' GAP: numbers
Dim As Integer Ptr number_pointer = @numbers(0)
Dim As String text_value = "Echo (7)"
result_value = Echo (1) ' GAP: Echo
result_value = Echo(1)
Touch () ' GAP: Touch
Touch
result_value = numbers (1) ' GAP: numbers
result_value = number_pointer [1] ' GAP: number_pointer
result_value = Len (text_value) ' GAP: Len
result_value = Len ("constant") ' GAP: Len
result_value = CInt (2.0) ' GAP: CInt
result_value = SizeOf (Integer) ' GAP: SizeOf
result_value = (1 + 2)
If (result_value) Then result_value += 1
result_value = Echo _ ' GAP: Echo
    (2)
result_value = Echo /' not plain whitespace '/ (3)
#Define Wrapped(value) Echo (value)
#Define AliasEcho Echo
result_value = Wrapped (2) ' GAP: Wrapped
result_value = AliasEcho (2) ' GAP: AliasEcho
#If 0
result_value = nonexistent (2)
#EndIf
' Echo (2)

' Chained calls and brackets are covered even without a simple callee name.
Dim As Function(ByVal As Integer) As Integer procedure_pointer = @Echo
result_value = procedure_pointer (2) ' GAP: procedure_pointer
result_value = (procedure_pointer) (3) ' GAP: )
Function Factory() As Function(ByVal As Integer) As Integer
    Return @Echo
End Function
result_value = Factory() (4) ' GAP: )
result_value = (number_pointer) [2] ' GAP: )
result_value = numbers (Echo(1)) ' GAP: numbers
result_value = Echo(Echo(1))
result_value = Not (result_value)
result_value = result_value And (7)
Dim As Integer Ptr allocated_value = New (number_pointer) Integer
Sub ArrayTouch(items () As Integer) ' GAP: items
End Sub
ArrayTouch(numbers ()) ' GAP: numbers
#Define ZeroArgs() 7
result_value = ZeroArgs () ' GAP: ZeroArgs
#Define ObjectValue (7)
result_value = ObjectValue
#Define UnaryNot Not
result_value = UnaryNot (result_value)
result_value = CInt<32> (2.0) ' GAP: >
result_value = CUInt<(16 + 16)> (3.0) ' GAP: >
' This is a conversion prefix, not a parenthesizable value expression.
#Define ToNumber CInt<32> ' FB-LINTER: DISABLE-LINE FBL-PP-001
result_value = ToNumber (4.0) ' GAP: ToNumber
result_value = numbers (0) + Echo (1) ' GAP-MULTI: numbers|Echo
#Define PlacementNew New
Dim As Integer Ptr allocated_alias = PlacementNew (number_pointer) Integer

' end of test_call_spacing.bas
