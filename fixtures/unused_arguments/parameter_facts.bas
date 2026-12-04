' Project: fb-linter unused-argument regression work
' File: parameter_facts.bas
' Purpose: Expose exact formal/body-variable and callback identities.
' Responsibilities: Methods, overrides, renamed prototypes and address escapes.
' This file intentionally does NOT implement or approximate a linter rule.
#Lang "fb"

Type BaseWorker Extends Object
    Declare Virtual Function compute(ByVal requiredSlot As Integer) As Integer
End Type

Type Worker Extends BaseWorker
    Declare Function compute(ByVal requiredSlot As Integer) As Integer Override
    Declare Function work(ByVal prototypeLive As Integer, ByVal prototypeSpare As Integer) As Integer
    Declare Static Sub helper(ByVal spareSlot As Integer)
End Type

Type Storage
    storedValue As Integer
    Declare Constructor(ByVal prototypeValue As Integer, ByVal prototypeSpare As Integer)
    Declare Property item(ByVal prototypeIndex As Integer) As Integer
    Declare Property item(ByVal prototypeIndex As Integer, ByVal prototypeValue As Integer)
End Type

Function BaseWorker.compute(ByVal requiredSlot As Integer) As Integer
    Return 7
End Function

Function Worker.compute(ByVal requiredSlot As Integer) As Integer
    Return 9
End Function

Function Worker.work(ByVal actualLive As Integer, ByVal actualSpare As Integer) As Integer ' EXPECT-ARG: actualSpare
    Return actualLive + compute(1)
End Function

Sub Worker.helper(ByVal spareSlot As Integer) ' EXPECT-ARG: spareSlot
    Print 1
End Sub

Constructor Storage(ByVal actualValue As Integer, ByVal actualSpare As Integer) ' EXPECT-ARG: actualSpare
    storedValue = actualValue
End Constructor

Property Storage.item(ByVal actualIndex As Integer) As Integer ' EXPECT-ARG: actualIndex
    Return storedValue
End Property

Property Storage.item(ByVal actualIndex As Integer, ByVal actualValue As Integer) ' EXPECT-ARG: actualIndex
    storedValue = actualValue
End Property

Private Function localWork(ByVal actualLive As Integer, ByVal actualSpare As Integer) As Integer ' EXPECT-ARG: actualSpare
    Return actualLive
End Function

Sub publicWork(ByVal actualLive As Integer, ByVal actualSpare As Integer) ' EXPECT-ARG: actualSpare
    Print actualLive
End Sub

Function callbackWork Cdecl(ByVal requiredSlot As Integer) As Integer
    Return 10
End Function

Dim As Function Cdecl(ByVal As Integer) As Integer callbackPointer = @callbackWork
Dim As Worker instance
Print instance.work(2, 3)
Print localWork(4, 5)
publicWork 6, 7
Worker.helper 8
Print callbackPointer(9)
Dim As Storage stored = Storage(10, 11)
Print stored.item(12)
stored.item(13) = 14
Print stored.item(15)
End 0
' end of parameter_facts.bas
