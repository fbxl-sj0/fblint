' Project: fb-linter independent value-effect audit
' File: value_effect_boundaries.bas
' Purpose: Retain observable lifetime effects around apparently unused recursion inputs.
' Responsibilities: Managed copy/destruction and useful caller-visible work.
' This file intentionally does NOT execute unbounded recursion or remove arguments.
#Lang "fb"

Dim Shared CopyEffects As Long
Dim Shared DestructorEffects As Long

Type Observable
    Number As Long
    Declare Constructor()
    Declare Constructor(ByRef Other As Observable)
    Declare Destructor()
End Type

Constructor Observable()
    Number = 1
End Constructor

Constructor Observable(ByRef Other As Observable)
    Number = Other.Number
    CopyEffects += 1
End Constructor

Destructor Observable()
    DestructorEffects += 1
End Destructor

Private Function RecursiveLifetime(ByVal Depth As Long, ByVal Value As Observable) As Long
    If Depth <= 0 Then Return 1
    Return RecursiveLifetime(Depth - 1, Value)
End Function

Private Function ForwardLifetime(ByVal Depth As Long, ByVal Value As Observable) As Long
    Dim Copied As Observable = Value
    If Depth <= 0 Then Return 1
    Return ForwardLifetime(Depth - 1, Copied)
End Function

Dim Original As Observable
CopyEffects = 0
DestructorEffects = 0
Dim ResultValue As Long = RecursiveLifetime(2, Original)
Assert(ResultValue = 1 AndAlso CopyEffects > 0 AndAlso CopyEffects = DestructorEffects)
CopyEffects = 0
DestructorEffects = 0
ResultValue = ForwardLifetime(2, Original)
Assert(ResultValue = 1 AndAlso CopyEffects > 0 AndAlso CopyEffects = DestructorEffects)
Print "lifetime-effects-observed"

' end of value_effect_boundaries.bas
