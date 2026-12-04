/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_suppression_validation.bas

    Purpose:

        Verify selected diagnostics for invalid lint suppressions.

    Responsibilities:

        - detect likely misspellings of supported suppression commands
        - reject rule selectors absent from the compiled rule catalog
        - ensure invalid selectors do not broaden to suppress every rule
        - keep ordinary prose mentioning the directive marker harmless

    This file intentionally does NOT contain:

        - application behavior
        - compiler-semantic test cases
'/

#lang "fb"

' FB-LINTER: DISBALE-NEXT-LINE FBL001 REASON: deliberate command typo fixture
Dim As Integer CommandTypo

' FB-LINTER: DISABLE-NEXT-LINE FBL-ARR-999 REASON: stale rule fixture
Dim As Integer UnknownRuleId

' NOLINT(FBL-STR-999) REASON: unknown legacy selector fixture
Dim As Integer UnknownNolintRule

' FB-LINTER: DISABLE-NEXT-LINE NOT-A-RULE REASON: invalid selector fixture
' TODO: [FBC-next] this finding must remain visible

' This prose mentions FB-LINTER: but does not declare a directive.

' FB-LINTER: DISABLE-NEXT-LINE FBL001 legacy comment text after the rule ID
Dim As Integer KnownRuleId

' EXPECT: FBL-DOC-SUP-008 | FB-LINTER: DISABLE-NEXT-LINE * REASON: wildcard fixture
Dim As Integer BlanketWildcard

' EXPECT: FBL-DOC-SUP-008 | FBLINT: NOQA REASON: empty selector fixture
Dim As Integer BlanketNoqa

' FBLINT: NOQA FBL001 REASON: targeted selector remains allowed
Dim As Integer NarrowSelector

' end of test_suppression_validation.bas
