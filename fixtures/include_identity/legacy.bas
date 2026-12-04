' Project: fb-linter regression fixtures
' File: legacy.bas
' Purpose: Verify include token text is not runtime escape decoding.
' Responsibilities: Legacy escaped and explicitly raw filename controls.
' This file intentionally does NOT modernize the selected dialect.
#Lang "fblite"
Option Explicit
Option Escape
#Include Once "ashared.bi"
#Include Once "a/shared.bi" ' FIRST: token
#Include Once "a\shared.bi" ' EXPECT: FBL-INC-003,FBL-INC-004 PRIOR: token
#Include Once $"a\shared.bi" ' EXPECT: FBL-INC-003,FBL-INC-004 PRIOR: token
#Include Once $"a/shared.bi" ' EXPECT: FBL-INC-004 PRIOR: token
Print IncludeIdentityA.SharedValue + IncludeEscapedValue
' end of legacy.bas
