' Project: fb-linter regression fixtures
' ------------------------------------
'
' File: test_misplaced_widening_cast.bas
'
' Purpose:
'
'     Exercise compiler-confirmed integer calculations widened only after
'     their result has already been computed.
'
' Responsibilities:
'
'     - cover function-style and CAST-style numeric conversions
'     - distinguish late casts from casts applied before arithmetic
'     - keep floating conversions and same-width expressions outside scope
'
' This file intentionally does NOT contain:
'
'     - runtime arithmetic or overflow tests
'     - automatic source rewrites

#lang "fb"

Sub TestMisplacedWideningCasts(ByVal longLeft As Long, _
    ByVal longRight As Long, ByVal wideLeft As LongInt, _
    ByVal wideRight As LongInt)

    Dim As LongInt widenedAfterAdd = CLngInt(longLeft + longRight) ' EXPECT: FBL-NUM-030
    Dim As LongInt widenedAfterCast = Cast(LongInt, longLeft * longRight) ' EXPECT: FBL-NUM-030
    Dim As LongInt widenedAfterGrouped = CLngInt((longLeft - longRight)) ' EXPECT: FBL-NUM-030
    ' Division and bitwise operations do not acquire an overflowing intermediate
    ' from these operands. The late-widening check concerns add/subtract/multiply.
    Dim As LongInt widenedAfterDivision = CLngInt(longLeft \ longRight)
    Dim As LongInt widenedAfterBitwise = CLngInt(longLeft And longRight)

    Dim As LongInt widenedBeforeAdd = CLngInt(longLeft) + longRight
    Dim As LongInt sameWidthCalculation = _
        CLngInt(wideLeft + wideRight)
    Dim As Double floatingCalculation = CDbl(longLeft * longRight)
    Dim As LongInt plainWidenedVariable = CLngInt(longLeft)

    Print widenedAfterAdd, widenedAfterCast, widenedAfterGrouped, _
        widenedAfterDivision, widenedAfterBitwise, widenedBeforeAdd, _
        sameWidthCalculation, floatingCalculation, plainWidenedVariable
End Sub

' end of test_misplaced_widening_cast.bas
