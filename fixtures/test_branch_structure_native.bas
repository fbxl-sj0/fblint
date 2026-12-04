' Project: fb-linter regression tests
' File: test_branch_structure_native.bas
' Purpose: Measure truth, call order and the condition-temporary counterexample.
' Responsibilities: Native oracles for the offered and rejected transformations.
' This file intentionally does NOT depend on linter findings.
#Lang "fb"
Dim Shared As String Events
Function MarkCondition(ByVal Value As Double, ByVal Marker As String) As Double
    Events += Marker
    Return Value
End Function
Type LifetimeValue
    Value As Integer
    Declare Destructor()
End Type
Destructor LifetimeValue()
    Events += "X"
End Destructor
Function MakeLifetimeValue() As LifetimeValue
    Return Type<LifetimeValue>(1)
End Function

' Statement conditions select Integer here, not the disagreeing Boolean cast.
' Changing Else/If spelling must preserve that actual selection and call count.
Type CastValue
    Value As Integer
    Declare Operator Cast() As Integer
    Declare Operator Cast() As Boolean
End Type
Operator CastValue.Cast() As Integer
    Events += "I"
    Return Value
End Operator
Operator CastValue.Cast() As Boolean
    Events += "B"
    Return False
End Operator

For LeftValue As Integer = -2 To 2
    For RightValue As Integer = -2 To 2
        Dim As Integer NestedResult = 0
        Events = ""
        If MarkCondition(LeftValue / 4.0, "L") Then
            If MarkCondition(RightValue / 4.0, "R") Then NestedResult = 1
        End If
        Dim As String NestedEvents = Events
        Events = ""
        Dim As Integer MergedResult = 0
        If ((MarkCondition(LeftValue / 4.0, "L")) <> 0) AndAlso ((MarkCondition(RightValue / 4.0, "R")) <> 0) Then MergedResult = 1
        If NestedResult <> MergedResult OrElse NestedEvents <> Events Then End 1
        Dim As Integer NestedElseResult
        Events = ""
        If MarkCondition(LeftValue, "A") Then
            NestedElseResult = 1
        Else
            If MarkCondition(RightValue, "B") Then NestedElseResult = 2 Else NestedElseResult = 3
        End If
        Dim As String NestedElseEvents = Events
        Dim As Integer ElseIfResult
        Events = ""
        If MarkCondition(LeftValue, "A") Then
            ElseIfResult = 1
        ElseIf MarkCondition(RightValue, "B") Then
            ElseIfResult = 2
        Else
            ElseIfResult = 3
        End If
        If NestedElseResult <> ElseIfResult OrElse NestedElseEvents <> Events Then End 2
        Dim As CastValue ConditionValue = Type<CastValue>(RightValue)
        Events = ""
        If MarkCondition(LeftValue, "A") Then
            NestedElseResult = 1
        Else
            If ConditionValue Then NestedElseResult = 2 Else NestedElseResult = 3
        End If
        NestedElseEvents = Events
        Events = ""
        If MarkCondition(LeftValue, "A") Then
            ElseIfResult = 1
        ElseIf ConditionValue Then
            ElseIfResult = 2
        Else
            ElseIfResult = 3
        End If
        If NestedElseResult <> ElseIfResult OrElse NestedElseEvents <> Events OrElse InStr(Events, "B") > 0 Then End 7
        If LeftValue = 0 AndAlso Events <> "AI" Then End 8
    Next RightValue
Next LeftValue
Dim As Integer Ptr TestAddress = CPtr(Integer Ptr, &h100)
For RightValue As Integer = -2 To 2
    Dim As Integer NestedResult = 0
    If TestAddress Then
        If RightValue / 4.0 Then NestedResult = 1
    End If
    Dim As Integer MergedResult = 0
    If (TestAddress <> 0) AndAlso ((RightValue / 4.0) <> 0) Then MergedResult = 1
    If NestedResult <> MergedResult Then End 6
Next RightValue
Events = ""
If MakeLifetimeValue().Value Then
    If MarkCondition(1, "R") Then Events += "T"
End If
Dim As String OriginalEvents = Events
If InStrRev(OriginalEvents, "X") > InStr(OriginalEvents, "R") Then End 3
Events = ""
If (MakeLifetimeValue().Value) AndAlso (MarkCondition(1, "R")) Then Events += "T"
If InStrRev(Events, "X") < InStr(Events, "R") Then End 4
If OriginalEvents = Events Then End 5
Print "branch-structure-native-pass"
End 0
' end of test_branch_structure_native.bas
