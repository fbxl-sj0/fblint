' Project: fb-linter conditional policy tests
' File: test_branch_inversion_native.bas
' Purpose: Prove the permitted branch exchange and its integer-Not boundary.
' Responsibilities: Truth values, one evaluation, strings and unordered doubles.
' This file intentionally does NOT automatically rewrite source.
#Lang "fb"
Dim Shared As Integer Calls
Dim Shared As Boolean ObservedFlag
Function ObservedBoolean() As Boolean
    Calls += 1
    Return ObservedFlag
End Function
Function OriginalBoolean() As Integer
    If Not ObservedBoolean() Then
        Return 13
    Else
        Return 29
    End If
End Function
Function ReviewedBoolean() As Integer
    If ObservedBoolean() Then
        Return 29
    Else
        Return 13
    End If
End Function
For State As Integer = 0 To 1
    ObservedFlag = CBool(State)
    Calls = 0
    Dim As Integer OriginalResult = OriginalBoolean()
    Assert(Calls = 1)
    Calls = 0
    Assert(ReviewedBoolean() = OriginalResult)
    Assert(Calls = 1)
Next State
For LeftValue As Integer = -2 To 2
    For RightValue As Integer = -2 To 2
        Dim As Integer OriginalResult, ReviewedResult
        If Not (LeftValue = RightValue) Then OriginalResult = 13 Else OriginalResult = 29
        If LeftValue = RightValue Then ReviewedResult = 29 Else ReviewedResult = 13
        Assert(OriginalResult = ReviewedResult)
        If LeftValue <> RightValue Then OriginalResult = 13 Else OriginalResult = 29
        If LeftValue = RightValue Then ReviewedResult = 29 Else ReviewedResult = 13
        Assert(OriginalResult = ReviewedResult)
    Next RightValue
Next LeftValue
Dim As Integer OriginalInteger, IncorrectBooleanRewrite
If Not 1 Then OriginalInteger = 13 Else OriginalInteger = 29
If 1 Then IncorrectBooleanRewrite = 29 Else IncorrectBooleanRewrite = 13
Assert(OriginalInteger <> IncorrectBooleanRewrite)

' The compiler's union storage gives the Double its IEEE quiet-NaN bits
' without performing a division-by-zero operation under runtime checking.
Union InversionFloatBits
    NumericValue As Double
    BitValue As ULongInt
End Union
Dim As InversionFloatBits UnorderedValue
UnorderedValue.BitValue = &h7ff8000000000001ull
Dim As Integer OriginalDouble, ReviewedDouble
If UnorderedValue.NumericValue <> 7.0 Then OriginalDouble = 13 Else OriginalDouble = 29
If UnorderedValue.NumericValue = 7.0 Then ReviewedDouble = 29 Else ReviewedDouble = 13
Assert(OriginalDouble = ReviewedDouble)
Dim As String TextValue = "actual"
Dim As Integer OriginalString, ReviewedString
If TextValue <> "expected" Then OriginalString = 13 Else OriginalString = 29
If TextValue = "expected" Then ReviewedString = 29 Else ReviewedString = 13
Assert(OriginalString = ReviewedString)
Print "branch-inversion-native-pass"
' end of test_branch_inversion_native.bas
