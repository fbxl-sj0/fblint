' Project: fb-linter recursive parameter data flow
' File: recursive_param.bas
' Purpose: Exercise exact self-call slots, local flows and meaningful uses.
' Responsibilities: Positive parameter declarations and side-effect boundaries.
' This file intentionally does NOT execute unbounded or unsafe recursion.
Function CountDown(ByVal Depth As Integer, ByVal Carry As Integer) As Integer ' RECURSIVE: Carry
    If Depth <= 0 Then Return 1
    Return CountDown(Depth - 1, Carry + 1)
End Function
Function SwapSlots(ByVal FirstValue As Integer, ByVal SecondValue As Integer) As Integer ' RECURSIVE: FirstValue, SecondValue
    Return SwapSlots(SecondValue, FirstValue)
End Function
Function LiveSwap(ByVal FirstValue As Integer, ByVal SecondValue As Integer) As Integer
    If FirstValue = 0 Then Return 1
    Return LiveSwap(SecondValue, FirstValue)
End Function
Function LocalCarry(ByVal Depth As Integer, ByVal Carry As Integer) As Integer ' RECURSIVE: Carry
    If Depth <= 0 Then Return 1
    Dim NextCarry As Integer = Carry + 1
    Return LocalCarry(Depth - 1, NextCarry)
End Function
Function FoldCarry(ByVal Depth As Integer, ByVal Carry As Integer) As Integer ' RECURSIVE: Carry
    If Depth <= 0 Then Return 1
    Return FoldCarry(Depth - 1, Carry * 0)
End Function
Function UpdateCarry(ByVal Depth As Integer, ByVal Carry As Integer) As Integer ' RECURSIVE: Carry
    If Depth <= 0 Then Return 1
    Carry += 1
    Return UpdateCarry(Depth - 1, Carry)
End Function
Function UsedResult(ByVal Depth As Integer, ByVal Carry As Integer) As Integer
    If Depth <= 0 Then Return Carry
    Return UsedResult(Depth - 1, Carry + 1)
End Function
Declare Function Observe(ByVal Value As Integer) As Integer
Function EffectCarry(ByVal Depth As Integer, ByVal Carry As Integer) As Integer
    If Depth <= 0 Then Return 1
    Return EffectCarry(Depth - 1, Observe(Carry))
End Function
Function ReferenceCarry(ByVal Depth As Integer, ByRef Carry As Integer) As Integer
    If Depth <= 0 Then Return 1
    Carry += 1
    Return ReferenceCarry(Depth - 1, Carry)
End Function
Function UnusedCarry(ByVal Depth As Integer, ByVal Carry As Integer) As Integer
    If Depth <= 0 Then Return 1
    Return UnusedCarry(Depth - 1, 0)
End Function
Type Payload
    FieldValue As Integer
End Type
Function FieldCarry(ByVal Depth As Integer, ByVal Carry As Payload) As Integer ' RECURSIVE: Carry
    If Depth <= 0 Then Return 1
    Dim NextValue As Payload
    NextValue.FieldValue = Carry.FieldValue
    Return FieldCarry(Depth - 1, NextValue)
End Function
' end of recursive_param.bas
