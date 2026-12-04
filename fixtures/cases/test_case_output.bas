' Project: fb-linter Select Case execution fixtures
' File: test_case_output.bas
' Purpose: Observe first-match, mutation, signedness, NaN and string semantics.
' Responsibilities: Produce deterministic output from valid native branches.
' This file intentionally does NOT execute overflowing arithmetic.
#Lang "fb"
Union DoubleStorage
    Bits As ULongInt
    Value As Double
End Union
Dim Shared As Integer MutableSelector
Function ChangeSelector() As Integer
    MutableSelector = 5
    Return 999
End Function
Dim As Integer ResultValue
Select Case 4
Case 0 To 5: ResultValue = 10
Case 3 To 10: ResultValue = 20
End Select
Print LTrim(Str(ResultValue)); ",";
Dim As LongInt NegativeSelector = -3
Select Case NegativeSelector
Case 0ULL To -1LL: ResultValue = 1
Case Else: ResultValue = 0
End Select
Print LTrim(Str(ResultValue)); ",";
Select Case MutableSelector
Case 5: ResultValue = -1
Case ChangeSelector(): ResultValue = -2
Case 5: ResultValue = MutableSelector
End Select
Print LTrim(Str(ResultValue)); ",";
Dim As DoubleStorage NanStorage
' Quiet IEEE NaN, constructed by bits rather than dividing by zero.
NanStorage.Bits = &H7FF8000000000000ULL
Select Case NanStorage.Value
Case Is < 0: ResultValue = 1
Case Is >= 0: ResultValue = 0
Case Else: ResultValue = 8
End Select
Print LTrim(Str(ResultValue)); ",";
Select Case NanStorage.Value
Case Is < 0, 0: ResultValue = 9
Case Is > 0, 0: ResultValue = 9
Case Else: ResultValue = 2
End Select
Print LTrim(Str(ResultValue)); ",";
Select Case NanStorage.Value
Case 1 To 0: ResultValue = 3
Case Else: ResultValue = 9
End Select
Print LTrim(Str(ResultValue)); ",";
Dim As String TextValue = "A"
Select Case TextValue
Case !"A\x00B": ResultValue = 1
Case "A": ResultValue = 2
End Select
Print LTrim(Str(ResultValue))
' end of test_case_output.bas
