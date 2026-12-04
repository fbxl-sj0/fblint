' Project: fb-linter regression fixtures
' File: unicode_prefix.bas
' Purpose: Reject guessed byte/UTF-16 columns for a non-ASCII physical prefix.
' Responsibilities: Real Unicode comment text before an active include.
' This file intentionally does NOT claim complete Unicode coordinate support.
#Lang "fb"
#Include Once "leaf.bi"
/' café '/ #Include Once "../include_identity/leaf.bi"
' end of unicode_prefix.bas
