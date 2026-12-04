/'
    Project: fb-linter regression fixtures
    --------------------------------------

    File: test_pointer_bare_unsafe.bas

    Purpose:

        Preserve direct pointer-dereference analysis after statement keywords.

    This file intentionally does NOT contain:

        - a null guard
        - executable test invocation
'/

#lang "fb"

sub PrintPointer(ByVal p as integer ptr)
    print *p
end sub

' end of test_pointer_bare_unsafe.bas
