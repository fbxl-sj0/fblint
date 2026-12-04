/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_suppression_rationale.bas

    Purpose:

        Verify explicit reasons on line-level lint suppression directives.

    Responsibilities:

        - distinguish missing and empty reasons from documented suppressions
        - exercise FB-LINTER, FBLINT, and NOLINT directive spellings

    This file intentionally does NOT contain:

        - diagnostics that require compiler semantic analysis
        - application behavior
'/

#lang "fb"

' FB-LINTER: DISABLE-NEXT-LINE FBL001
Dim As Integer MissingReason

' FB-LINTER: DISABLE-NEXT-LINE FBL001 REASON: confirmed parser false positive
Dim As Integer DescribedReason

' NOLINT(FBL001)
Dim As Integer LegacyMissingReason

' NOLINT(FBL001) REASON:
Dim As Integer EmptyReason

' NOLINT(FBL001) REASON: the legacy analyzer cannot follow this alias
Dim As Integer LegacyDescribedReason

' FBLINT: DISABLE-NEXT-LINE FBL001 REASON: retained alias for older projects
Dim As Integer AliasReason

' NOLINT is mentioned as prose here, not used as a suppression directive.
Dim As String MarkerText = "FB-LINTER: DISABLE-LINE FBL001"

' end of test_suppression_rationale.bas
