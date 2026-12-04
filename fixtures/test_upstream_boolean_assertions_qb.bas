' Project: fb-linter upstream comparison fixtures
' File: test_upstream_boolean_assertions_qb.bas
' Purpose: Exercise typed comparisons through QB builtin assertion aliases.
' Responsibilities: Normalized values, folded inputs and macro/continuation sites.
' This file intentionally does NOT invent Boolean declarations in the QB dialect.
#lang "qb"
Dim Number As Integer
__Assert(__CBool(Number) = __True) ' EXPECT: 014; ANCHOR
__AssertWarn(__CBool(Number) <> __False) ' EXPECT: 014; ANCHOR
__Assert( _ ' EXPECT: 014; ANCHOR
    __CBool(Number) = __True)
#macro CheckFlag(Operand)
    __Assert(__CBool(Operand) = __True)
#endmacro
CheckFlag(Number) ' EXPECT: 014; ANCHOR
__Assert(__True = __False) ' EXPECT: 014; ANCHOR
__Assert((Number > 0) = __True) ' EXPECT: 014; ANCHOR
__Assert(Number = __True)
__Assert(3 = 5)
' end of test_upstream_boolean_assertions_qb.bas
