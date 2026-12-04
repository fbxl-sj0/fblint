/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_end_inside_routine_unsafe.bas

    Purpose:

        Verify that FBL-CF-005 continues to report process termination from a
        routine body.

    Responsibilities:

        * Exercise the routine-scope positive case for FBL-CF-005.

    This file intentionally does NOT contain:

        * A recoverable routine exit.
'/

#lang "fb"

sub TestEndInsideRoutine()
    end
end sub

/' end of test_end_inside_routine_unsafe.bas '/
