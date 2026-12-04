' Project: fb-linter legacy module fixtures
' File: option_explicit_late.bas
' Purpose: Preserve FreeBASIC's accepted late OPTION EXPLICIT behavior.
' Responsibilities: Initial implicit declaration and a committed EOF option.
' This file intentionally does NOT claim retroactive checking of earlier code.
#Lang "fblite"
lateValue = 11
Print "late="; lateValue
Option Explicit
' end of option_explicit_late.bas
