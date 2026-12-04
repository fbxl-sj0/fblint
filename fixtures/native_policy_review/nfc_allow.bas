' Project: fb-linter normalization regressions
' File: nfc_allow.bas
' Purpose: Keep per-site normalization precedence observable.
' Responsibilities: One real decomposed Unicode literal.
' This file intentionally does NOT normalize runtime values.
#lang "fb"
Print "é" ' fblint: disable-line FBL-STR-019 REASON: Non-ASCII spelling is intentional.
' end of nfc_allow.bas
