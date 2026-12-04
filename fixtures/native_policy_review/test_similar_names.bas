' Project: native similar-name qualification
' File: test_similar_names.bas
' Purpose: Separate accepted bindings from prototypes, fields and closed scopes.
' Responsibilities: Independent exact sites for source-order name comparisons.
' This file intentionally does NOT rename symbols or depend on fixture filenames.
#lang "fb"
Dim Shared global_exp As Integer, global_eap As Integer
Declare Sub FormalPairs(ByVal prototype_left As Integer, ByVal prototype_right As Integer)

Sub FormalPairs(ByVal checked_exp As Integer, ByVal checked_eap As Integer) ' SIM: checked_eap
    Dim checked_exq As Integer ' SIM: checked_exq
    ' The preceding reported name is not retained by the original visitor.
    Dim checked_erq As Integer
    Dim _checked_exr As Integer
    Dim lhs_value As Integer, rhs_value As Integer
    Dim parsed_value As Integer, parser_value As Integer
    Dim axis_x As Integer, axis_y As Integer
    Dim number1 As Integer, number2 As Integer
    Dim abc As Integer, abd As Integer
End Sub

Sub NativeScopes()
    Dim anchorvalue As Integer
    Scope
        Dim anchorvaluq As Integer ' SIM: anchorvaluq
        Scope
            Dim anchorvalur As Integer ' SIM: anchorvalur
        End Scope
    End Scope
    Scope
        Dim sibling_alpha As Integer
    End Scope
    Scope
        Dim sibling_alphb As Integer
    End Scope
    Scope
        Dim anchorvalue As Integer
        Dim anchorvalus As Integer ' SIM: anchorvalus
    End Scope
    Dim anchorvalut As Integer ' SIM: anchorvalut
    Dim total_array() As Integer
    Dim total_arraz() As Integer ' SIM: total_arraz
    ReDim total_arraz(2)
    ReDim total_arraz(4)
End Sub

#define GeneratedName Dim checked_exa As Integer
Sub MacroNames()
    Dim checked_exp As Integer
    GeneratedName
    Dim checked_exb As Integer ' SIM: checked_exb
End Sub

Type Holder
    payload As String
    field_exp As Integer
    field_eap As Integer
    Declare Sub CompareNames(ByVal prototype_left As Integer, ByVal prototype_right As Integer)
End Type
Sub Holder.CompareNames(ByVal MixedExp As Integer, ByVal MixedExq As Integer) ' SIM: MixedExq
    Dim MixedExr As Integer ' SIM: MixedExr
    Dim instance_slot As Holder
End Sub
' end of test_similar_names.bas
