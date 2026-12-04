/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_include_executable_macro_unsafe.bi

    Purpose:

        Verify that FBL-INC-005 still catches a macro invocation that expands
        into executable work at public include scope.

    Responsibilities:

        * Define a function-like macro whose first body statement is `Print`.
        * Invoke the macro outside a routine.

    This file intentionally does NOT contain:

        * A public include API suitable for production use.
'/

#ifndef TEST_INCLUDE_EXECUTABLE_MACRO_UNSAFE_BI
#define TEST_INCLUDE_EXECUTABLE_MACRO_UNSAFE_BI

#macro test_include_executable_macro()
print "intentional include-scope fixture"
#endmacro

test_include_executable_macro()

#endif

/' end of test_include_executable_macro_unsafe.bi '/
