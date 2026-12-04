'
' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_assigned_byval_parameters.bas
'
' Purpose:
'
'     Exercise detection of direct writes to compiler-resolved ByVal parameters.
'
' Responsibilities:
'
'     - report direct and compound writes to local ByVal parameter copies
'     - preserve ByRef writes and indirect pointer writes
'     - include compiler-accepted macro and conditional writes
'
' This file intentionally does NOT contain:
'
'     - procedure-call argument-mode inference
'     - production application behavior
'
#lang "fb"

Private Sub AssignByVal(ByVal value As Integer) ' EXPECT: FBL-DATA-004
    value = value * 2
End Sub

Private Sub CompoundAssignByVal(ByVal value As Integer) ' EXPECT: FBL-DATA-004
    value += 1
End Sub

Private Sub UseByValAsLoopCounter(ByVal value As Integer) ' EXPECT: FBL-DATA-004
    For value = 1 To 2
        Print value
    Next
End Sub

Private Sub AssignByRef(ByRef value As Integer)
    value = value * 2
End Sub

Private Sub ReadByVal(ByVal value As Integer)
    Print value
End Sub

Private Sub AssignImplicitInteger(value As Integer) ' EXPECT-SEMANTIC: FBL-DATA-004
    value = value + 1
End Sub

Private Sub CompoundAssignImplicitInteger(value As Integer) ' EXPECT-SEMANTIC: FBL-DATA-004
    value += 1
End Sub

Private Sub UseImplicitByValAsLoopCounter(value As Integer) ' EXPECT-SEMANTIC: FBL-DATA-004
    For value = 1 To 2
        Print value
    Next
End Sub

Private Sub AssignImplicitString(value As String)
    value = value + "!"
End Sub

Private Sub WriteThroughByValPointer(ByVal address As Integer Ptr)
    *address = 10
End Sub

#macro AssignThroughMacro(target)
    target = 10
#endmacro

Private Sub AssignByValThroughMacro(ByVal value As Integer) ' EXPECT: FBL-DATA-004
    AssignThroughMacro(value)
End Sub

Private Sub AssignByValInConditional(ByVal value As Integer) ' EXPECT: FBL-DATA-004
    #if 1
        value = 10
    #endif
End Sub

Dim As Integer callerValue = 10
AssignByVal(callerValue)
AssignByRef(callerValue)
Print callerValue

' end of test_assigned_byval_parameters.bas
