' Project: fb-linter parent delegation acceptance
' File: delegation_boundaries.bas
' Purpose: Cover full forwarding contracts and meaningful wrapper boundaries.
' Responsibilities: Multiple formals, virtual selection and managed copies.
' This file intentionally does NOT remove wrappers or execute user code.

Type SmallValue
    Value As Long
End Type
Type ManagedValue
    Text As String
    Declare Destructor()
End Type
Destructor ManagedValue()
End Destructor

Type Root Extends Object
    Declare Virtual Function VirtualValue(ByVal Amount As Long) As Long
    Declare Function Pair(ByVal First As Long, ByVal Second As Long) As Long
    Declare Function Small(ByVal Item As SmallValue) As Long
    Declare Function Managed(ByVal Item As ManagedValue) As Long
    Declare Function StringValue(ByVal Text As String) As Long
End Type
Function Root.VirtualValue(ByVal Amount As Long) As Long
    Return Amount
End Function
Function Root.Pair(ByVal First As Long, ByVal Second As Long) As Long
    Return First + Second
End Function
Function Root.Small(ByVal Item As SmallValue) As Long
    Return Item.Value
End Function
Function Root.Managed(ByVal Item As ManagedValue) As Long
    Return Len(Item.Text)
End Function
Function Root.StringValue(ByVal Text As String) As Long
    Return Len(Text)
End Function

Type Child Extends Root
    Declare Function VirtualValue(ByVal Amount As Long) As Long Override
    Declare Function Pair(ByVal First As Long, ByVal Second As Long) As Long
    Declare Function Small(ByVal Item As SmallValue) As Long
    Declare Function Managed(ByVal Item As ManagedValue) As Long
    Declare Function StringValue(ByVal Text As String) As Long
End Type
Function Child.VirtualValue(ByVal Amount As Long) As Long ' DELEGATE: VirtualValue
    Return Base.VirtualValue(Amount)
End Function
Function Child.Pair(ByVal First As Long, ByVal Second As Long) As Long ' DELEGATE: Pair
    Return Base.Pair(First, Second)
End Function
Function Child.Small(ByVal Item As SmallValue) As Long ' DELEGATE: Small
    Return Base.Small(Item)
End Function
Function Child.Managed(ByVal Item As ManagedValue) As Long
    Return Base.Managed(Item)
End Function
Function Child.StringValue(ByVal Text As String) As Long
    Return Base.StringValue(Text)
End Function

Type Changed Extends Root
    Other As Root Ptr
    Declare Function VirtualValue(ByVal Amount As Long) As Long Override
    Declare Function Pair(ByVal First As Long, ByVal Second As Long) As Long
    Declare Function Small(ByVal Item As SmallValue) As Long
End Type
Function Changed.VirtualValue(ByVal Amount As Long) As Long
    Return This.VirtualValue(Amount)
End Function
Function Changed.Pair(ByVal First As Long, ByVal Second As Long) As Long
    Return Base.Pair(Second, First)
End Function
Function Changed.Small(ByVal Item As SmallValue) As Long
    Return Other->Small(Item)
End Function

Type Discarding Extends Root
    Declare Function Pair(ByVal First As Long, ByVal Second As Long) As Long
End Type
Function Discarding.Pair(ByVal First As Long, ByVal Second As Long) As Long
    Base.Pair(First, Second)
End Function

Type ModeRoot
    Value As Long
    Declare Function ReadValue(ByRef Amount As Long) As Long
End Type
Function ModeRoot.ReadValue(ByRef Amount As Long) As Long
    Amount += 1
    Return Amount
End Function
Type ModeChild Extends ModeRoot
    Declare Function ReadValue(ByVal Amount As Long) As Long
End Type
Function ModeChild.ReadValue(ByVal Amount As Long) As Long
    Return Base.ReadValue(Amount)
End Function

Type AccessRoot
    Value As Long
    Declare Function ReadValue(ByVal Amount As Long) As Long
End Type
Function AccessRoot.ReadValue(ByVal Amount As Long) As Long
    Return Amount
End Function
Type AccessChild Extends AccessRoot
    Private:
    Declare Function ReadValue(ByVal Amount As Long) As Long
End Type
Function AccessChild.ReadValue(ByVal Amount As Long) As Long
    Return Base.ReadValue(Amount)
End Function

Type ResultChild Extends AccessRoot
    Declare Function ReadValue(ByVal Amount As Long) As LongInt
End Type
Function ResultChild.ReadValue(ByVal Amount As Long) As LongInt
    Return Base.ReadValue(Amount)
End Function

Type ExtraWork Extends Root
    Declare Function Pair(ByVal First As Long, ByVal Second As Long) As Long
End Type
Function ExtraWork.Pair(ByVal First As Long, ByVal Second As Long) As Long
    Dim As Long Unused
    Return Base.Pair(First, Second)
End Function

Type PropertyRoot
    Value As Long
    Declare Property Item() As Long
End Type
Property PropertyRoot.Item() As Long
    Return 7
End Property
Type PropertyChild Extends PropertyRoot
    Declare Property Item() As Long
End Type
Property PropertyChild.Item() As Long
    Return Base.Item
End Property

Type LookupParent Extends Root
    Declare Function Pair(ByVal First As Long, ByVal Second As Long) As Long
End Type
Function LookupParent.Pair(ByVal First As Long, ByVal Second As Long) As Long
    Return First - Second
End Function
Type LookupChild Extends LookupParent
    Declare Function Pair(ByVal First As Long, ByVal Second As Long) As Long
End Type
Function LookupChild.Pair(ByVal First As Long, ByVal Second As Long) As Long
    Return CPtr(Root Ptr, @This)->Pair(First, Second)
End Function

Type EmptyParent Extends Root
    Extra As Long
End Type
Type InheritedChild Extends EmptyParent
    Declare Function Pair(ByVal First As Long, ByVal Second As Long) As Long
End Type
Function InheritedChild.Pair(ByVal First As Long, ByVal Second As Long) As Long ' DELEGATE: Pair
    Return Base.Pair(First, Second)
End Function

Type ParentCastChild Extends LookupParent
    Declare Function Pair(ByVal First As Long, ByVal Second As Long) As Long
End Type
Function ParentCastChild.Pair(ByVal First As Long, ByVal Second As Long) As Long ' DELEGATE: Pair
    Return CPtr(LookupParent Ptr, @This)->Pair(First, Second)
End Function

' end of delegation_boundaries.bas
