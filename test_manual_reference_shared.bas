/'
    Project: fb-linter regression fixtures
    --------------------------------------

    File: test_manual_reference_shared.bas

    Purpose:

        Verify that an extracted FreeBASIC Manual example may demonstrate
        Shared storage without receiving an application-boundary warning.

    This file intentionally does NOT contain:

        - a reusable application module
'/

'' Example extracted from the FreeBASIC Manual
'' from topic 'DIM SHARED'

#lang "fb"

Dim Shared manual_reference_counter As Integer

' end of test_manual_reference_shared.bas
