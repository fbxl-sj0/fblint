' Project: fb-linter recursive parameter boundaries
' File: recursive_boundaries.bas
' Purpose: Exercise slot pruning, actual calls, references and object effects.
' Responsibilities: Positive declarations and meaningful-use exclusions.
' This file intentionally does NOT execute infinite or unsafe recursive paths.
Function Independent(ByVal Depth As Integer, ByVal DeadOne As Integer, ByVal DeadTwo As Integer, ByVal LiveValue As Integer) As Integer ' RECURSIVE: DeadOne, DeadTwo
    If Depth <= 0 Then Return LiveValue
    Return Independent(Depth - 1, DeadTwo, DeadOne, LiveValue)
End Function
Function Ignored(ByVal Depth As Integer, ByVal _Carry As Integer) As Integer
    If Depth <= 0 Then Return 1
    Return Ignored(Depth - 1, _Carry + 1)
End Function
Function UnusedSlot(ByVal FirstValue As Integer, ByVal SecondValue As Integer) As Integer
    Return UnusedSlot(SecondValue, 0)
End Function
Function RefForward(ByVal Depth As Integer, ByRef Carry As Integer) As Integer ' RECURSIVE: Carry
    If Depth <= 0 Then Return 1
    Return RefForward(Depth - 1, Carry)
End Function
Type WithDestructor
    FieldValue As Integer
    Declare Destructor()
End Type
Destructor WithDestructor()
    Print FieldValue
End Destructor
Function LifetimeValue(ByVal Depth As Integer, ByVal Carry As WithDestructor) As Integer
    If Depth <= 0 Then Return 1
    Return LifetimeValue(Depth - 1, Carry)
End Function
Type Payload
    FieldValue As Integer
End Type
Function StorePointer(ByVal Depth As Integer, ByVal Carry As Payload Ptr) As Integer
    If Depth <= 0 Then Return 1
    Carry->FieldValue += 1
    Return StorePointer(Depth - 1, Carry)
End Function
Declare Function OtherOverload Overload(ByVal Depth As Double, ByVal Carry As Integer) As Integer
Function OtherOverload Overload(ByVal Depth As Integer, ByVal Carry As Integer) As Integer
    Return OtherOverload(CDbl(Depth), Carry)
End Function
Function OtherOverload Overload(ByVal Depth As Double, ByVal Carry As Integer) As Integer
    Return 1
End Function
Function PointerCall(ByVal Depth As Integer, ByVal Carry As Integer) As Integer
    If Depth <= 0 Then Return 1
    Dim CallbackValue As Function(ByVal As Integer, ByVal As Integer) As Integer = @PointerCall
    Return CallbackValue(Depth - 1, Carry)
End Function
Namespace Qualified
    Function LoopValue(ByVal Depth As Integer, ByVal Carry As Integer) As Integer ' RECURSIVE: Carry
        If Depth <= 0 Then Return 1
        Return Qualified.LoopValue(Depth - 1, Carry + 1)
    End Function
End Namespace
Type Worker
    StateValue As Integer
    Declare Function LoopValue(ByVal Depth As Integer, ByVal Carry As Integer) As Integer
End Type
Function Worker.LoopValue(ByVal Depth As Integer, ByVal Carry As Integer) As Integer ' RECURSIVE: Carry
    If Depth <= 0 Then Return 1
    Return LoopValue(Depth - 1, Carry)
End Function
Type ReceiverWorker
    StateValue As Integer
    Declare Function LoopValue(ByVal Depth As Integer, ByRef Other As ReceiverWorker) As Integer
End Type
Function ReceiverWorker.LoopValue(ByVal Depth As Integer, ByRef Other As ReceiverWorker) As Integer ' RECURSIVE: Other
    If Depth <= 0 Then Return 1
    If (Depth And 1) Then Return This.LoopValue(Depth - 1, Other)
    Return Other.LoopValue(Depth - 1, Other)
End Function
Function OpaqueBody(ByVal Depth As Integer, ByVal Carry As Integer) As Integer
    Asm
        nop
    End Asm
    If Depth <= 0 Then Return 1
    Return OpaqueBody(Depth - 1, Carry)
End Function
Dim Shared ObservableSink As Integer
Function ReferenceAlias(ByVal Depth As Integer, ByVal Carry As Integer) As Integer
    If Depth <= 0 Then Return 1
    Dim ByRef AliasValue As Integer = ObservableSink
    AliasValue = Carry
    Return ReferenceAlias(Depth - 1, Carry)
End Function
Function PointerIndexStore(ByVal Depth As Integer, ByVal Carry As Integer Ptr) As Integer
    If Depth <= 0 Then Return 1
    Carry[0] += 1
    Return PointerIndexStore(Depth - 1, Carry)
End Function
Type VirtualWorker Extends Object
    Declare Virtual Function LoopValue(ByVal Depth As Integer, ByVal Carry As Integer) As Integer
End Type
Function VirtualWorker.LoopValue(ByVal Depth As Integer, ByVal Carry As Integer) As Integer
    If Depth <= 0 Then Return 1
    Return LoopValue(Depth - 1, Carry)
End Function
Function PointerForward(ByVal Depth As Integer, ByVal Carry As Integer Ptr) As Integer ' RECURSIVE: Carry
    If Depth <= 0 Then Return 1
    Return PointerForward(Depth - 1, Carry + 1)
End Function
Function ArrayForward(ByVal Depth As Integer, Carry() As Integer) As Integer ' RECURSIVE: Carry
    If Depth <= 0 Then Return 1
    Return ArrayForward(Depth - 1, Carry())
End Function
Function IgnoredDestination(ByVal Carry As Integer, ByVal _Ignored As Integer) As Integer
    Return IgnoredDestination(0, Carry)
End Function
Function ScopedValue(ByVal Depth As Integer, ByVal Carry As Integer) As Integer ' RECURSIVE: Carry
    If Depth <= 0 Then Return 1
    Scope
        Dim NextCarry As Integer = Carry + 1
        Return ScopedValue(Depth - 1, NextCarry)
    End Scope
End Function
' end of recursive_boundaries.bas
