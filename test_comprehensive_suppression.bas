/'
    Project: fb-linter
    ------------------

    File: test_comprehensive_suppression.bas

    Purpose:

        Regression fixture for comprehensive-rule suppression handling.

    Responsibilities:

        - exercise a narrow FBL-NUM-009 suppression
        - ensure the comprehensive rule pass respects scanner suppressions
        - exercise suppression auditing with a deterministic line-length rule

    This file intentionally does NOT contain:

        - application behavior
        - runtime assertions
'/

#lang "fb"

' This protocol marker is a documented wire value.
' FB-LINTER: DISABLE-NEXT-LINE FBL-NUM-009
Print 502

' FB-LINTER: DISABLE-NEXT-LINE FBL002
Print "This deliberately long fixture line verifies that --no-suppressions exposes otherwise hidden diagnostics."

' end of test_comprehensive_suppression.bas
