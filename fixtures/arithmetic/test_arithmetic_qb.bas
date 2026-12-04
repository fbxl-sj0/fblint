' Project: fb-linter regression fixtures
' File: test_arithmetic_qb.bas
' Purpose: Verify QB type suffixes and compiler-selected integer widths.
' Responsibilities: Physical operator identities and numeric counter bindings.
' This file intentionally does NOT run the zero-step loop.
#lang "qb"
CONST UnitValue = 1
CONST ZeroValue = 0
DIM InputValue AS INTEGER
DIM RealValue AS DOUBLE
DIM ResultValue AS INTEGER
ResultValue = InputValue MOD UnitValue
ResultValue = RealValue \ UnitValue
FOR Counter% = 1 TO 2 STEP ZeroValue
    EXIT FOR
NEXT Counter%
FOR UnitCounter% = 1 TO 2 STEP UnitValue
    EXIT FOR
NEXT UnitCounter%
' end of test_arithmetic_qb.bas
