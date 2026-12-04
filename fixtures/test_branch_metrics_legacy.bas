' Project: fb-linter regression tests
' File: test_branch_metrics_legacy.bas
' Purpose: Retain numeric-label IF syntax in its actual QB dialect.
' Responsibilities: Numeric THEN/ELSE and IF GOTO clause boundaries.
' This file intentionally does NOT modernize the accepted source.
#Lang "qb"
DECLARE SUB NumericOne(Condition AS INTEGER)
DECLARE SUB NumericTwo(Condition AS INTEGER)
DECLARE SUB NumericGoto(Condition AS INTEGER)
SUB NumericOne(Condition AS INTEGER) ' EXPECT-BRANCHES: 1
    IF Condition THEN 100
100
END SUB
SUB NumericTwo(Condition AS INTEGER) ' EXPECT-BRANCHES: 2
    IF Condition THEN 100 ELSE 200
100
200
END SUB
SUB NumericGoto(Condition AS INTEGER) ' EXPECT-BRANCHES: 2
    IF Condition GOTO 100 ELSE 200
100
200
END SUB
PRINT "legacy branch metrics fixture compiled"
' end of test_branch_metrics_legacy.bas
