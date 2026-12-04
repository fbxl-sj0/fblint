' Project: fb-linter upstream audit
' File: boolean_grouping_probe.bas
' Purpose: Measure native mixed logical grouping without a parallel source parser.
' Responsibilities: Eager Boolean, comparisons, short-circuit and grouped controls.
' This file intentionally does NOT rewrite operators or change evaluation.
#Lang "fb"

Sub GroupingProbe(ByVal a As Boolean, ByVal b As Boolean, ByVal c As Boolean, ByVal d As Boolean, _
    ByVal x As Long, ByVal y As Long, ByVal z As Long)
    Dim As Boolean result_value
    result_value = a And b Or c ' GROUP: Or
    result_value = a Or b And c ' GROUP: Or
    result_value = a And b And c Or d ' GROUP: Or
    result_value = a AndAlso b OrElse c ' GROUP: OrElse
    result_value = a OrElse b AndAlso c ' GROUP: AndAlso
    result_value = x AndAlso y OrElse z ' GROUP: OrElse
    result_value = x = 1 And y = 2 Or z = 3 ' GROUP: Or
    result_value = x = 1 Or y = 2 And z = 3 ' GROUP: Or
    result_value = a And b OrElse c ' GROUP: OrElse
    result_value = a Or b AndAlso c ' GROUP: AndAlso
    result_value = (a And b) Or c
    result_value = a Or (b And c)
    result_value = (a OrElse b) AndAlso c
    result_value = a AndAlso (b OrElse c)
    result_value = x And y Or z
    result_value = a Or b Or c
End Sub

' end of boolean_grouping_probe.bas
