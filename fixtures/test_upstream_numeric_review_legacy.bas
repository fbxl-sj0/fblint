' Project: fb-linter upstream numeric review
' File: test_upstream_numeric_review_legacy.bas
' Purpose: Cover the native remainder and decimal-mask policies in QB dialect.
' Responsibilities: Sixteen-bit selected arithmetic and literal exemptions.
' This file intentionally does NOT depend on FB-only casts or enum syntax.
#lang "qb"
DECLARE SUB ReviewLegacy (Value AS INTEGER)
SUB ReviewLegacy (Value AS INTEGER)
    DIM Result AS INTEGER
    Result = Value AND 99 ' EXPECT: 029@99
    Result = Value AND NOT 100 ' EXPECT: 029@100
    Result = Value AND 31
    Result = Value MOD 3 ' EXPECT: 015@MOD
    Result = -7 MOD 3 ' EXPECT: 015@MOD
    Result = -7 MOD -3
    Result = (Value MOD 3) = 0 ' ZERO: 015@MOD
END SUB
' end of test_upstream_numeric_review_legacy.bas
