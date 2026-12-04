' Project: fb-linter configured source policy controls
' File: literal-security.bas
' Purpose: Retain an explicit positive or quiet source-policy witness.
' Responsibilities: Accepted compiler syntax and intentional policy sites.
' This file intentionally does NOT execute the observed operations.
#lang "fb"

Print "0.0.0.0"; "/tmp/example"
Print "0.0." "0.0"
Print "/t" "mp/example"
Print "/t" & "mp/example"
' end of literal-security.bas
