/'
    Project: fb-linter regression fixtures
    --------------------------------------

    File: test_pointer_and_unsafe.bas

    Purpose:

        Demonstrate that And evaluates a pointer dereference even when the
        preceding null check is false.

    This file intentionally does NOT contain:

        - executable test invocation
        - a safe short-circuit condition
'/

#lang "fb"

sub UsePointer(ByVal p as integer ptr)
    if (p <> 0) and (*p = 42) then
        print *p
    end if
end sub

' end of test_pointer_and_unsafe.bas
