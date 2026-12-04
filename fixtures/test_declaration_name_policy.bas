' Project: fb-linter declaration naming regression
' File: test_declaration_name_policy.bas
' Purpose: Exercise original type, procedure and formal naming independently.
' Responsibilities: Prototypes, bodies, overrides, overloads and macro origins.
' This file intentionally does NOT impose these conventions on default profiles.
#Lang "fb"

Type bad_record
    value As Integer
End Type
Type GoodRecord
    value As Integer
End Type
Union bad_union
    value As Integer
End Union
Type _PrivateRecord As GoodRecord
Enum bad_enum
    enum_value
End Enum

Declare Sub BadProcedure(ByVal PrototypeCase As Integer)
Sub badprocedure(ByVal definition_case As Integer)
End Sub
Sub good_procedure(ByRef BadArgument As Integer, ArrayCase() As Integer)
End Sub
Declare Sub overloaded Overload(ByVal FirstCase As Integer)
Declare Sub overloaded Overload(ByVal second_case As Double)
Sub overloaded(ByVal first_case As Integer)
End Sub
Sub overloaded(ByVal SecondCase As Double)
End Sub

Type BaseRecord Extends Object
    value As Integer
    Declare Virtual Sub InheritedCase(ByVal BaseArgument As Integer)
End Type
Type ChildRecord Extends BaseRecord
    Declare Sub InheritedCase(ByVal OverrideArgument As Integer) Override
    Declare Sub OwnCase(ByVal OwnArgument As Integer)
End Type
Sub BaseRecord.InheritedCase(ByVal base_argument As Integer)
End Sub
Sub ChildRecord.InheritedCase(ByVal override_argument As Integer)
End Sub
Sub ChildRecord.OwnCase(ByVal own_argument As Integer)
End Sub

#Define MAKE_TYPE Type macro_record : value As Integer : End Type
#Define MAKE_PROC Sub MacroProcedure(ByVal MacroArgument As Integer) : End Sub
MAKE_TYPE
MAKE_PROC
#Macro MAKE_NAMED_PROC(proc_name, arg_name)
Sub proc_name(ByVal arg_name As Integer)
End Sub
#EndMacro
MAKE_NAMED_PROC(GeneratedProcedure, GeneratedArgument)

#Define MAKE_REPEATED_PROTO Declare Sub repeated_macro()
#Define MAKE_REPEATED_BODY Sub Repeated_Macro() : End Sub
MAKE_REPEATED_PROTO
MAKE_REPEATED_BODY

' end of test_declaration_name_policy.bas
