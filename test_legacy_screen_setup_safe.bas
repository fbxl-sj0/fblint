/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_legacy_screen_setup_safe.bas

    Purpose:

        Verify that legacy `Screen` setup is not asked to check a status code
        that the statement does not return.

    Responsibilities:

        * Exercise the legacy-screen false-positive boundary for FBL733.

    This file intentionally does NOT contain:

        * A ScreenRes result to check.
'/

#lang "fb"

'' This fixture intentionally exercises the legacy Screen statement. FB-LINTER: DISABLE-NEXT-LINE FBL734
screen 13
screen 0

/' end of test_legacy_screen_setup_safe.bas '/
