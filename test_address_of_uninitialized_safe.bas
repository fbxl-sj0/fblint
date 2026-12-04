/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_address_of_uninitialized_safe.bas

    Purpose:

        Verify that taking a local symbol's address does not count as reading
        its uninitialized value.

    This file intentionally does not read the value through the symbol.
'/

Private Sub AcceptAddress(ByVal Value As Integer Ptr)
    If Value = 0 Then
        End 1
    End If
End Sub

Private Sub ExerciseAddress()
    Dim As Integer Value = Any

    AcceptAddress(@Value)
End Sub

ExerciseAddress()

/' end of test_address_of_uninitialized_safe.bas '/
