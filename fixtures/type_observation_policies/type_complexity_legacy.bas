' Project: fb-linter legacy type ownership
' File: type_complexity_legacy.bas
' Purpose: Keep omitted and suffixed array types separate from a preceding AS type.
' Responsibilities: Valid deprecated-dialect declaration groups.
' This file intentionally does NOT execute callback storage.
#lang "deprecated"
dim callback_limit as sub(byval a0 as long, byval a1 as long, byval a2 as long, byval a3 as long, byval a4 as long, byval a5 as long, byval a6 as long, byval a7 as long, byval a8 as long, byval a9 as long), implicit_array(0 to 1)
dim second_callback as sub(byval a0 as long, byval a1 as long, byval a2 as long, byval a3 as long, byval a4 as long, byval a5 as long, byval a6 as long, byval a7 as long, byval a8 as long, byval a9 as long), suffixed_array%(0 to 1)
dim as sub(byval a0 as long, byval a1 as long, byval a2 as long, byval a3 as long, byval a4 as long, byval a5 as long, byval a6 as long, byval a7 as long, byval a8 as long, byval a9 as long) common_array(0 to 1), common_scalar
' end of type_complexity_legacy.bas
