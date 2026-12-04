' Project: fb-linter regression fixtures
' File: test_lifecycle_runtime.bas
' Purpose: Observe active virtual dispatch during construction and destruction.
' Responsibilities: Safe base/derived values and executable runtime proof.
' This file intentionally does NOT execute a null abstract virtual slot.

#Lang "fb"
Dim Shared As Long BaseConstruction, ChildConstruction, BaseDestruction, ChildDestruction
Type RuntimeBase Extends Object
    Declare Constructor()
    Declare Virtual Destructor()
    Declare Virtual Function Value() As Long
    Declare Sub Capture(ByRef Destination As Long)
End Type
Type RuntimeChild Extends RuntimeBase
    Declare Constructor()
    Declare Virtual Destructor() Override
    Declare Virtual Function Value() As Long Override
End Type
Constructor RuntimeBase() ' EXPECT: FBL-LIFE-001
    This.Capture(BaseConstruction)
End Constructor
Destructor RuntimeBase() ' EXPECT: FBL-LIFE-001
    This.Capture(BaseDestruction)
End Destructor
Function RuntimeBase.Value() As Long
    Return 10
End Function
Sub RuntimeBase.Capture(ByRef Destination As Long)
    Destination = This.Value()
End Sub
Constructor RuntimeChild() ' EXPECT: FBL-LIFE-001
    ChildConstruction = This.Value()
End Constructor
Destructor RuntimeChild() ' EXPECT: FBL-LIFE-001
    ChildDestruction = This.Value()
End Destructor
Function RuntimeChild.Value() As Long
    Return 20
End Function
Scope
    Dim Observed As RuntimeChild
    If Observed.Value() <> 20 Then End 1
End Scope
If BaseConstruction <> 10 OrElse ChildConstruction <> 20 OrElse _
   BaseDestruction <> 10 OrElse ChildDestruction <> 20 Then End 1
Print "construction="; BaseConstruction; ":"; ChildConstruction
Print "destruction="; BaseDestruction; ":"; ChildDestruction
' end of test_lifecycle_runtime.bas
