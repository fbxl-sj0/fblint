/'
    Project: fb-linter regression fixtures
    --------------------------------------

    File: test_pointer_return_guard_safe.bas

    Purpose:

        Verify that an exact one-line null guard establishes a safe pointer
        dereference for the remainder of the routine.

    This file intentionally does NOT contain:

        - a dereference before the null guard
        - a nested or compound condition that would weaken the proof
'/

#lang "fb"

function ReadFirst(ByVal p as integer ptr) as integer
    if( p = 0 ) then
        print "missing pointer"
        return 0
    end if

    return *p
end function

' end of test_pointer_return_guard_safe.bas
