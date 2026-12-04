' Project: fb-linter parameter-loop interfaces
' File: parameter_loops_members.bi
' Purpose: Exercise original definition slots across native interface kinds.
' Responsibilities: Member, property, constructor, foreign and descriptor bodies.
' This file intentionally does NOT execute these accepted definitions.
Namespace LoopInterfaces
    Type Holder
        storedValue As Long
        Declare Sub Advance(ByVal inputValue As Long)
        Declare Property Count(ByVal inputValue As Long)
        Declare Constructor(ByVal inputValue As Long)
    End Type

    Sub Holder.Advance(ByVal inputValue As Long)
        For inputValue = 1 To 0 ' EXPECT: inputValue
        Next inputValue
    End Sub

    Property Holder.Count(ByVal inputValue As Long)
        For inputValue As Long = 1 To 0 ' EXPECT: inputValue
        Next inputValue
    End Property

    Constructor Holder(ByVal inputValue As Long)
        For inputValue = 1 To 0 ' EXPECT: inputValue
        Next inputValue
    End Constructor

    Sub Descriptor(inputValues() As Long)
        For inputValues As Long = 1 To 0 ' EXPECT: inputValues
        Next inputValues
    End Sub

    Extern "C"
        Declare Sub ForeignLoop(ByVal prototypeName As Long)
    End Extern
    Sub ForeignLoop(ByVal bodyName As Long)
        For bodyName = 1 To 0 ' EXPECT: bodyName
        Next bodyName
    End Sub
End Namespace
' end of parameter_loops_members.bi
