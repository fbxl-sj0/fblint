/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_named_function_pointer_safe.bas

    Purpose:

        Verify that a named UDT pointer containing FUNCTION in its name is
        not misclassified as an anonymous callback declaration.

    Responsibilities:

        * Exercise the FBL-DECL-012 false-positive boundary.

    This file intentionally does NOT contain:

        * An anonymous callback type.
'/

#lang "fb"

type sample_function
    value as integer
end type

declare sub set_context(byval context as sample_function ptr)

/' end of test_named_function_pointer_safe.bas '/
