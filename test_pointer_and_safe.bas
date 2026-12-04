/'
    Project: fb-linter regression fixtures
    --------------------------------------

    File: test_pointer_and_safe.bas

    Purpose:

        Preserve a short-circuited pointer check and an unrelated arithmetic
        multiplication in a Boolean condition.

    This file intentionally does NOT contain:

        - an unsafe And-based pointer guard
        - executable test invocation
'/

#lang "fb"

sub UsePointerSafely(ByVal p as integer ptr, ByVal count as integer)
    if (p <> 0) andalso (*p = 42) then
        print "pointer value matched"
    end if

    if (count > 0) and (count * 32 > 0) then
        print count
    end if
end sub

' end of test_pointer_and_safe.bas
