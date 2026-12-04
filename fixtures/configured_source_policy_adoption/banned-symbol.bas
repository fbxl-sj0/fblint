' Project: fb-linter configured source policy controls
' File: banned-symbol.bas
' Purpose: Retain an explicit positive or quiet source-policy witness.
' Responsibilities: Accepted compiler syntax and intentional policy sites.
' This file intentionally does NOT execute the observed operations.
#lang "fb"

Namespace ProjectPolicy
 Declare Sub UnsafeRead()
 Declare Sub Kept()
End Namespace
ProjectPolicy.UnsafeRead()
ProjectPolicy.Kept()
' end of banned-symbol.bas
