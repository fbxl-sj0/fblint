' Project: fb-linter declaration tests
' File: test_binding_scopes.bas
' Purpose: Review compiler-owned value/type bindings and local shadowing.
' Responsibilities: Exact scopes, declaration order, includes and quiet siblings.
' This file intentionally does NOT execute unsafe or undefined behavior.
#Lang "fb"

Type RecordValue
    Number As Long
End Type
Dim Shared RecordValue As RecordValue ' EXPECT: FBL-DECL-005@RecordValue
Type AliasValue As Long
Dim Shared AliasValue As AliasValue ' EXPECT: FBL-DECL-005@AliasValue
Enum EnumValue
    FirstNumber
End Enum

Namespace FirstArea
    Type AreaValue
        Number As Long
    End Type
    Dim AreaValue As AreaValue ' EXPECT: FBL-DECL-005@AreaValue
End Namespace
Namespace SecondArea
    Dim AreaValue As Long
End Namespace

Dim Shared SharedNumber As Long
Dim ModuleValue As Long
Scope
    Dim ModuleValue As Long
End Scope
Sub CheckLocalScopes(ByVal ParameterValue As Long)
    Dim RootValue As Long
    Scope
        Dim RootValue As Long ' EXPECT: FBL-DECL-022@RootValue
        Dim ParameterValue As Long ' EXPECT: FBL-DECL-022@ParameterValue
        Scope
            Dim RootValue As Long ' EXPECT: FBL-DECL-022@RootValue
        End Scope
    End Scope
    Scope
        Dim SiblingValue As Long
    End Scope
    Scope
        Dim SiblingValue As Long
    End Scope
    Scope
        Dim LaterValue As Long
    End Scope
    Dim LaterValue As Long
    Dim SharedNumber As Long
    Dim RecordValue As Long
End Sub

Sub AnotherProcedure()
    Dim RootValue As Long
    Scope
        Dim QuietValue As Long
    End Scope
End Sub

Declare Sub CheckFormalNames(ByVal PrototypeValue As Long)
Sub CheckFormalNames(ByVal ActualValue As Long)
    Scope
        Dim ActualValue As Long ' EXPECT: FBL-DECL-022@ActualValue
        Dim PrototypeValue As Long
    End Scope
End Sub

#Define DeclareLocal(binding) Dim binding As Long
Type MacroType
    Number As Long
End Type
DeclareLocal(MacroType) ' EXPECT: FBL-DECL-005@DeclareLocal
Sub CheckMacroScopes()
    DeclareLocal(MacroRoot)
    Scope
        DeclareLocal(MacroRoot) ' EXPECT: FBL-DECL-022@DeclareLocal
    End Scope
    Scope
        Dim MacroRoot As Long ' SUPPRESSED: FBL-DECL-022@MacroRoot; fblint: disable-line FBL-DECL-022
    End Scope
End Sub

Sub CheckLoopCounter()
    Dim LoopValue As Long
    For LoopValue As Long = 0 To 0 ' EXPECT: FBL-DECL-022@LoopValue
    Next LoopValue
End Sub

#If 0
Dim Shared RecordValue As Long
Sub InvalidInactive()
    Dim RootValue As Long
    Scope
        Dim RootValue As Long
    End Scope
End Sub
#EndIf

CheckLocalScopes(0)
AnotherProcedure()
CheckFormalNames(0)
CheckMacroScopes()
CheckLoopCounter()
' end of test_binding_scopes.bas
