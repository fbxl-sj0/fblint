' Project: fb-linter upstream qualification
' File: divide_zero_storage.bas
' Purpose: Exercise compiler-proven integer storage and direct-call divisors.
' Responsibilities: Positive proofs, joins, aliases, guards and call transfer.
' This file intentionally does NOT contain dynamic-storage safety claims.

Type InnerValue
    divisor As Integer
End Type

Type NumberState
    directValue As Integer
    nested As InnerValue
End Type

Sub WriteZero(ByRef value As Integer)
    value = 0
End Sub

Sub WriteOne(ByRef value As Integer)
    value = 1
End Sub

Sub MaybeWriteZero(ByRef value As Integer, ByVal choice As Integer)
    If choice Then value = 0
End Sub

Function ReturnZero() As Integer
    Return 0
End Function

Function ReturnValue(ByVal value As Integer) As Integer
    Return value
End Function

Function ReturnBothZero(ByVal choice As Integer) As Integer
    Return IIf(choice, 0, 0)
End Function

Function ReturnMixed(ByVal choice As Integer) As Integer
    Return IIf(choice, 0, 1)
End Function

Function ReturnZeroBranches(ByVal choice As Integer) As Integer
    If choice Then Return 0
    Return 0
End Function

Function ReturnMixedBranches(ByVal choice As Integer) As Integer
    If choice Then Return 0
    Return 1
End Function

Dim As NumberState state
state.directValue = 0
Print 12 \ state.directValue  ' EXPECT: FBL-NUM-046
state.directValue = 3
Print 12 \ state.directValue

state.nested.divisor = 0
Print 12 Mod state.nested.divisor  ' EXPECT: FBL-NUM-046

Dim As Integer values(0 To 1)
values(0) = 0
values(1) = 2
Print 12 \ values(0)  ' EXPECT: FBL-NUM-046

Dim As Integer allZero(0 To 1)
allZero(0) = 0
allZero(1) = 0
Dim As Integer indexValue = Command(1) <> ""
Print 12 \ allZero(indexValue)  ' EXPECT: FBL-NUM-046
Print 12 \ values(indexValue)

Dim ByRef aliasValue As Integer = state.directValue
aliasValue = 0
Print 12 \ state.directValue  ' EXPECT: FBL-NUM-046

state.directValue = ValInt(Command(2))
If state.directValue = 0 Then
    Print 12 \ state.directValue  ' EXPECT: FBL-NUM-046
End If

Print 12 \ ReturnZero()  ' EXPECT: FBL-NUM-046
Print 12 \ ReturnValue(0)  ' EXPECT: FBL-NUM-046
Print 12 \ ReturnValue(2)

WriteZero state.directValue
Print 12 \ state.directValue  ' EXPECT: FBL-NUM-046
WriteOne state.directValue
Print 12 \ state.directValue

If Command(3) <> "" Then
    state.directValue = 0
Else
    state.directValue = 0
End If
Print 12 \ state.directValue  ' EXPECT: FBL-NUM-046

If Command(4) <> "" Then
    state.directValue = 0
Else
    state.directValue = 1
End If
Print 12 \ state.directValue

Do
    state.directValue = 0
    Exit Do
Loop
Print 12 \ state.directValue  ' EXPECT: FBL-NUM-046

Print 12 \ ReturnBothZero(Command(5) <> "")  ' EXPECT: FBL-NUM-046
Print 12 \ ReturnMixed(Command(6) <> "")
Print 12 \ ReturnZeroBranches(Command(5) <> "")  ' EXPECT: FBL-NUM-046
Print 12 \ ReturnMixedBranches(Command(6) <> "")

state.directValue = 4
MaybeWriteZero state.directValue, Command(7) <> ""
Print 12 \ state.directValue

Dim dynamicValues() As Integer
ReDim dynamicValues(0 To 1)
dynamicValues(0) = 0
Print 12 \ dynamicValues(0)

' end of divide_zero_storage.bas
