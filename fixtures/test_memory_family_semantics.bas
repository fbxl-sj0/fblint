' Project: fb-linter regression tests
' File: test_memory_family_semantics.bas
' Purpose: Exercise compiler-selected storage and destruction families.
' Responsibilities: Stable owners, mismatches and escape/reassignment controls.
' This file intentionally does NOT run unsafe allocation/release combinations.
#lang "fb"
Type ManagedItem
    text As String
    Declare Destructor()
End Type
Destructor ManagedItem()
End Destructor
Sub NewPassedToRawFree()
    Dim p As ManagedItem Ptr = New ManagedItem
    Deallocate(p) ' EXPECT: FBL-PTR-010 FBL-PTR-022
End Sub
Sub RawPassedToDelete()
    Dim p As ManagedItem Ptr = Allocate(SizeOf(ManagedItem))
    Delete p ' EXPECT: FBL-PTR-022
End Sub
Sub VectorPassedToScalarDelete()
    Dim p As ManagedItem Ptr = New ManagedItem[3]
    Delete p ' EXPECT: FBL-PTR-032
End Sub
Sub ScalarPassedToVectorDelete()
    Dim p As ManagedItem Ptr = New ManagedItem
    Delete[] p ' EXPECT: FBL-PTR-032
End Sub
Sub SafeFamilies()
    Dim p As ManagedItem Ptr = New ManagedItem
    Delete p
    Dim vector As ManagedItem Ptr = New ManagedItem[3]
    Delete[] vector
    Dim bytes As UByte Ptr = Allocate(16)
    Deallocate(bytes)
End Sub
Sub DestroyedBeforeRawRelease()
    Dim p As ManagedItem Ptr = New ManagedItem
    p->Destructor()
    Deallocate(p) ' EXPECT: FBL-PTR-022
End Sub
Declare Sub Escape(ByVal p As Any Ptr)
Sub EscapedOwner()
    Dim p As ManagedItem Ptr = New ManagedItem[3]
    Escape(p)
    Delete p
End Sub
Sub ReassignedOwner(ByVal replacement As ManagedItem Ptr)
    Dim p As ManagedItem Ptr = New ManagedItem[3]
    p = replacement
    Delete p
End Sub
Sub ShadowedOwner()
    Dim p As ManagedItem Ptr = New ManagedItem[3]
    Scope
        Dim p As ManagedItem Ptr = New ManagedItem
        Delete p
    End Scope
    Delete[] p
End Sub
Sub ReadBeforeMismatchedRelease()
    Dim p As ManagedItem Ptr = New ManagedItem[3]
    Print p->text
    Delete p ' EXPECT: FBL-PTR-032
End Sub
Sub PlacementWithExplicitDestruction(ByVal address As Any Ptr)
    Dim p As ManagedItem Ptr = New(address) ManagedItem
    p->Destructor()
End Sub
Sub OpaqueOwner()
    Dim p As ManagedItem Ptr = New ManagedItem[3]
    Asm
        nop
    End Asm
    Delete p
End Sub
Namespace UserCode
    Sub Deallocate(ByVal p As Any Ptr)
    End Sub
    Sub Observe()
        Dim p As ManagedItem Ptr = New ManagedItem
        Deallocate(p)
    End Sub
End Namespace
#If 0
Dim ignored As ManagedItem Ptr = New ManagedItem[3]
Delete ignored
#EndIf
' end of test_memory_family_semantics.bas
