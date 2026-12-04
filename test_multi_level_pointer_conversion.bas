' Project: fb-linter regression tests
' -----------------------------------
'
' File: test_multi_level_pointer_conversion.bas
'
' Purpose:
'
'     Verify compiler-confirmed Any-pointer assignments that change pointer
'     indirection depth, plus safe and unsupported source shapes.
'
' Responsibilities:
'
'     - cover lossy and widening Any-pointer assignments
'     - preserve same-depth conversions and explicit casts
'
' This file intentionally does NOT contain:
'
'     - pointer dereferences or memory ownership tests
'
#lang "fb"

Sub TestMultiLevelPointerConversions()
    Dim As Any Ptr anySingle
    Dim As Any Ptr Ptr anyDouble
    Dim As Integer Ptr typedSingle
    Dim As Integer Ptr Ptr typedDouble
    Dim As Integer Ptr Ptr Ptr typedTriple
    Dim As Integer Ptr Ptr Ptr Ptr Ptr Ptr Ptr Ptr typedEight

    anySingle = typedDouble ' EXPECT: FBL-PTR-026
    ' FB-LINTER: DISABLE-NEXT-LINE FBL-ASSIGN-001 REASON: test reverse pointer conversion, not a value swap.
    typedDouble = anySingle ' EXPECT: FBL-PTR-026
    anyDouble = typedTriple ' EXPECT: FBL-PTR-026
    ' FB-LINTER: DISABLE-NEXT-LINE FBL-ASSIGN-001 REASON: test reverse pointer conversion, not a value swap.
    typedTriple = anyDouble ' EXPECT: FBL-PTR-026
    anySingle = typedEight ' EXPECT: FBL-PTR-026
    ' FB-LINTER: DISABLE-NEXT-LINE FBL-ASSIGN-001 REASON: test reverse pointer conversion, not a value swap.
    typedEight = anySingle ' EXPECT: FBL-PTR-026

    anySingle = typedSingle
    ' FB-LINTER: DISABLE-NEXT-LINE FBL-ASSIGN-001 REASON: test reverse same-depth conversion, not a value swap.
    typedSingle = anySingle
    anyDouble = typedDouble
    ' FB-LINTER: DISABLE-NEXT-LINE FBL-ASSIGN-001 REASON: test reverse same-depth conversion, not a value swap.
    typedDouble = anyDouble
    typedSingle = CPtr(Integer Ptr, anyDouble)
End Sub

TestMultiLevelPointerConversions()
End

' end of test_multi_level_pointer_conversion.bas
