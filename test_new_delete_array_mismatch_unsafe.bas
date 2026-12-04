''
'' Project: fb-linter regression tests
'' -----------------------------------
''
'' File: test_new_delete_array_mismatch_unsafe.bas
''
'' Purpose:
''
''     Verify that compiler-bound direct New/Delete array-shape mismatches
''     are reported.
''
'' Responsibilities:
''
''     - cover New[] released by scalar Delete
''     - cover scalar New released by Delete[]
''
'' This file intentionally does NOT contain:
''
''     - pointer aliases or intervening pointer uses
''     - placement New or overloaded allocation operators
''

#lang "fb"

Type AllocationShapeProbe
    Value As Integer
    Declare Destructor()
End Type

Destructor AllocationShapeProbe()
    This.Value = 0
End Destructor

Sub DeleteArrayWithScalarDelete()
    Dim As AllocationShapeProbe DestructorEvidence
    Dim As AllocationShapeProbe Ptr ArrayValue = New AllocationShapeProbe[2]
    Delete ArrayValue ' EXPECT: FBL-PTR-032
End Sub

Sub DeleteScalarWithArrayDelete()
    Dim As AllocationShapeProbe DestructorEvidence
    Dim As AllocationShapeProbe Ptr ScalarValue = New AllocationShapeProbe
    Delete[] ScalarValue ' EXPECT: FBL-PTR-032
End Sub

'' end of test_new_delete_array_mismatch_unsafe.bas
