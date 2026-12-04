/'
    Project: fb-linter regression fixtures
    --------------------------------------

    File: test_module_constants.bas

    Purpose:

        Verify that ordinary and continued module constants remain visible
        inside later routines in the same source file.

    Responsibilities:

        - exercise typed integer constants
        - exercise continued string constants

    This file intentionally does NOT contain:

        - declarations supplied by another include
'/

#lang "fb"

Const MODULE_CONSTANT_COUNT As Integer = 8
Const MODULE_CONSTANT_PATH As String = _
    "fixture"
Const MODULE_AFTER_CONTINUATION_COUNT As Integer = 4

Function module_constants_Value() As String
    Return MODULE_CONSTANT_PATH & _
        Str(MODULE_CONSTANT_COUNT + MODULE_AFTER_CONTINUATION_COUNT)
End Function

/* end of test_module_constants.bas */
