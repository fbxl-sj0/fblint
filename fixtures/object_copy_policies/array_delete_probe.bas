'' Project: fblint upstream rule qualification
'' File: array_delete_probe.bas
'' Purpose: Exercise FreeBASIC array deletion through exact and base pointer types.
'' Responsibilities: Supply positive and quiet semantic controls for FBL-PTR-046.
'' This file intentionally does NOT contain:
''     - runtime execution or assertions, because the positive cases are unsafe.
''     - custom allocation operators, which have separate ownership semantics.

Type ArrayBase Extends Object
    BaseValue As Integer
    Declare Virtual Destructor()
End Type

Virtual Destructor ArrayBase()
End Destructor

Type ArrayDerived Extends ArrayBase
    DerivedValues(0 To 3) As Integer
    Declare Destructor() Override
End Type

Destructor ArrayDerived()
End Destructor

Type ArraySameSizeDerived Extends ArrayBase
    Declare Destructor() Override
End Type

Destructor ArraySameSizeDerived()
End Destructor

Sub DeleteUnknownArray(ByVal Values As ArrayBase Ptr)
    '' No allocation reaches this procedure in the compiler model. A base
    '' parameter alone does not prove a mismatched dynamic element type.
    Delete[] Values
End Sub

Sub DirectDifferentStride()
    Dim Values As ArrayBase Ptr = New ArrayDerived[3]
    Delete[] Values
End Sub

Sub AssignedDifferentStride()
    Dim Values As ArrayBase Ptr
    Values = New ArrayDerived[2]
    Delete[] Values
End Sub

Sub SameStaticAndDynamicType()
    Dim Values As ArrayBase Ptr = New ArrayBase[3]
    Delete[] Values
End Sub

Sub ExactDerivedType()
    Dim Values As ArrayDerived Ptr = New ArrayDerived[3]
    Delete[] Values
End Sub

Sub SameStrideDerivedType()
    '' FreeBASIC lowers Delete[] using the static pointer stride. Equal-sized
    '' element layouts do not have the stride corruption present above.
    Dim Values As ArrayBase Ptr = New ArraySameSizeDerived[3]
    Delete[] Values
End Sub

Sub ScalarShapeMismatchOnly()
    '' FBL-PTR-032 owns scalar/array form mismatches. FBL-PTR-046 must not
    '' publish a second diagnosis for this allocation.
    Dim Value As ArrayBase Ptr = New ArrayDerived
    Delete[] Value
End Sub

Sub EscapedOwnership(ByVal Sink As Sub(ByVal As ArrayBase Ptr))
    Dim Values As ArrayBase Ptr = New ArrayDerived[3]
    Sink(Values)
    Delete[] Values
End Sub

Sub ReassignedBeforeDelete()
    Dim Values As ArrayBase Ptr = New ArrayDerived[3]
    Values = New ArrayBase[3]
    Delete[] Values
End Sub

Type ArrayNonVirtualBase
    Value As Integer
    Declare Destructor()
End Type

Destructor ArrayNonVirtualBase()
End Destructor

Type ArrayNonVirtualDerived Extends ArrayNonVirtualBase
    Declare Destructor()
End Type

Destructor ArrayNonVirtualDerived()
End Destructor

Sub SameStrideNonVirtualCleanup()
    '' A one-element allocation cannot have a stride failure. The derived
    '' cleanup is still lost because the static base destructor is non-virtual.
    Dim Values As ArrayNonVirtualBase Ptr = New ArrayNonVirtualDerived[1]
    Delete[] Values
End Sub

'' end of array_delete_probe.bas
