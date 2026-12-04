' Project: fb-linter semantic reader regression fixtures
' File: test_original_float_empty_exponents.bas
' Purpose: Retain compiler-accepted floating literals with an implicit zero exponent.
' Responsibilities: E/D exponent introducers, optional signs and native literal sites.
' This file intentionally does NOT exercise malformed source or macro payload clipping.
#lang "fb"

Print Int(1E) ' EXPECT-ROUND@7
Print Int(1E+) ' EXPECT-ROUND@7
Print Int(1E-) ' EXPECT-ROUND@7
Print Int(1D) ' EXPECT-ROUND@7
Print Int(1D+) ' EXPECT-ROUND@7
Print Int(1D-) ' EXPECT-ROUND@7

' end of test_original_float_empty_exponents.bas
