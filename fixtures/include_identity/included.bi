' Project: fb-linter regression fixtures
' File: included.bi
' Purpose: Exercise include-site reporting from an included header.
' Responsibilities: Duplicate identities, suppression and physical columns.
' This file intentionally does NOT contain implementation-owned declarations.
#Pragma Once
#Include Once "leaf.bi" ' FIRST: included
/' Nested /' prefix '/ comment '/    # include once "./leaf.bi" ' EXPECT: FBL-INC-003,FBL-INC-004 PRIOR: included
' This repeat is deliberate test coverage of included suppression.
' fblint: disable-next-line FBL-INC-003 FBL-INC-004
#Include Once "../include_identity/leaf.bi" ' SUPPRESSED-EXPECT: FBL-INC-003,FBL-INC-004 PRIOR: included
' end of included.bi
