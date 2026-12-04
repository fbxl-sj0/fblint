' Project: fb-linter recursive receiver proof
' File: recursive_receiver.bas
' Purpose: Exercise implicit THIS values used only by recursive calls.
' Responsibilities: Positive methods and observable receiver controls.
' This file intentionally does NOT execute unbounded recursive methods.
Type Counter
    StateValue As Integer
    Declare Function Walk(ByVal Depth As Integer) As Integer
    Declare Function ImplicitWalk(ByVal Depth As Integer) As Integer
    Declare Function LocalWalk(ByVal Depth As Integer) As Integer
    Declare Function Rotate(ByVal Depth As Integer, ByRef Other As Counter) As Integer
    Declare Function ReadState(ByVal Depth As Integer) As Integer
    Declare Function WriteState(ByVal Depth As Integer) As Integer
    Declare Function UsedAddress(ByVal Depth As Integer) As Integer
    Declare Function UnusedReceiver(ByVal Depth As Integer) As Integer
End Type
Function Counter.Walk(ByVal Depth As Integer) As Integer ' RECEIVER: Walk
    If Depth <= 0 Then Return 1
    Return This.Walk(Depth - 1)
End Function
Function Counter.ImplicitWalk(ByVal Depth As Integer) As Integer ' RECEIVER: ImplicitWalk
    If Depth <= 0 Then Return 1
    Return ImplicitWalk(Depth - 1)
End Function
Function Counter.LocalWalk(ByVal Depth As Integer) As Integer ' RECEIVER: LocalWalk
    If Depth <= 0 Then Return 1
    Scope
        Dim NextObject As Counter Ptr = @This
        Return NextObject->LocalWalk(Depth - 1)
    End Scope
End Function
Function Counter.Rotate(ByVal Depth As Integer, ByRef Other As Counter) As Integer ' RECEIVER: Rotate
    If Depth <= 0 Then Return 1
    Return Other.Rotate(Depth - 1, This)
End Function
Function Counter.ReadState(ByVal Depth As Integer) As Integer
    If Depth <= 0 Then Return StateValue
    Return ReadState(Depth - 1)
End Function
Function Counter.WriteState(ByVal Depth As Integer) As Integer
    If Depth <= 0 Then Return 1
    StateValue += 1
    Return WriteState(Depth - 1)
End Function
Declare Function Observe(ByVal Value As Any Ptr) As Integer
Function Counter.UsedAddress(ByVal Depth As Integer) As Integer
    If Depth <= 0 Then Return 1
    Dim Outcome As Integer = Observe(@This)
    Return UsedAddress(Depth - 1) + Outcome
End Function
Function Counter.UnusedReceiver(ByVal Depth As Integer) As Integer
    Return Depth
End Function
Type VirtualCounter Extends Object
    Declare Virtual Function Walk(ByVal Depth As Integer) As Integer
End Type
Function VirtualCounter.Walk(ByVal Depth As Integer) As Integer
    If Depth <= 0 Then Return 1
    Return Walk(Depth - 1)
End Function
' end of recursive_receiver.bas
