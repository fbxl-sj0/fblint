/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_constructor_operator_exit_safe.bas

    Purpose:

        Ensure procedure-kind keywords used by valid EXIT statements are not
        mistaken for undeclared identifiers.

    Responsibilities:

        - exercise EXIT CONSTRUCTOR
        - exercise EXIT OPERATOR

    This file intentionally does NOT contain:

        - production ownership logic
        - undeclared identifiers
'/

#Lang "fb"

Type ExitProbe
    Declare Constructor (ByVal initialize As Integer)
    Declare Operator Let (ByRef source As ExitProbe)
End Type

Constructor ExitProbe (ByVal initialize As Integer)
    If initialize = 0 Then Exit Constructor
End Constructor

Operator ExitProbe.Let (ByRef source As ExitProbe)
    If @This = @source Then Exit Operator
End Operator

' end of test_constructor_operator_exit_safe.bas
