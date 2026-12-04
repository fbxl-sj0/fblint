' Project: fb-linter regression fixtures
' File: test_lifecycle_identity.bas
' Purpose: Distinguish the active object from independent storage and pointers.
' Responsibilities: Stable aliases, parameters, recursion and safe controls.
' This file intentionally does NOT execute out-of-bounds pointer expressions.

#Lang "fb"
Dim Shared As Long CapturedValue
Type ValuePhase Extends Object
    Declare Virtual Function Value() As Long
    Declare Sub CaptureOther(ByRef Target As ValuePhase)
End Type
Dim Shared As ValuePhase OtherInstance
Declare Sub CaptureReference(ByRef Target As ValuePhase)
Declare Sub CapturePointer(ByVal Target As ValuePhase Ptr)
Declare Sub CaptureRebound(ByVal Target As ValuePhase Ptr)
Declare Sub CaptureCopy(ByVal Target As ValuePhase)
Declare Sub CaptureRecursive(ByRef Target As ValuePhase, ByVal Depth As Long)
Declare Sub RebindPointer(ByRef Target As ValuePhase Ptr)
Function ValuePhase.Value() As Long
    Return 10
End Function
Sub ValuePhase.CaptureOther(ByRef Target As ValuePhase)
    CapturedValue = Target.Value()
End Sub
Sub CaptureReference(ByRef Target As ValuePhase)
    Var ByRef AliasObject = Target
    CapturedValue = AliasObject.Value()
End Sub
Sub CapturePointer(ByVal Target As ValuePhase Ptr)
    CapturedValue = Target->Value()
End Sub
Sub CaptureRebound(ByVal Target As ValuePhase Ptr)
    Target = @OtherInstance
    CapturedValue = Target->Value()
End Sub
Sub RebindPointer(ByRef Target As ValuePhase Ptr)
    Target = @OtherInstance
End Sub
Sub CaptureCopy(ByVal Target As ValuePhase)
    CapturedValue = Target.Value()
End Sub
Sub CaptureRecursive(ByRef Target As ValuePhase, ByVal Depth As Long)
    If Depth > 0 Then
        CaptureRecursive(Target, Depth - 1)
    Else
        CapturedValue = Target.Value()
    End If
End Sub

Type ReferencePhase Extends ValuePhase
    Declare Constructor()
End Type
Constructor ReferencePhase() ' EXPECT: FBL-LIFE-001
    CaptureReference(This)
End Constructor
Type PointerPhase Extends ValuePhase
    Declare Constructor()
End Type
Constructor PointerPhase() ' EXPECT: FBL-LIFE-001
    CapturePointer(@This)
End Constructor
Type AliasPhase Extends ValuePhase
    Declare Constructor()
End Type
Constructor AliasPhase() ' EXPECT: FBL-LIFE-001
    Var ByRef AliasObject = This
    CapturedValue = AliasObject.Value()
End Constructor
Type LocalPointerPhase Extends ValuePhase
    Declare Constructor()
End Type
Constructor LocalPointerPhase() ' EXPECT: FBL-LIFE-001
    Dim AliasPointer As ValuePhase Ptr = @This
    CapturedValue = AliasPointer->Value()
End Constructor
Type ReboundPhase Extends ValuePhase
    Declare Constructor()
End Type
Constructor ReboundPhase()
    CaptureRebound(@This)
End Constructor
Type CopyPhase Extends ValuePhase
    Declare Constructor()
End Type
Constructor CopyPhase()
    CaptureCopy(This)
End Constructor
Type EscapedPointerPhase Extends ValuePhase
    Declare Constructor()
End Type
Constructor EscapedPointerPhase()
    Dim AliasPointer As ValuePhase Ptr = @This
    RebindPointer(ByVal @AliasPointer)
    CapturedValue = AliasPointer->Value()
End Constructor
Type OtherPhase Extends ValuePhase
    MemberObject As ValuePhase
    Declare Constructor()
End Type
Constructor OtherPhase()
    CapturedValue = MemberObject.Value()
    CapturedValue = OtherInstance.Value()
End Constructor
Type DirectPhase Extends ValuePhase
    Declare Constructor()
End Type
Constructor DirectPhase()
    CapturedValue = Base.Value()
End Constructor
Type NeighbourPhase Extends ValuePhase
    Declare Constructor()
End Type
Constructor NeighbourPhase()
    CapturedValue = CPtr(ValuePhase Ptr, @This)[1].Value()
End Constructor
Type RecursivePhase Extends ValuePhase
    Declare Constructor()
End Type
Constructor RecursivePhase() ' EXPECT: FBL-LIFE-001
    CaptureRecursive(This, 2)
End Constructor
Type OtherReceiverPhase Extends ValuePhase
    Declare Constructor()
End Type
Constructor OtherReceiverPhase() ' EXPECT: FBL-LIFE-001
    OtherInstance.CaptureOther(This)
End Constructor
Type ReusedSlotPhase Extends ValuePhase
    Declare Constructor()
    Declare Function Value() As Long
End Type
Constructor ReusedSlotPhase()
    CaptureReference(This)
End Constructor
Function ReusedSlotPhase.Value() As Long
    Return 99
End Function
' end of test_lifecycle_identity.bas
