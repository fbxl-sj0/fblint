' Project: FBLint regression fixtures
' File: test_pylint_shadowing.bas
' Purpose:
'
'     Exercise compiler-resolved local and module-level name shadowing.
'
' Responsibilities:
'
'     - define a module-level variable that can be shadowed
'     - define local symbols with the same spelling in nested scopes
'
' This file intentionally does NOT contain:
'
'     - runtime behavior; only compiler binding facts matter
'
#lang "fb"

Dim Shared As Long shared_value

Namespace SharedData
    Dim As Long namespaced_value
End Namespace

Sub CheckShadowing()
    Dim As Long shared_value

    Scope
        Dim As Long shared_value ' EXPECT: FBL-DECL-022
        Scope
            Dim As Long shared_value ' EXPECT: FBL-DECL-022
        End Scope
    End Scope
End Sub

Sub CheckParameterShadow(ByVal shared_value As Long)
    Scope
        Dim As Long shared_value ' EXPECT: FBL-DECL-022
    End Scope
End Sub

Sub CheckNamespaceShadow()
    Dim As Long namespaced_value
End Sub

Sub CheckSiblingScopes()
    Scope
        Dim As Long sibling_value
    End Scope

    Scope
        Dim As Long sibling_value
    End Scope
End Sub

Sub CheckLaterProcedureLocal()
    Scope
        Dim As Long later_value
    End Scope

    Dim As Long later_value
End Sub

CheckShadowing()
CheckParameterShadow(0)
CheckNamespaceShadow()
CheckSiblingScopes()
CheckLaterProcedureLocal()

' end of test_pylint_shadowing.bas
