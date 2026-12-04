/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_empty_array_loop_safe.bas

    Purpose:

        Verify that a normal LBound-to-UBound traversal is safe for an
        unallocated dynamic array.

    Responsibilities:

        - exercise FreeBASIC's empty-array bounds
        - ensure an empty array produces zero loop iterations

    This file intentionally does NOT contain:

        - deliberate lint failures
        - production compiler logic
'/

#Lang "fb"

Dim Values() As Integer
Dim As Integer Iterations

For Index As Integer = LBound(Values) To UBound(Values)
    Iterations += 1
Next

If Iterations <> 0 Then
    End 1
End If

' end of test_empty_array_loop_safe.bas
