' Project: fb-linter regression tests
' File: test_destructor_interfaces.bas
' Purpose: Cover accepted polymorphic destruction interfaces.
' Responsibilities: Source access, implicit members, virtual slots and cleanup.
' This file intentionally does NOT assume C++ implicit-virtual semantics.

#Lang "fb"
Dim Shared As Long PlainBaseDeletes, PlainChildDeletes, SafeBaseDeletes, SafeChildDeletes
Type PublicPlain Extends Object ' EXPECT: FBL-DTOR-001
    Declare Virtual Sub Visit()
    Declare Destructor()
End Type
Sub PublicPlain.Visit()
End Sub
Destructor PublicPlain()
    PlainBaseDeletes += 1
End Destructor
Type MissingCleanup Extends Object ' EXPECT: FBL-DTOR-001
    Declare Virtual Sub Visit()
End Type
Sub MissingCleanup.Visit()
End Sub
Type PlainDescendant Extends PublicPlain ' EXPECT: FBL-DTOR-001
    Declare Destructor()
End Type
Destructor PlainDescendant()
    PlainChildDeletes += 1
End Destructor
Type PublicVirtual Extends Object
    Declare Virtual Sub Visit()
    Declare Virtual Destructor()
End Type
Sub PublicVirtual.Visit()
End Sub
Destructor PublicVirtual()
    SafeBaseDeletes += 1
End Destructor
Type SafeDescendant Extends PublicVirtual
    Declare Virtual Destructor() Override
End Type
Destructor SafeDescendant()
    SafeChildDeletes += 1
End Destructor
Type SlotOnlyDescendant Extends PublicVirtual ' EXPECT: FBL-DTOR-001
    Declare Destructor() Override
End Type
Destructor SlotOnlyDescendant()
End Destructor
Type ImplicitDescendant Extends PublicVirtual ' EXPECT: FBL-DTOR-001
End Type
Type ProtectedPlain Extends Object
    Declare Virtual Sub Visit()
    Protected:
    Declare Destructor()
End Type
Sub ProtectedPlain.Visit()
End Sub
Destructor ProtectedPlain()
End Destructor
Type ProtectedVirtual Extends Object ' EXPECT: FBL-DTOR-001
    Declare Virtual Sub Visit()
    Protected:
    Declare Virtual Destructor()
End Type
Sub ProtectedVirtual.Visit()
End Sub
Destructor ProtectedVirtual()
End Destructor
Type PrivateCleanup Extends Object ' EXPECT: FBL-DTOR-001
    Declare Virtual Sub Visit()
    Private:
    Declare Destructor()
End Type
Sub PrivateCleanup.Visit()
End Sub
Destructor PrivateCleanup()
End Destructor
Type HousekeepingOnly Extends Object
    Value As Long
End Type
Type NotPolymorphic
    Value As Long
    Declare Destructor()
End Type
Destructor NotPolymorphic()
End Destructor

Dim PlainPointer As PublicPlain Ptr = New PlainDescendant
If PlainPointer = 0 Then End 1
Delete PlainPointer
Dim SafePointer As PublicVirtual Ptr = New SafeDescendant
If SafePointer = 0 Then End 1
Delete SafePointer
If PlainBaseDeletes <> 1 OrElse PlainChildDeletes <> 0 OrElse _
   SafeBaseDeletes <> 1 OrElse SafeChildDeletes <> 1 Then End 1
Print "plain-derived="; PlainChildDeletes; ":virtual-derived="; SafeChildDeletes

' end of test_destructor_interfaces.bas
