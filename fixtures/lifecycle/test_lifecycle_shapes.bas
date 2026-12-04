' Project: fb-linter regression fixtures
' File: test_lifecycle_shapes.bas
' Purpose: Cover nested expression branches and generated lifecycle bodies.
' Responsibilities: IIF guards, continuation lines and suppression anchors.
' This file intentionally does NOT require source spelling to recognize calls.

#Lang "fb"
Dim Shared As Long ShapesValue
Type ShapesBase Extends Object
    Declare Virtual Function Value() As Long
    Declare Function ConditionalValue(ByVal Enabled As Boolean) As Long
End Type
Function ShapesBase.Value() As Long
    Return 10
End Function
Function ShapesBase.ConditionalValue(ByVal Enabled As Boolean) As Long
    Return IIf(Enabled, This.Value(), 0)
End Function
Type IifQuietPhase Extends ShapesBase
    Declare Constructor()
End Type
Constructor IifQuietPhase()
    ShapesValue = This.ConditionalValue(False)
End Constructor
Type IifActivePhase Extends ShapesBase
    Declare Constructor()
End Type
Constructor IifActivePhase() ' EXPECT: FBL-LIFE-001
    ShapesValue = This.ConditionalValue(True)
End Constructor
Type ContinuedPhase Extends ShapesBase
    Declare Constructor(ByVal FirstValue As Long, ByVal SecondValue As Long)
End Type
Constructor ContinuedPhase( _
    ByVal FirstValue As Long, ByVal SecondValue As Long) ' EXPECT-PREVIOUS: FBL-LIFE-001
    ShapesValue = This.Value() + FirstValue + SecondValue
End Constructor
#Macro DefineGeneratedPhase()
    Type GeneratedPhase Extends ShapesBase
        Declare Constructor()
    End Type
    Constructor GeneratedPhase()
        ShapesValue = This.Value()
    End Constructor
#EndMacro
DefineGeneratedPhase() ' EXPECT: FBL-LIFE-001

Type SuppressedPhase Extends ShapesBase
    Declare Constructor()
End Type
' The active-type call is deliberate in this diagnostic fixture.
Constructor SuppressedPhase() ' fblint: disable-line FBL-LIFE-001 -- SUPPRESSED: FBL-LIFE-001
    ShapesValue = This.Value()
End Constructor
' end of test_lifecycle_shapes.bas
