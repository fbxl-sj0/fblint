' Project: fb-linter configured source policy controls
' File: builtin-policy.bas
' Purpose: Retain an explicit positive or quiet source-policy witness.
' Responsibilities: Accepted compiler syntax and intentional policy sites.
' This file intentionally does NOT execute the observed operations.
#lang "fb"

Sub ObserveBuiltin()
 Dim sample As Double = Rnd()
 Print Len("safe")
End Sub
' end of builtin-policy.bas
