' Project: fb-linter type-hint qualification
' File: type_hints.bas
' Purpose: Exercise suffix declarations and references with real native grammar.
' Responsibilities: Storage, constants, parameters, functions and macros.
' This file intentionally does NOT replace legacy ABI types or call external APIs.
#Lang "fblite"

Dim integer_value%, long_value&, single_value!, double_value#, string_value$
Static static_value%
Common common_value%
Extern external_value%
Const constant_value% = 3
ReDim created_array%(0 To 2)

Declare Function result_value%(ByVal prototype_value%)
Function result_value%(ByVal parameter_value%)
    result_value% = parameter_value% + constant_value%
End Function

integer_value% = result_value%(constant_value%)
long_value& = integer_value%
single_value! = long_value&
double_value# = single_value!
string_value$ = "not_a_hint$"
Print Left$(string_value$, 2)
created_array%(0) = static_value% + common_value%

#Define GeneratedHint integer_value%
#Define OrdinaryName integer_value
integer_value = GeneratedHint + OrdinaryName
#Macro DeclareAndUse()
    Dim macro_value%
    macro_value% = integer_value%
#EndMacro
DeclareAndUse()

' end of type_hints.bas
