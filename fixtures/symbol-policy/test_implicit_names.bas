' Project: fb-linter regression fixtures
' File: test_implicit_names.bas
' Purpose: Check accepted implicit QB bindings without declaration records.
' Responsibilities: Canonical names, first-use anchors, suffixes and scope counts.
' This file intentionally does NOT modernize QB or invent declaration positions.
#lang "qb"
DECLARE SUB ImplicitNames()
SUB ImplicitNames()
    a = 1 ' EXPECT: FBL-NAME-006@a; EXPECT: FBL-NAME-007@a
    b = 2 ' EXPECT: FBL-NAME-006@b
    c = 3 ' EXPECT: FBL-NAME-006@c
    d = 4 ' EXPECT: FBL-NAME-006@d
    e = 5 ' EXPECT: FBL-NAME-006@e
    a% = 6 ' EXPECT: FBL-NAME-006@a
    _1 = 7 ' EXPECT: FBL-NAME-004@_1
    _1% = 8 ' EXPECT: FBL-NAME-004@_1
    PRINT a, b, c, d, e, a%, _1, _1%
END SUB
' end of test_implicit_names.bas
