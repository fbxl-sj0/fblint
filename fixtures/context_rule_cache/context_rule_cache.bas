' Project: fb-linter context-cache verification
' File: context_rule_cache.bas
' Purpose: Provide one semantic root shared by multiple lint inputs.
' Responsibilities: Include both replay fixtures and emit one root-owned fact.
' This file intentionally does NOT test unrelated source or style policies.

#Lang "fblite"

#Include Once "context_rule_cache_scanned.bi"
#Include Once "context_rule_cache_unscanned.bi"

Option Base 1

' end of context_rule_cache.bas
