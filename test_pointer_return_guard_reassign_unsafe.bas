/'
    Project: fb-linter regression fixtures
    --------------------------------------

    File: test_pointer_return_guard_reassign_unsafe.bas

    Purpose:

        Ensure that assigning p after a valid null guard invalidates the
        pointer-safety proof before a later dereference.

    This file intentionally does NOT contain:

        - a valid pointer assignment after the guard
        - executable test invocation
'/

#lang "fb"

sub ReassignThenRead(ByVal p as integer ptr)
    if p = 0 then return

    p = 0
    print *p
end sub

' end of test_pointer_return_guard_reassign_unsafe.bas
