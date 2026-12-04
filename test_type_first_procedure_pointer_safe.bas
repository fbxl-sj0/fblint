/'
    Project: fb-linter regression fixtures
    --------------------------------------

    File: test_type_first_procedure_pointer_safe.bas

    Purpose:

        Verify that type-first Sub and Function pointer declarations are not
        parsed as array declarations when a space precedes the parameter list.

    This file intentionally does NOT contain:

        - an implicit array declaration
'/

#lang "fb"

Dim As Function (ByVal value As Integer) As Integer increment_ptr
Dim As Sub (ByRef text_value As String) print_ptr

' end of test_type_first_procedure_pointer_safe.bas
