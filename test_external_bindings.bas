/'
    Project: fb-linter regression fixtures
    --------------------------------------

    File: test_external_bindings.bas

    Purpose:

        Verify that graphics, CRT, and Win32 identifiers supplied by the
        FreeBASIC SDK do not require local application declarations.

    Responsibilities:

        - exercise known direct SDK bindings

    This file intentionally does NOT contain:

        - a platform-specific executable test
'/

#lang "fb"

BSave "fixture.bmp", 0
Put (0, 0), 0, Custom, 0
Put (0, 0), 0, Alpha
pclose 0
fputs "", 0
GlobalFree 0
GlobalUnlock 0
Dim As UInteger allocationFlags = GMEM_MOVEABLE Or GMEM_ZEROINIT

/* end of test_external_bindings.bas */
