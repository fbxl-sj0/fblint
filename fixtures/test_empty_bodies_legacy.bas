' Project: fb-linter regression tests
' File: test_empty_bodies_legacy.bas
' Purpose: Check empty bodies without guessing the modern IF grammar.
' Responsibilities: Numeric jumps, inline colon arms and the QB dialect.
' This file intentionally does NOT modernize accepted compatibility syntax.
#Lang "qb"
DECLARE SUB LegacyBodies(FlagValue AS INTEGER)
SUB LegacyBodies(FlagValue AS INTEGER)
    IF FlagValue THEN 100
    IF FlagValue THEN 100 ELSE 200
    IF FlagValue GOTO 100 ELSE 200
    IF FlagValue GOTO 100 ELSE ' EXPECT-EMPTY: FBL-CF-009
    IF FlagValue THEN : ELSE PRINT FlagValue ' EXPECT-EMPTY: FBL-CF-008
    IF FlagValue THEN PRINT FlagValue ELSE : ' EXPECT-EMPTY: FBL-CF-009
    IF FlagValue THEN : ELSE : ' EXPECT-EMPTY: FBL-CF-008 FBL-CF-009
    IF FlagValue THEN ' EXPECT-EMPTY: FBL-CF-008
100
    ELSE ' EXPECT-EMPTY: FBL-CF-009
    END IF
200
    WHILE FlagValue ' EXPECT-EMPTY: FBL-LOOP-012
    WEND
    FOR IndexValue = 1 TO 2 ' EXPECT-EMPTY: FBL-LOOP-013
    NEXT
    SELECT CASE FlagValue
    CASE ELSE ' EXPECT-EMPTY: FBL-CASE-010
    END SELECT
END SUB
PRINT "legacy empty body fixture ran"
' end of test_empty_bodies_legacy.bas
