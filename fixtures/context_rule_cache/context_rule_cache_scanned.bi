' Project: fb-linter context-cache verification
' File: context_rule_cache_scanned.bi
' Purpose: Verify suppression replay for a separately scanned include.
' Responsibilities: Suppress one cached whole-context finding by source line.
' This file intentionally does NOT emit an unsuppressed policy finding.

#Ifndef CONTEXT_RULE_CACHE_SCANNED_BI
#Define CONTEXT_RULE_CACHE_SCANNED_BI

' FB-LINTER: DISABLE-NEXT-LINE FBL-OPT-004 REASON: cache replay control
Option Base 2

#EndIf

' end of context_rule_cache_scanned.bi
