' Project: fb-linter regression tests
' File: test_array_policy_semantics.bas
' Purpose: Review selected local erase state and preserve-loop allocation policy.
' Responsibilities: Actual descriptors, constructor ownership and quiet controls.
' This file intentionally does NOT execute unsafe array accesses.
#Define READ_ERASED(values) Print values(0)
#Define RESIZE_VALUES(values, capacity) ReDim Preserve values(0 To capacity + 1)
Dim constructorValues() As Integer
ReDim constructorValues(0 To 2)
Erase constructorValues
constructorValues(0) = 1 ' EXPECT: FBL522
Dim Shared sharedValues() As Integer

Sub TouchUnknownState()
End Sub
Sub ReviewErase()
    Dim values() As Integer
    ReDim values(0 To 2)
    Erase values
    Print values(0) ' EXPECT: FBL522
    READ_ERASED(values) ' EXPECT: FBL522
    Print UBound(values), LBound(values)
    ReDim values(0 To 2)
    Print values(0)
    Erase values
    TouchUnknownState()
    Print values(0)
End Sub
Sub GuardedErase()
    Dim values() As Integer
    ReDim values(0 To 2)
    Erase values
    If UBound(values) >= 0 Then Print values(0)
End Sub
Sub OtherStorage(values() As Integer)
    Erase values
    Print values(0)
    ReDim sharedValues(0 To 2)
    Erase sharedValues
    Print sharedValues(0)
    Dim fixedValues(0 To 2) As Integer
    Erase fixedValues
    Print fixedValues(0)
    Static staticValues() As Integer
    ReDim staticValues(0 To 2)
    Erase staticValues
    Print staticValues(0)
End Sub
Sub DeadArrayUse()
    Dim values() As Integer
    ReDim values(0 To 2)
    Erase values
    Return
    Print values(0)
End Sub
Sub PreserveLoop(ByVal capacity As Integer)
    Dim values() As Integer
    Do
        ReDim Preserve values(0 To 2) ' EXPECT: FBL523
        ReDim Preserve values(0 To capacity + 1) ' EXPECT: FBL523
        ReDim Preserve values(0 To capacity + 2) ' EXPECT: FBL523
        RESIZE_VALUES(values, capacity) ' EXPECT: FBL523
        ReDim values(0 To capacity + 1)
        ReDim Preserve values(0 To capacity * 2 + 1)
        ReDim Preserve values(0 To (capacity Shl 1) + 1)
        Exit Do
    Loop
    ReDim Preserve values(0 To capacity + 1)
End Sub
Sub DeadPreserveLoop()
    Dim values() As Integer
    Return
    Do
        ReDim Preserve values(0 To 2)
        Exit Do
    Loop
End Sub
#If 0
    Erase undefinedValues
    Print undefinedValues(0)
    ReDim Preserve undefinedValues(0 To 2)
#EndIf
' end of test_array_policy_semantics.bas
