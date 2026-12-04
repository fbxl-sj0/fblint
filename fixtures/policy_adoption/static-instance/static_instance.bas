' Project: fb-linter static member qualification
' File: static_instance.bas
' Purpose: Exercise selected instance/type roles and native static targets.
' Responsibilities: Fields, constants, overloads, inheritance and receiver effects.
' This file intentionally does NOT execute inspection procedures.
Type Widget Extends Object
    Static Count As Long
    Const Limit = 8
    Enum Tokens
        TokenValue = 17
    End Enum
    Value As Long
    Declare Static Function Pick Overload(ByVal Item As Long) As Long
    Declare Function Pick Overload(ByVal Item As Single) As Long
    Declare Static Sub Touch()
    Declare Sub InspectInside()
End Type

Dim As Long Widget.Count

Function Widget.Pick(ByVal Item As Long) As Long
    Return Item
End Function

Function Widget.Pick(ByVal Item As Single) As Long
    Return Value + CLng(Item)
End Function

Sub Widget.Touch()
    Count += 1
End Sub

Sub Widget.InspectInside()
    Count = Limit
    This.Count += 1 ' STATIC: Count
    This.Touch() ' STATIC: Touch
End Sub

Type Derived Extends Widget
    Extra As Long
End Type
Type Unrelated
    OtherValue As Long
End Type

Dim Shared As Long FactoryCalls
Dim Shared As Widget SharedWidget

Function MakePointer() As Widget Ptr
    FactoryCalls += 1
    Return @SharedWidget
End Function

Function MakeValue() As Widget
    FactoryCalls += 1
    Dim As Widget Result
    Return Result
End Function

#Define StaticCount(Instance) Instance.Count
#Define NestedCount(Instance) StaticCount(Instance)

Sub InspectStatic(ByRef Instance As Widget, ByVal InstancePointer As Widget Ptr, ByRef Child As Derived)
    Dim As Long Result
    Result = Instance.Count ' STATIC: Count
    Instance.Count = 3 ' STATIC: Count
    Result = InstancePointer->Count ' STATIC: Count
    Result = Instance.Limit ' STATIC: Limit
    Result = Child.Count ' STATIC: Count
    Result = Child.Limit ' STATIC: Limit
    Result = Instance.Tokens.TokenValue ' STATIC: TokenValue
    Result = Instance.Pick(CLng(1)) ' STATIC: Pick
    Result = InstancePointer->Pick(CLng(1)) ' STATIC: Pick
    Instance.Touch() ' STATIC: Touch
    Result = MakePointer()->Count ' STATIC: Count
    Result = MakeValue().Count ' STATIC: Count
    Result = MakePointer()->Pick(CLng(1)) ' STATIC: Pick
    Result = StaticCount(Instance) ' STATIC: StaticCount
    Result = NestedCount(Instance) ' STATIC: NestedCount
    With Instance
        Result = .Count ' STATIC: Count
    End With
    Result = Widget.Count
    Result = Widget.Limit
    Result = Widget.Pick(CLng(1))
    Widget.Touch()
    Result = Derived.Count
    Result = Widget.Tokens.TokenValue
    Result = Instance.Value
    Result = InstancePointer->Value
    Result = Instance.Pick(CSng(1))
    Result = InstancePointer->Pick(CSng(1))
End Sub

' end of static_instance.bas
