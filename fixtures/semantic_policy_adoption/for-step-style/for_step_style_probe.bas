' Project: fb-linter upstream audit
' File: for_step_style_probe.bas
' Purpose: Exercise independent numeric FOR-step style conventions.
' Responsibilities: Explicitness, selected values and physical/macro source sites.
' This file intentionally does NOT rewrite loops or execute their iterations.
#Lang "fb"

Const unit_value As Integer = 1
Dim dynamic_value As Integer = 1
Declare Function GetUnit() As Integer

For direct_index As Integer = 0 To 2 Step 1 ' UNIT: Step
Next
For named_index As Integer = 0 To 2 Step unit_value ' UNIT: Step
Next
For computed_index As Integer = 0 To 2 Step (2 - 1) ' UNIT: Step
Next
For single_index As Single = 0 To 2 Step 1.0 ' UNIT: Step
Next
For double_index As Double = 0 To 2 Step CDbl(1) ' UNIT: Step
Next
For missing_index As Integer = 0 To 2 ' OMIT: For
Next
For continued_index As Integer = _
    0 To _
    2 Step _
    (unit_value) ' UNIT-PREVIOUS: Step
Next
For continued_missing As Integer = _
    0 To _
    2 ' OMIT-HEADER: For
Next
For other_index As Integer = 0 To 2 Step 2
Next
For variable_index As Integer = 0 To 2 Step dynamic_value
Next
For effect_index As Integer = 0 To 2 Step GetUnit()
Next

#Define UNIT_CLAUSE Step 1
For macro_step As Integer = 0 To 2 UNIT_CLAUSE ' UNIT: UNIT_CLAUSE
Next
#Macro WholeLoop(loop_name)
    For loop_name As Integer = 0 To 2 Step 1
    Next
#EndMacro
WholeLoop(generated_index) ' UNIT: WholeLoop
#Macro MissingLoop(loop_name)
    For loop_name As Integer = 0 To 2
    Next
#EndMacro
MissingLoop(generated_missing) ' OMIT: MissingLoop

Enum CounterValues
    CounterFirst = 0
    CounterLast = 2
End Enum
For enum_index As CounterValues = CounterFirst To CounterLast Step 1 ' UNIT: Step
Next
For enum_missing As CounterValues = CounterFirst To CounterLast ' OMIT: For
Next

Dim array_data(0 To 2) As Integer
For pointer_index As Integer Ptr = @array_data(0) To @array_data(2) Step 1 ' UNIT: Step
Next
For pointer_missing As Integer Ptr = @array_data(0) To @array_data(2) ' OMIT: For
Next

Function GetUnit() As Integer
    Return 1
End Function

' end of for_step_style_probe.bas
