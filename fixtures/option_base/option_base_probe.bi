' Project: fb-linter option-default audit
' File: option_base_probe.bi
' Purpose: Verify included Option Base source and actual array defaults.
' Responsibilities: An accepted directive and a native lower-bound control.
' This file intentionally does NOT infer an indexing defect or rewrite arrays.
#Ifndef OPTION_BASE_PROBE_BI
#Define OPTION_BASE_PROBE_BI
Option Base 1 ' EXPECT-BASE:Option
Dim IncludedValues(3) As Long
If LBound(IncludedValues) <> 1 Then End 101
Option Base 0
#EndIf
' end of option_base_probe.bi
