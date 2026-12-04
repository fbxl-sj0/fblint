'' Project: fb-linter dangling-handle completion qualification
'' File: dangling_handle_physical.bas
'' Purpose: Prove root and included-file attribution for aggregate escapes.
'' Responsibilities: Shared fixture contract and root-source escape.
'' This file intentionally does NOT exercise control-flow refusal boundaries.

#Lang "fb"

Type PhysicalHandle
    DataPointer As Long Ptr
End Type

Dim Shared PhysicalGlobal As PhysicalHandle

#Include Once "dangling_handle_include.bi"

Sub RootAggregateEscape()
    Dim LocalValue As Long
    Dim LocalHandle As PhysicalHandle
    LocalHandle.DataPointer = @LocalValue
    PhysicalGlobal = LocalHandle '' EXPECT: FBL-PTR-011
End Sub

RootAggregateEscape()
IncludedAggregateEscape()

'' end of dangling_handle_physical.bas
