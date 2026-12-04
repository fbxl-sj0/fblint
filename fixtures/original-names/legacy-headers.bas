' Project: fb-linter naming regression fixtures
' File: legacy-headers.bas
' Purpose: Prevent pairs formed by mixing different headers of one routine.
' Responsibilities: Native original owners and independently merged prototypes.
' This file intentionally does NOT interpret canonical aliases as signature groups.
#lang "deprecated"

Declare Sub MergeNames(ByVal _first As Integer, ByVal distant As Integer)
Declare Sub MergeNames(ByVal nearby As Integer, ByVal first As Integer)
Sub MergeNames(ByVal incoming As Integer, ByVal outgoing As Integer)
End Sub

#define EMIT_LEFT Declare Sub ExpandedMerge(ByVal _entry As Integer, ByVal farValue As Integer)
#define EMIT_RIGHT Declare Sub ExpandedMerge(ByVal closeValue As Integer, ByVal entry As Integer)
EMIT_LEFT
EMIT_RIGHT
Sub ExpandedMerge(ByVal firstValue As Integer, ByVal secondValue As Integer)
End Sub

' end of legacy-headers.bas
