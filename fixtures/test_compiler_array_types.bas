' Project: fb-linter compiler type regression tests
' File: test_compiler_array_types.bas
' Purpose: Check array elements declared through a forward aggregate type.
' Responsibilities: Resolve the array field and preserve its pointer element.
' This file intentionally does NOT use indirect calls or external libraries.
#lang "fb"

Type Element As Element_
Type Holder
    values(0 To 2) As Element Ptr
End Type
Type Element_
    value As Integer
End Type
Type OtherElement
    value As Integer
End Type

Dim As Holder table
Dim As Element item
Dim As OtherElement other_item
item.value = 7
other_item.value = 9
table.values(1) = @item
Dim As Element Ptr selected = table.values(1)
If selected <> @item Then End 1
If selected->value <> item.value Then End 1

' end of test_compiler_array_types.bas
