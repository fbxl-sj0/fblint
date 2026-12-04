' Project: fb-linter upstream audit
' File: inferred_const_probe.bas
' Purpose: Exercise actual constant declarations independently of physical lines.
' Responsibilities: Typing choices, statement groups, members and macro origins.
' This file intentionally does NOT infer storage declarations from fixture names.
#Lang "fb"

Const direct_value = 1 ' INFER: direct_value
Const first_value = 1, second_value = 2 ' INFER: first_value,second_value
Const typed_value As Integer = 1
Const As Integer prefix_first = 1, prefix_second = 2
Const suffixed_value% = 1
Const continued_value = _
    1 ' INFER-PREVIOUS: continued_value
Const colon_first = 1 : Const colon_second = 2 ' INFER: colon_first,colon_second
Const text_value = "As Integer, fake = 3" ' INFER: text_value
Const repeated_value = 1 ' INFER: repeated_value
Const repeated_value = 1 ' INFER: repeated_value

Namespace Container
    Const scoped_value = 1 ' INFER: scoped_value
End Namespace
Type RecordValues
    value As Integer
    Const member_value = 1 ' INFER: member_value
    Const typed_member As Integer = 2
End Type

Sub Example()
    Const local_value = 1 ' INFER: local_value
End Sub
#Define CONST_NAME expanded_value
Const CONST_NAME = 1 ' INFER: CONST_NAME
#Macro DefineConstants()
    Const macro_first = 1, macro_second = 2
#EndMacro
DefineConstants() ' MACRO-INFER: DefineConstants

' end of inferred_const_probe.bas
