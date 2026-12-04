' Project: fb-linter upstream audit
' File: blanket_suppressions.bas
' Purpose: Exercise accepted native blanket and narrow suppression directives.
' Responsibilities: Command aliases, selector ownership and real comment boundaries.
' This file intentionally does NOT suppress compiler type checking.
#Lang "fb"

Print 1 ' fblint: disable-line REASON: EXPECT-SUP008 same line
Print 2 ' fblint: ignore-line ALL REASON: EXPECT-SUP008 wildcard
Print 3 ' fblint: allow-line * REASON: EXPECT-SUP008 star
Print 4 ' fblint: noqa REASON: EXPECT-SUP008 alias
' fblint: disable-next-line REASON: EXPECT-SUP008 next line
Print 5
' fblint: ignore-next-line (ALL) REASON: EXPECT-SUP008 next alias
Print 6
' fblint: allow-next-line (*) REASON: EXPECT-SUP008 next star
Print 7
Print 8 ' FB-LINTER: (DISABLE-LINE) REASON: EXPECT-SUP008 envelope
Print 9 ' NOLINT() REASON: EXPECT-SUP008 empty native list
Print 10 ' NOLINT(ALL) REASON: EXPECT-SUP008 native list
Print 11 ' NOLINT:* REASON: EXPECT-SUP008 native wildcard
Print 12 ' fblint: disable-line FBL001,ALL REASON: EXPECT-SUP008 mixed list
Print 13 ' fblint: disable-line FBL001 REASON: narrow even when prose mentions ALL
Print 14 ' fblint: disable-line NOT-A-RULE REASON: unknown is not a wildcard
Print 15 ' fblint: disable-line FBL001|ALL REASON: delimiter cannot inject wildcard
Print 16 ' fblint: disable-line ALL, REASON: malformed cannot apply
Print 17 ' fblint: disable-file ALL REASON: unsupported scope cannot apply
Print 18 ' fblint: frog ALL REASON: unknown command cannot apply
Print 19 ' type: ignore
Print 20 ' pyright: ignore
Print 21 ' NOLINT(other-tool-rule)
Print "' fblint: disable-line ALL"
Print $"REM fblint: disable-line ALL"
/'
    ' fblint: disable-line ALL
    /' REM fblint: disable-line ALL '/
'/
Rem FB-LINTER: NOQA REASON: EXPECT-SUP008 native REM comment
Print 22 : Rem fblint: disable-line ALL REASON: EXPECT-SUP008 REM after separator

' end of blanket_suppressions.bas
