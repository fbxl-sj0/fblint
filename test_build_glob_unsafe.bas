/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_build_glob_unsafe.bas

    Purpose:

        Verify that an unbounded wildcard remains visible when a source line
        identifies a package operation.

    Responsibilities:

        * Exercise the positive FBL-BUILD-003 path.

    This file intentionally does NOT contain:

        * A constrained package input list.
'/

#lang "fb"

Shell "package *.*"

/' end of test_build_glob_unsafe.bas '/
