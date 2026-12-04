/'
    Project: fb-linter regression fixtures
    --------------------------------------

    File: test_nested_type_scope_safe.bas

    Purpose:

        Compile the nested-type declaration fixture through the normal source
        front end so the C++ overload syntax is checked by FreeBASIC.

    This file intentionally does NOT contain:

        - a linked C++ implementation
        - executable program logic
'/

#lang "fb"

#include once "test_nested_type_scope_safe.bi"

' end of test_nested_type_scope_safe.bas
