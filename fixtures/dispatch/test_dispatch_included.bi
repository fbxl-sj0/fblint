' Project: fb-linter regression tests
' File: test_dispatch_included.bi
' Purpose: Exercise compiler-owned virtual facts from an included header.
' Responsibilities: Include identity and local suppression for all three checks.
' This file intentionally does NOT contain executable module entry code.

#Pragma Once
Type HeaderGrand Extends Object
    Declare Virtual Function Tick() As Long
    Declare Virtual Function Other() As Long
    Declare Virtual Destructor()
End Type
Function HeaderGrand.Tick() As Long
    Return 10
End Function
Function HeaderGrand.Other() As Long
    Return 1
End Function
Destructor HeaderGrand()
End Destructor
Type HeaderParent Extends HeaderGrand
    Declare Virtual Function Tick() As Long Override
    Declare Virtual Destructor() Override
End Type
Function HeaderParent.Tick() As Long
    Return 20
End Function
Destructor HeaderParent()
End Destructor
Type HeaderLeaf Extends HeaderParent
    Declare Function Tick() As Long Override
    ' Deliberate diagnostic control, not a recommended interface.
    ' fblint: disable-next-line FBL-METH-005
    Declare Function Othe() As Long ' SUPPRESSED: FBL-METH-005
    Declare Virtual Destructor() Override
End Type
' fblint: disable-next-line FBL-METH-004
Function HeaderLeaf.Tick() As Long ' SUPPRESSED: FBL-METH-004
    Return Base.Base.Tick()
End Function
Function HeaderLeaf.Othe() As Long
    Return 1
End Function
Destructor HeaderLeaf()
End Destructor
' fblint: disable-next-line FBL-DTOR-001
Type HeaderUnsafe Extends Object ' SUPPRESSED: FBL-DTOR-001
    Declare Virtual Sub Visit()
End Type
Sub HeaderUnsafe.Visit()
End Sub
' end of test_dispatch_included.bi
