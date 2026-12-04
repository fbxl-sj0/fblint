' Project: fb-linter upstream audit
' File: declarations_legacy.bas
' Purpose: Measure accepted declaration families without source approximations.
' Responsibilities: Implicit storage, grouped statements and explicit field lists.
' This file intentionally does NOT equate initializer commas with declarations.
#Lang "fblite"

Dim implicit_scalar ' TYPE: implicit_scalar
Dim implicit_array(0 To 2, 0 To 3) ' TYPE: implicit_array
Static implicit_static ' TYPE: implicit_static
Common implicit_common ' TYPE: implicit_common
Extern implicit_external ' TYPE: implicit_external
Dim typed_suffix%
Dim typed_as As Integer
Dim mixed_untyped, mixed_typed As Integer ' TYPE: mixed_untyped; GROUP: Dim
Dim continued_first, _
    continued_second As Integer ' TYPE-PREVIOUS: continued_first; GROUP-PREVIOUS: Dim
Dim colon_untyped : Dim colon_typed As Integer ' TYPE: colon_untyped
ReDim dynamic_first(0 To 2), dynamic_second(0 To 3) ' TYPE: dynamic_first,dynamic_second; GROUP: ReDim
Type PairValues
    As Integer first_field, second_field ' GROUP: As
    Dim As Integer third_field, fourth_field ' GROUP: Dim
    single_field As Integer
End Type

' end of declarations_legacy.bas
