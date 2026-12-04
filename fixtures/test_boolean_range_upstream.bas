' Project: fb-linter upstream projection fixtures
' File: test_boolean_range_upstream.bas
' Purpose: Translate applicable original Clippy and Pylint comparisons.
' Responsibilities: Bound order, all original cycle forms and mutation boundaries.
' This file intentionally does NOT reproduce Python or Rust-specific syntax.
#Lang "fb"
Declare Function ComparisonGuard() As Integer
Sub ReviewOriginalComparisons(ByVal a As Long, ByVal b As Long, ByVal c As Long, ByVal d As Long)
    Dim As Integer resultValue
    Dim crates(0 To 1) As Long
    resultValue = (a > b) AndAlso (b > a) ' EXPECT: FBL-BOOL-018
    resultValue = (a > 100) AndAlso (a < b) AndAlso (b < 15) ' EXPECT: FBL-BOOL-018
    resultValue = (a > b) AndAlso (b > c) AndAlso (c > a) ' EXPECT: FBL-BOOL-018
    resultValue = (a > b) AndAlso (b > c) AndAlso (c > d) AndAlso (d >= a) ' EXPECT: FBL-BOOL-018
    resultValue = (a > 100) AndAlso (c = b) AndAlso (a < 10) ' EXPECT: FBL-BOOL-018
    resultValue = (a > b) AndAlso (b = a) ' EXPECT: FBL-BOOL-018
    resultValue = (a >= b) AndAlso (b > a) ' EXPECT: FBL-BOOL-018
    resultValue = (a < 5) AndAlso (a > 5) ' EXPECT: FBL-BOOL-018
    resultValue = (a >= b) AndAlso (b >= a) ' EXPECT: FBL-BOOL-016
    resultValue = (a >= b) AndAlso (b >= c) AndAlso (c >= a) ' EXPECT: FBL-BOOL-016
    resultValue = (a <= b) AndAlso (b <= c) AndAlso (c <= d) AndAlso (d <= a) ' EXPECT: FBL-BOOL-016
    resultValue = (a >= 5) AndAlso (5 >= a) ' EXPECT: FBL-BOOL-016
    resultValue = (a >= 5) AndAlso (5 >= b) AndAlso (b >= a) ' EXPECT: FBL-BOOL-016
    resultValue = (a > b) AndAlso (b > a) AndAlso ComparisonGuard() ' EXPECT: FBL-BOOL-018
    resultValue = (a >= b) AndAlso (b >= a) AndAlso ComparisonGuard() ' EXPECT: FBL-BOOL-016
    resultValue = (a > b) AndAlso ComparisonGuard() AndAlso (b > a)
    resultValue = (a >= b) AndAlso ComparisonGuard() AndAlso (b >= a)
    resultValue = (a > b) AndAlso (b > a) AndAlso (c > d) AndAlso (d > c) ' EXPECT: FBL-BOOL-018
    resultValue = (a >= b) AndAlso (b >= a) AndAlso (c >= d) AndAlso (d >= c) ' EXPECT: FBL-BOOL-016 EXPECT: FBL-BOOL-016
    resultValue = (a > b) AndAlso (b > a) AndAlso (c >= d) AndAlso (d >= c) ' EXPECT: FBL-BOOL-018
    resultValue = (a < -5) AndAlso (a > -1) ' EXPECT: FBL-BOOL-018
    resultValue = (crates(0) > a) AndAlso (a > crates(0)) ' EXPECT: FBL-BOOL-018
    resultValue = (a > 10) AndAlso (a >= 11) ' EXPECT: FBL-BOOL-019
    resultValue = (a > 10) AndAlso (a > 12) ' EXPECT: FBL-BOOL-019
    resultValue = (a < 10) AndAlso (a <= 9) ' EXPECT: FBL-BOOL-019
    resultValue = (a < 10) AndAlso (a < 7) ' EXPECT: FBL-BOOL-019
    resultValue = (10 < a) AndAlso (12 < a) ' EXPECT: FBL-BOOL-019
    resultValue = (a > 10) AndAlso (a < 20)
    resultValue = (a >= 10) AndAlso (a <= 20)
End Sub
' end of test_boolean_range_upstream.bas
