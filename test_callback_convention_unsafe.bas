/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_callback_convention_unsafe.bas

    Purpose:

        Verify that an anonymous callback declaration retains its explicit
        calling-convention diagnostic.

    Responsibilities:

        * Exercise the positive FBL-DECL-012 case.

    This file intentionally does NOT contain:

        * A calling convention on the callback type.
'/

#lang "fb"

declare sub set_callback lib "callback_fixture" (byval callback as function(byval value as integer) as integer)

/' end of test_callback_convention_unsafe.bas '/
