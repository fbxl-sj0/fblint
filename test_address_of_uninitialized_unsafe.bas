/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_address_of_uninitialized_unsafe.bas

    Purpose:

        Verify that address-taking alone does not mark a local symbol as
        initialized before a later value read.

    This file intentionally contains one uninitialized value read.
'/

Private Sub AcceptAddress(ByVal Value As Integer Ptr)
    If Value = 0 Then
        End 1
    End If
End Sub

Private Sub ExerciseAddress()
    Dim As Integer Value = Any

    AcceptAddress(@Value)
    Print Value
End Sub

ExerciseAddress()

/' end of test_address_of_uninitialized_unsafe.bas '/
