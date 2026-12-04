/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_color_statement_safe.bas

    Purpose:

        Verify that the FreeBASIC COLOR statement is treated as language
        syntax rather than as an undeclared identifier.

    Responsibilities:

        - use COLOR as a statement
        - protect FBL310 token classification

    This file intentionally does NOT contain:

        - graphics setup
        - undeclared identifiers
'/

#Lang "fb"

Color 7, 0

' end of test_color_statement_safe.bas
