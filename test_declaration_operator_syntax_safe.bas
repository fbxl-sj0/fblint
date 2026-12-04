/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_declaration_operator_syntax_safe.bas

    Purpose:

        Keep declaration syntax out of expression-oriented numeric and
        comparison rules.

    Responsibilities:

        - declare division, multiplication, and comparison overloads
        - exercise signed and unsigned parameter combinations

    This file intentionally does NOT contain:

        - executable arithmetic
        - executable comparisons
'/

#Lang "fb"

Type OperatorDeclarationBoundary
    Declare Operator / (ByVal RightValue As Integer) As Integer
    Declare Operator * (ByVal RightValue As LongInt) As LongInt
    Declare Operator < (ByVal RightValue As UInteger) As Integer
End Type

' end of test_declaration_operator_syntax_safe.bas
