' Project: fb-linter regression tests
' File: test_empty_body_iterators.bas
' Purpose: Keep loop-control effects separate from the written loop body.
' Responsibilities: Overloaded iterators, pointer counters and cleanup controls.
' This file intentionally does NOT imply that empty loops can be deleted.
#Lang "fb"
Dim Shared As Integer ControlEffects, CleanupEffects
Type BodyIterator
    Value As Integer
    Declare Constructor(ByVal InitialValue As Integer)
    Declare Operator For()
    Declare Operator Step()
    Declare Operator Next(ByRef EndValue As BodyIterator) As Integer
End Type
Constructor BodyIterator(ByVal InitialValue As Integer)
    Value = InitialValue
End Constructor
Operator BodyIterator.For()
    ControlEffects += 1
End Operator
Operator BodyIterator.Step()
    Value += 1
    ControlEffects += 1
End Operator
Operator BodyIterator.Next(ByRef EndValue As BodyIterator) As Integer
    Return Value <= EndValue.Value
End Operator
Type BodyLifetime
    Value As Integer
    Declare Destructor()
End Type
Destructor BodyLifetime()
    CleanupEffects += 1
End Destructor
Function BodyCondition() As Integer
    ControlEffects += 1
    Return 0
End Function

' Keep both cleanup arms in the semantic model. The installed compiler runs
' both arrays' destructors for this inline form, even when only THEN executes.
' Do not let that separate compiler defect hide the loop-control assertions.
Sub CleanupArms(ByVal ConditionValue As Integer)
    If ConditionValue Then Dim ScopedValues(0 To 1) As BodyLifetime Else Dim OtherValues(0 To 1) As BodyLifetime
End Sub

For IteratorValue As BodyIterator = BodyIterator(1) To BodyIterator(2) ' EXPECT-EMPTY: FBL-LOOP-013
Next
Dim Values(0 To 1) As Integer
For PointerValue As Integer Ptr = @Values(0) To @Values(1) ' EXPECT-EMPTY: FBL-LOOP-013
Next
While BodyCondition() ' EXPECT-EMPTY: FBL-LOOP-012
Wend
Do ' EXPECT-EMPTY: FBL-LOOP-012
Loop While BodyCondition()
If BodyCondition() Then ' EXPECT-EMPTY: FBL-CF-008
End If
If ControlEffects Then Dim ScopedValues(0 To 1) As BodyLifetime
If ControlEffects Then
    Dim ScopedValue As BodyLifetime
End If
If ControlEffects <> 6 OrElse CleanupEffects <> 3 Then
    Print "Unexpected control/cleanup counts:"; ControlEffects; CleanupEffects
    End 1
End If
Print "iterator and condition side effects preserved"
' end of test_empty_body_iterators.bas
