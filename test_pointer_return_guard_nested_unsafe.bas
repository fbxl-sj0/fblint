/'
    Project: fb-linter regression fixtures
    --------------------------------------

    File: test_pointer_return_guard_nested_unsafe.bas

    Purpose:

        Ensure that a null guard inside another conditional does not prove a
        pointer safe after the enclosing conditional ends.

    This file intentionally does NOT contain:

        - an unconditional routine-level null guard
        - executable test invocation
'/

#lang "fb"

sub MaybeRead(ByVal enabled as integer, ByVal p as integer ptr)
    if enabled then
        if( p = 0 ) then
            return
        end if
    end if

    print *p
end sub

' end of test_pointer_return_guard_nested_unsafe.bas
