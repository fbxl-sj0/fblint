' Project: fb-linter legacy module fixtures
' File: option_explicit_probe.bas
' Purpose: Keep included and inactive options separate from actual implicit defaults.
' Responsibilities: Missing-option advice and a native implicit-variable control.
' This file intentionally does NOT enable explicit variable checking.
#Lang "fblite"
#Include "option_explicit_probe.bi"

#Macro UnusedExplicitOption()
    Option Explicit
#EndMacro
#If 0
    Option Explicit
#EndIf

probeTypoValue = 7
If probeTypoValue <> 7 Then End 1
Print "implicit="; probeTypoValue
' end of option_explicit_probe.bas
