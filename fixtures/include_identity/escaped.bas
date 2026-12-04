' Project: fb-linter regression fixtures
' File: escaped.bas
' Purpose: Prove include tokens preserve backslashes in escaped literals.
' Responsibilities: Direct !-prefixed include spellings and native output.
' This file intentionally does NOT evaluate the filename as a runtime string.
#Lang "fb"
#Include Once !"a/shared.bi" ' FIRST: escaped
#Include Once !"a\shared.bi" ' EXPECT: FBL-INC-003,FBL-INC-004 PRIOR: escaped
Print IncludeIdentityA.SharedValue
' end of escaped.bas
