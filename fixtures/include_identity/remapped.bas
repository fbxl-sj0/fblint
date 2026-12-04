' Project: fb-linter regression fixtures
' File: remapped.bas
' Purpose: Reject include sites after a logical line remapping.
' Responsibilities: A real #line boundary before another include.
' This file intentionally does NOT manufacture physical remapped coordinates.
#Lang "fb"
#Include Once "leaf.bi"
#Line 100
#Include Once "leaf.bi"
' end of remapped.bas
