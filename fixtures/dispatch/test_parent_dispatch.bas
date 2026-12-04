' Project: fb-linter regression tests
' File: test_parent_dispatch.bas
' Purpose: Distinguish skipped overrides from deliberate parent dispatch.
' Responsibilities: Ancestry, aliases, other receivers and real return values.
' This file intentionally does NOT require textual Base-count recognition.

#Lang "fb"
Namespace DispatchFirst
    Type Ancestor Extends Object
        Declare Virtual Function Value() As Long
        Declare Function PlainValue() As Long
    End Type
    Function Ancestor.Value() As Long
        Return 10
    End Function
    Function Ancestor.PlainValue() As Long
        Return 5
    End Function
    Type Parent Extends Ancestor
        Declare Virtual Function Value() As Long Override
    End Type
    Function Parent.Value() As Long
        Return 20
    End Function
    Type Child Extends Parent
        OtherValue As Ancestor
        Declare Function Value() As Long Override
        Declare Function CorrectParent() As Long
        Declare Function NonvirtualCall() As Long
        Declare Function OtherReceiver(ByRef Item As Ancestor) As Long
        Declare Function MemberReceiver() As Long
        Declare Function AliasReceiver() As Long
    End Type
    Function Child.Value() As Long ' EXPECT: FBL-METH-004
        Return Base.Base.Value()
    End Function
    Function Child.CorrectParent() As Long
        Return Base.Value()
    End Function
    Function Child.NonvirtualCall() As Long
        Return Base.Base.PlainValue()
    End Function
    Function Child.OtherReceiver(ByRef Item As Ancestor) As Long
        Return Item.Value()
    End Function
    Function Child.MemberReceiver() As Long
        Return This.OtherValue.Value()
    End Function
    Function Child.AliasReceiver() As Long
        Dim ByRef SelfValue As Child = This
        ' A pointer cast retains virtual dispatch; it is not BASE qualification.
        Return CPtr(Ancestor Ptr, @SelfValue)->Value()
    End Function
End Namespace

Namespace DispatchSecond
    Type Ancestor Extends Object
        Declare Virtual Function Value() As Long
    End Type
    Function Ancestor.Value() As Long
        Return 30
    End Function
    Type Parent Extends Ancestor
    End Type
    Type Child Extends Parent
        Declare Function Value() As Long Override
    End Type
    Function Child.Value() As Long
        ' No intermediate override exists to bypass.
        Return Base.Base.Value()
    End Function
End Namespace

Type NonvirtualMiddle Extends DispatchFirst.Ancestor
    Declare Function Value() As Long Override
End Type
Function NonvirtualMiddle.Value() As Long
    Return 40
End Function
Type DeepChild Extends NonvirtualMiddle
    Declare Function DeliberateCall() As Long
End Type
Function DeepChild.DeliberateCall() As Long ' EXPECT: FBL-METH-004
    ' The middle slot is reused even though this override is not VIRTUAL.
    Return Base.Base.Value()
End Function

Type EmptyLayer Extends DispatchFirst.Parent
End Type
Type DeepLeaf Extends EmptyLayer
    Declare Function Value() As Long Override
End Type
Function DeepLeaf.Value() As Long ' EXPECT: FBL-METH-004
    Return Base.Base.Base.Value()
End Function

Dim ValueSource As DispatchFirst.Child
Dim As Long Skipped = ValueSource.Value(), Correct = ValueSource.CorrectParent()
If Skipped <> 10 OrElse Correct <> 20 OrElse ValueSource.AliasReceiver() <> 10 Then End 1
Dim OtherSource As DispatchSecond.Child
If OtherSource.Value() <> 30 Then End 1
Print "skipped="; Skipped; ":parent="; Correct

' end of test_parent_dispatch.bas
