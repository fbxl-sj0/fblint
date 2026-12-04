' Project: fb-linter configured API fixtures
' File: test_denied_api.bas
' Purpose: Exercise qualified forbidden uses with independent negative controls.
' Responsibilities: Selection, field ownership, macros, constructions and sites.
' This file intentionally does NOT infer API identity from fixture markers.
#Lang "fb"
#Include Once "denied_api.bi"
Namespace Policy
    Type Packet Extends Object
        Unsafe As Integer
        Safe As Integer
        Values(0 To 1) As Integer
        Declare Sub Touch(ByVal Value As Integer)
        Declare Property Risk() As Integer
        Declare Property Risk(ByVal Value As Integer)
    End Type
    Type Child Extends Packet
    End Type
    Type PacketAlias As Packet
    Type Box
        Value As Integer
        Declare Constructor(ByVal Initial As Integer = 1)
    End Type
    Constructor Box(ByVal Initial As Integer)
        Value = Initial
    End Constructor
    Declare Function Leak Overload(ByVal Value As Integer) As Integer
    Declare Function Leak Overload(ByRef Value As String) As Integer
    Declare Sub NeverCalled()
    Sub NeverCalled()
    End Sub
    Sub Packet.Touch(ByVal Value As Integer)
        Unsafe = Value ' EXPECT-FIELD:Unsafe
    End Sub
    Property Packet.Risk() As Integer
        Return Unsafe ' EXPECT-FIELD:Unsafe
    End Property
    Property Packet.Risk(ByVal Value As Integer)
        Unsafe = Value ' EXPECT-FIELD:Unsafe
    End Property
    Function Leak(ByVal Value As Integer) As Integer
        Return Value
    End Function
    Function Leak(ByRef Value As String) As Integer
        Return Len(Value)
    End Function
End Namespace
Namespace Separate
    Type Packet
        Unsafe As Integer
    End Type
    Function Leak(ByVal Value As Integer) As Integer
        Return Value
    End Function
    Function GlobalLeak(ByVal Value As Integer) As Integer
        Return Value
    End Function
End Namespace
Function GlobalLeak(ByVal Value As Integer) As Integer
    Return Value
End Function
#Define GetUnsafe(Instance) Instance.Unsafe
#Define NestedUnsafe(Instance) GetUnsafe(Instance)
#Define TwoUnsafe(Instance) (GetUnsafe(Instance) + GetUnsafe(Instance))
#Define InvokeLeak(Value) Policy.Leak(Value)
#Define ConstructBox(Name) Dim Name As Policy.Box
Dim As Policy.Packet Item ' EXPECT-METHOD:Item
Dim As Policy.Child Derived
Dim As Policy.PacketAlias Other ' EXPECT-METHOD:Other
Dim As Policy.Packet Ptr Address = @Item
Dim As Separate.Packet Unrelated
Dim As Integer Result
Result = Item.Unsafe ' EXPECT-FIELD:Unsafe
Item.Unsafe = 2 ' EXPECT-FIELD:Unsafe
Result = Address->Unsafe ' EXPECT-FIELD:Unsafe
Result = Derived.Unsafe ' EXPECT-FIELD:Unsafe
Result = Other.Unsafe ' EXPECT-FIELD:Unsafe
With Item
    .Unsafe = 3 ' EXPECT-FIELD:Unsafe
End With
Dim As Integer Ptr FieldAddress = @Item.Unsafe ' EXPECT-FIELD:Unsafe
Result = Item.Values(0) ' EXPECT-FIELD:Values
Result = GetUnsafe(Item) ' EXPECT-FIELD:GetUnsafe
Result = NestedUnsafe(Item) ' EXPECT-FIELD:NestedUnsafe
Result = TwoUnsafe(Item) ' EXPECT-FIELD:TwoUnsafe
Item.Touch(Result) ' EXPECT-METHOD:Touch
Result = Item.Risk ' EXPECT-METHOD:Risk
Item.Risk = Result ' EXPECT-METHOD:Risk
Result = Policy.Leak(Result) ' EXPECT-METHOD:Leak
Dim As String TextValue = "test"
Result = Policy.Leak(TextValue) ' EXPECT-METHOD:Leak
Dim As Function(ByVal As Integer) As Integer ProcedureAddress = @Policy.Leak ' EXPECT-METHOD:Leak
Result = ProcedureAddress(Result)
Result = InvokeLeak(Result) ' EXPECT-METHOD:InvokeLeak
Result = GlobalLeak(Result) ' EXPECT-METHOD:GlobalLeak
Result = Separate.GlobalLeak(Result)
Dim As Policy.Box FirstBox ' EXPECT-METHOD:FirstBox
ConstructBox(ExpandedBox) ' EXPECT-METHOD:ConstructBox
Dim As String Annotation = "💡" : Result = Item.Unsafe ' EXPECT-FIELD:Unsafe
Result = Item.Safe
Result = Unrelated.Unsafe
Result = Separate.Leak(Result)
Dim As Policy.HeaderPacket HeaderItem
Result = Policy.HeaderRead(HeaderItem) ' EXPECT-METHOD:HeaderRead
Scope
    Dim As Integer Leak = 2
    Result = Leak
End Scope
' FB-LINTER: DISABLE-NEXT-LINE FBL-API-021
Result = Item.Unsafe ' EXPECT-FIELD-SUPPRESSED:Unsafe
' FB-LINTER: DISABLE-NEXT-LINE FBL-API-022
Result = Policy.Leak(Result) ' EXPECT-METHOD-SUPPRESSED:Leak
#If 0
Result = Item.Unsafe
Result = Policy.Leak(Result)
#EndIf
#Line 2300 "virtual-forbidden-api.bas"
Result = Item.Unsafe ' EXPECT-FIELD:Unsafe
Result = Policy.Leak(Result) ' EXPECT-METHOD:Leak
Dim As Policy.Box RemappedBox ' EXPECT-METHOD:RemappedBox
' end of test_denied_api.bas
