' Project: fb-linter regression tests
' File: test_pointer_dereference_semantics.bas
' Purpose: Exercise parsed address and dereference identity.
' Responsibilities: Grouping, fields, arrays, macros and unequal pointer inputs.
' This file intentionally does NOT execute any pointer expression.
#Lang "fb"
#Define ReadAddress(item) *(@item)
Type RecordValue
    number As Integer
End Type
Dim As Integer valueResult, inputValue, values(0 To 1)
Dim As RecordValue recordItem
Dim As Integer Ptr pointerValue = @inputValue
valueResult = *(@inputValue)
valueResult = *(VarPtr(inputValue))
valueResult = *(((@inputValue)))
valueResult = *(@recordItem.number)
valueResult = *(@values(0))
valueResult = ReadAddress(inputValue)
valueResult = *pointerValue
valueResult = *(Cast(Integer Ptr, @inputValue))
valueResult = SizeOf(*(@inputValue))
valueResult = **(@pointerValue)
Dim ByRef aliasValue As Integer = inputValue
valueResult = *(@aliasValue)
#If 0
valueResult = *(@inputValue)
#EndIf
' end of test_pointer_dereference_semantics.bas
