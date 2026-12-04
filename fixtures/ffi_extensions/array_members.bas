' Project: fb-linter constructor array regression
' File: array_members.bas
' Purpose: Detect untouched Any arrays while preserving conservative access barriers.
' Responsibilities: Fixed arrays, ordinary defaults, writes and other receivers.
' This file intentionally does NOT execute constructors or read uninitialized values.

Type Untouched
    Values(0 To 3) As Long = Any
    Declare Constructor()
End Type
Constructor Untouched() ' EXPECT: FBL-INIT-004
End Constructor

Type Ordinary
    Values(0 To 3) As Long
    Declare Constructor()
End Type
Constructor Ordinary()
End Constructor

Type ExplicitElements
    Values(0 To 1) As Long = Any
    Declare Constructor()
End Type
Constructor ExplicitElements()
    This.Values(0) = 0
    This.Values(1) = 0
End Constructor

Type OtherReceiver
    Values(0 To 1) As Long = Any
    Declare Constructor(ByRef Other As OtherReceiver)
End Type
Constructor OtherReceiver(ByRef Other As OtherReceiver) ' EXPECT: FBL-INIT-004
    Other.Values(0) = 0
    Other.Values(1) = 0
End Constructor

Type ConditionalArray
    Values(0 To 1) As Long = Any
    Declare Constructor(ByVal Fill As Boolean)
End Type
Constructor ConditionalArray(ByVal Fill As Boolean) ' EXPECT: FBL-INIT-004
    If Fill Then
        This.Values(0) = 0
        This.Values(1) = 0
    End If
End Constructor

' end of array_members.bas
