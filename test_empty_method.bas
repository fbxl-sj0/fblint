/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_empty_method.bas

    Purpose:

        Exercise the compiler-confirmed empty-routine check and its
        conservative statement-tracking boundaries.

    Responsibilities:

        - identify comment-only and inline empty routine bodies
        - keep declaration-only prototypes and routines with source statements quiet
        - ignore source removed by an obvious false preprocessor branch

    This file intentionally does NOT contain:

        - runtime test harness logic
        - production routines
'/

#lang "fb"

Declare Sub PrototypeOnly()
Declare Function PrototypeCondition() As Integer

Type EmptyMethodKinds
    value As Integer
    Declare Constructor()
    Declare Destructor()
    Declare Property EmptyValue() As Integer
    Declare Operator Cast() As Integer
End Type

Sub EmptySubOnlyComments() ' EXPECT: FBL-METH-001
    ' Work on this stub has not started.
End Sub

Function EmptyFunctionOnlyComments() As Integer ' EXPECT: FBL-METH-001
    Rem Work on this function has not started.
End Function

Sub EmptyInline(): End Sub ' EXPECT: FBL-METH-001

Sub EmptyDisabledBody() ' EXPECT: FBL-METH-001
#if 0
    Print "not compiled"
#endif
End Sub

Sub NonEmptyRoutine()
    Dim counter As Integer = 0
End Sub

Function NonEmptyFunction() As Integer
    If PrototypeCondition() Then
    End If
End Function

Sub NonEmptyInline(): Print "work": End Sub

Sub ContinuedRoutineHeader( _
    ByVal value As Integer _
)
    Print value
End Sub

Constructor EmptyMethodKinds() ' EXPECT: FBL-METH-001
End Constructor

Destructor EmptyMethodKinds() ' EXPECT: FBL-METH-001
End Destructor

Property EmptyMethodKinds.EmptyValue() As Integer ' EXPECT: FBL-METH-001
End Property

Operator EmptyMethodKinds.Cast() As Integer ' EXPECT: FBL-METH-001
End Operator

' end of test_empty_method.bas
