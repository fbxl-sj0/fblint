' Project: fb-linter regression fixtures
' File: variants.bas
' Purpose: Separate host file identity from code-generation target semantics.
' Responsibilities: Case, slash spelling and explicitly raw include filenames.
' This file intentionally does NOT claim POSIX filenames are case-insensitive.
#Lang "fb"
#Include Once "a/shared.bi" ' FIRST: shared
#Include Once "a\shared.bi" ' EXPECT: FBL-INC-003,FBL-INC-004 PRIOR: shared
#Include Once "A/Shared.bi" ' EXPECT: FBL-INC-003,FBL-INC-004 PRIOR: shared
#Define NewIncludeEpoch 1
#Include Once $"space dir/spaced.bi" ' FIRST: spaced
#Include Once $".\space dir\spaced.bi" ' EXPECT: FBL-INC-003,FBL-INC-004 PRIOR: spaced
Print IncludeIdentityA.SharedValue
' end of variants.bas
