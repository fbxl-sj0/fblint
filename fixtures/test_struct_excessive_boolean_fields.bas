' Project: fb-linter regression fixtures
' ---------------------------------------
'
' File: test_struct_excessive_boolean_fields.bas
'
' Purpose:
'
'     Verify the opt-in compiler-backed UDT Boolean-field design warning.
'
' Responsibilities:
'
'     - report a plain UDT with more than three scalar Boolean fields
'     - keep three-field, array, and pointer cases quiet
'
' This file intentionally does NOT contain:
'
'     - a claim that the fields encode mutually exclusive states
'     - automatic refactoring of a UDT into an enum
'
#lang "fb"

Type WorkerState ' EXPECT: FBL-DECL-025
    IsQueued As Boolean
    IsRunning As Boolean
    IsComplete As Boolean
    HasFailed As Boolean
    AttemptCount As Integer
End Type

Type ThreeFlags
    IsOpen As Boolean
    IsDirty As Boolean
    IsSaved As Boolean
    Revision As Integer
End Type

Type ArrayFlags
    Flags(0 To 3) As Boolean
    IsReady As Boolean
    IsActive As Boolean
    IsDone As Boolean
End Type

Type PointerFlag
    State As Boolean Ptr
    IsOpen As Boolean
    IsDirty As Boolean
    IsSaved As Boolean
End Type

' end of test_struct_excessive_boolean_fields.bas
