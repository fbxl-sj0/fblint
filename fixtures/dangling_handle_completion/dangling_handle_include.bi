'' Project: fb-linter dangling-handle completion qualification
'' File: dangling_handle_include.bi
'' Purpose: Prove physical attribution for an aggregate escape in an include.
'' Responsibilities: Included-file pointer-field initialization and aggregate copy.
'' This file intentionally does NOT declare the shared aggregate contract.

Sub IncludedAggregateEscape()
    Dim LocalValue As Long
    Dim LocalHandle As PhysicalHandle
    LocalHandle.DataPointer = @LocalValue
    PhysicalGlobal = LocalHandle '' EXPECT: FBL-PTR-011
End Sub

'' end of dangling_handle_include.bi
