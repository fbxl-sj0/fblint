' Project: fb-linter regression fixtures
' File: test_lifecycle_flow.bas
' Purpose: Exercise active-type dispatch and compiler-owned call paths.
' Responsibilities: Abstract slots, helpers, recursion and unreachable controls.
' This file intentionally does NOT execute unsafe lifecycle bodies by default.

#Lang "fb"
Dim Shared As Long ObservedValue
Type AbstractPhase Extends Object
    Declare Constructor()
    Declare Virtual Destructor()
    Declare Abstract Function Value() As Long
    Declare Sub Capture()
    Declare Sub Guarded(ByVal Enabled As Boolean)
End Type
Type CompletePhase Extends AbstractPhase
    Declare Constructor()
    Declare Virtual Destructor() Override
    Declare Virtual Function Value() As Long Override
End Type
Constructor AbstractPhase() ' EXPECT: FBL-LIFE-002
    This.Capture()
End Constructor
Destructor AbstractPhase() ' EXPECT: FBL-LIFE-002
    This.Capture()
End Destructor
Sub AbstractPhase.Capture()
    ObservedValue = This.Value()
End Sub
Sub AbstractPhase.Guarded(ByVal Enabled As Boolean)
    If Enabled Then
        This.Capture()
    End If
End Sub
Constructor CompletePhase() ' EXPECT: FBL-LIFE-001
    This.Capture()
End Constructor
Destructor CompletePhase() ' EXPECT: FBL-LIFE-001
    This.Capture()
End Destructor
Function CompletePhase.Value() As Long
    Return 20
End Function

Type SkippedPhase Extends Object
    Declare Constructor()
    Declare Abstract Function Value() As Long
End Type
Constructor SkippedPhase()
    GoTo Completed
    ObservedValue = This.Value()
Completed:
End Constructor

Type GuardedPhase Extends AbstractPhase
    Declare Constructor()
    Declare Virtual Function Value() As Long Override
End Type
Constructor GuardedPhase()
    This.Guarded(False)
End Constructor
Function GuardedPhase.Value() As Long
    Return 30
End Function

Type ConditionalPhase Extends AbstractPhase
    Declare Constructor(ByVal Enabled As Boolean)
    Declare Virtual Function Value() As Long Override
End Type
Constructor ConditionalPhase(ByVal Enabled As Boolean) ' EXPECT: FBL-LIFE-001
    If Enabled Then This.Capture()
End Constructor
Function ConditionalPhase.Value() As Long
    Return 40
End Function

' The abstract base body is deliberately unsafe. Only the isolated runtime
' check opts into it, with -exx converting the null slot into an FB error.
If Command(1) = "--crash" Then
    Dim UnsafeInstance As CompletePhase
End If
' end of test_lifecycle_flow.bas
