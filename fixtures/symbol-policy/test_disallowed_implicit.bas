' Project: fb-linter regression fixtures
' File: test_disallowed_implicit.bas
' Purpose: Test configured names on legacy BASIC variable bindings.
' Responsibilities: Implicit declarations, suffixes, exact case and dotted names.
' This file intentionally does NOT confuse name prefixes with exact identities.
#lang "qb"
foo = 1 ' EXPECT: FBL-NAME-008@foo
FOO$ = "text" ' EXPECT: FBL-NAME-008@FOO
baz = 2 ' EXPECT: FBL-NAME-008@baz
quux = 3 ' EXPECT: FBL-NAME-008@quux
foobar = 4
foo.member = 5
' end of test_disallowed_implicit.bas
