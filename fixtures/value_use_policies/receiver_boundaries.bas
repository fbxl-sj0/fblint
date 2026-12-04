' Project: fb-linter recursive receiver boundaries
' File: receiver_boundaries.bas
' Purpose: Exercise receiver slot dependencies and real method contracts.
' Responsibilities: Namespace, overload, ByRef and dispatch boundaries.
' This file intentionally does NOT execute effectful or infinite recursion.
Namespace Qualified
    Type Worker
        StateValue As Integer
        Declare Function Walk(ByVal Depth As Integer) As Integer
    End Type
    Function Worker.Walk(ByVal Depth As Integer) As Integer ' RECEIVER: Walk
        If Depth <= 0 Then Return 1
        Return This.Walk(Depth - 1)
    End Function
End Namespace
Type BaseCounter Extends Object
    Declare Virtual Function Walk(ByVal Depth As Integer) As Integer
    Declare Function DirectWalk(ByVal Depth As Integer) As Integer
End Type
Function BaseCounter.Walk(ByVal Depth As Integer) As Integer
    If Depth <= 0 Then Return 1
    Return Walk(Depth - 1)
End Function
Function BaseCounter.DirectWalk(ByVal Depth As Integer) As Integer ' RECEIVER: DirectWalk
    If Depth <= 0 Then Return 1
    Return DirectWalk(Depth - 1)
End Function
Type DerivedCounter Extends BaseCounter
    Declare Function Walk(ByVal Depth As Integer) As Integer Override
    Declare Function OwnWalk(ByVal Depth As Integer) As Integer
End Type
Function DerivedCounter.Walk(ByVal Depth As Integer) As Integer
    If Depth <= 0 Then Return 1
    Return Base.Walk(Depth - 1)
End Function
Function DerivedCounter.OwnWalk(ByVal Depth As Integer) As Integer ' RECEIVER: OwnWalk
    If Depth <= 0 Then Return 1
    Return This.OwnWalk(Depth - 1)
End Function
Type OverloadedCounter
    StateValue As Integer
    Declare Function Walk Overload(ByVal Depth As Integer) As Integer
    Declare Function Walk Overload(ByVal Depth As Double) As Integer
End Type
Function OverloadedCounter.Walk(ByVal Depth As Integer) As Integer
    Return Walk(CDbl(Depth))
End Function
Function OverloadedCounter.Walk(ByVal Depth As Double) As Integer
    Return 1
End Function
Type OpaqueCounter
    StateValue As Integer
    Declare Function Walk(ByVal Depth As Integer) As Integer
End Type
Function OpaqueCounter.Walk(ByVal Depth As Integer) As Integer
    Asm
        nop
    End Asm
    If Depth <= 0 Then Return 1
    Return This.Walk(Depth - 1)
End Function
Type AddressCounter
    StateValue As Integer
    Declare Function Walk(ByVal Depth As Integer) As Integer
End Type
Dim Shared EscapedObject As Any Ptr
Function AddressCounter.Walk(ByVal Depth As Integer) As Integer
    EscapedObject = @This
    If Depth <= 0 Then Return 1
    Return Walk(Depth - 1)
End Function
Type SlotCounter
    Declare Function Walk(ByVal Depth As Integer, ByRef Other As SlotCounter) As Integer
    Declare Function Meaningful(ByVal Depth As Integer, ByRef Other As SlotCounter) As Integer
    StateValue As Integer
End Type
Function SlotCounter.Walk(ByVal Depth As Integer, ByRef Other As SlotCounter) As Integer
    If Depth <= 0 Then Return 1
    ' THIS supplies an explicit argument which the callee never reads.
    Return This.Walk(Depth - 1, This)
End Function
Function SlotCounter.Meaningful(ByVal Depth As Integer, ByRef Other As SlotCounter) As Integer
    If Depth <= 0 Then Return Other.StateValue
    Return Other.Meaningful(Depth - 1, This)
End Function
Type FieldCounter
    StateValue As Integer
    Declare Function Walk(ByVal Depth As Integer, ByVal Carry As Integer) As Integer
    Declare Function AliasWalk(ByVal Depth As Integer, ByVal Carry As Integer) As Integer
End Type
Function FieldCounter.Walk(ByVal Depth As Integer, ByVal Carry As Integer) As Integer
    If Depth <= 0 Then Return 1
    Return This.Walk(Depth - 1, Carry + StateValue)
End Function
Function FieldCounter.AliasWalk(ByVal Depth As Integer, ByVal Carry As Integer) As Integer
    If Depth <= 0 Then Return 1
    Dim AliasValue As FieldCounter Ptr = @This
    Return AliasValue->AliasWalk(Depth - 1, Carry + AliasValue->StateValue)
End Function
Type LifetimeCounter
    StateValue As Integer
    Declare Constructor()
    Declare Destructor()
End Type
Constructor LifetimeCounter()
    StateValue = 1
End Constructor
Destructor LifetimeCounter()
    StateValue = 0
End Destructor
' end of receiver_boundaries.bas
