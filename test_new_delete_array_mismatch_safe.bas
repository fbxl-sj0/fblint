''
'' Project: fb-linter regression tests
'' -----------------------------------
''
'' File: test_new_delete_array_mismatch_safe.bas
''
'' Purpose:
''
''     Keep matching New/Delete shapes and nontrivial pointer histories outside
''     the allocation-shape diagnostic.
''
'' Responsibilities:
''
''     - cover matching scalar and array deallocation
''     - cover an array allocation overwritten before scalar deallocation
''     - keep trivial-type mismatches quiet
''
'' This file intentionally does NOT contain:
''
''     - direct New/Delete mismatches
''     - pointer field or indexed deallocation targets
''

#lang "fb"

Type AllocationShapeProbe
    Value As Integer
    Declare Destructor()
End Type

Destructor AllocationShapeProbe()
    This.Value = 0
End Destructor

Sub MatchingAllocationFamilies()
    Dim As AllocationShapeProbe DestructorEvidence
    Dim As AllocationShapeProbe Ptr ArrayValue = New AllocationShapeProbe[2]
    Delete[] ArrayValue

    Dim As AllocationShapeProbe Ptr ScalarValue = New AllocationShapeProbe
    Delete ScalarValue
End Sub

Sub ReassignedAllocationIsNotCompared()
    Dim As AllocationShapeProbe DestructorEvidence
    Dim As AllocationShapeProbe Ptr Value = New AllocationShapeProbe[2]
    Value = New AllocationShapeProbe
    Delete Value
End Sub

Sub TrivialElementMismatchStaysQuiet()
    Dim As Integer Ptr TrivialArray = New Integer[2]
    Delete TrivialArray
End Sub

'' end of test_new_delete_array_mismatch_safe.bas
