' Project: fb-linter modulo unit tests
' File: test_modulo_one_qb.bas
' Purpose: Verify actual QB integer widths and suffix grammar.
' Responsibilities: Primitive conversions and compound unit remainders.
' This file intentionally does NOT execute signed-minimum operations.
#lang "qb"
DIM NumberValue AS LONG, NarrowValue AS INTEGER, RealNumber AS DOUBLE
PRINT NumberValue MOD 1 ' EXPECT-MODULO@19:1
PRINT NumberValue MOD -1& ' EXPECT-MODULO@19:3
PRINT NarrowValue MOD -1& ' EXPECT-MODULO@19:2
PRINT RealNumber MOD 1# ' EXPECT-MODULO@18:1
PRINT RealNumber MOD -1# ' EXPECT-MODULO@18:3
NumberValue MOD= 1 ' EXPECT-MODULO@13:1
NumberValue MOD= -1& ' EXPECT-MODULO@13:3
NarrowValue MOD= -1& ' EXPECT-MODULO@13:2
RealNumber MOD= 1# ' EXPECT-MODULO@12:1
PRINT NumberValue MOD 2
PRINT NumberValue MOD RealNumber
PRINT NumberValue MOD 1 ' fblint: disable-line FBL-NUM-033 -- intentional unit; EXPECT-MODULO-SUPPRESSED@19:1
' end of test_modulo_one_qb.bas
