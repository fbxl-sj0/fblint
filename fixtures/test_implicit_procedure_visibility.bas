' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_implicit_procedure_visibility.bas
'
' Purpose:
'
'     Exercise the compiler-backed, opt-in explicit-procedure-visibility rule.
'
' Responsibilities:
'
'     - report unqualified module and namespace routine definitions
'     - report named aggregates and TYPE members with implicit public access
'     - preserve explicit visibility, exports, and Function return assignments
'     - skip QB, inactive code and compiler-less cases in the test runner
'
' This file intentionally does NOT contain:
'
'     - project-wide visibility analysis
'     - production application behavior
'
#lang "fb"

' FB-LINTER: DISABLE-NEXT-LINE FBL-METH-001 REASON: empty body keeps this visibility fixture focused.
Sub DefaultSub() ' EXPECT: FBL-DECL-019
End Sub

Function DefaultFunction() As Integer ' EXPECT: FBL-DECL-019
    Function = 1 ' This is a return assignment, not a procedure header.
End Function

' FB-LINTER: DISABLE-NEXT-LINE FBL-METH-001 REASON: empty body keeps this visibility fixture focused.
Private Sub ExplicitPrivate()
End Sub

Public Function ExplicitPublic() As Integer
    Return 2
End Function

' FB-LINTER: DISABLE-NEXT-LINE FBL-METH-001 REASON: empty body keeps this visibility fixture focused.
Sub ExportedSub() Export
End Sub

Type VisibilityType ' EXPECT: FBL-DECL-019
    Value As Integer
    Declare Function Method() As Integer ' EXPECT: FBL-DECL-019
End Type

Function VisibilityType.Method() As Integer
    Return This.Value
End Function

Namespace VisibilityNamespace
    ' FB-LINTER: DISABLE-NEXT-LINE FBL-METH-001 REASON: empty body keeps this visibility fixture focused.
    Sub DefaultNamespaceSub() ' EXPECT: FBL-DECL-019
    End Sub

    ' FB-LINTER: DISABLE-NEXT-LINE FBL-METH-001 REASON: empty body keeps this visibility fixture focused.
    Public Sub ExplicitNamespaceSub()
    End Sub
End Namespace

' FB-LINTER: DISABLE-NEXT-LINE FBL-METH-001 REASON: empty body keeps this visibility fixture focused.
Sub InlineProcedure(): End Sub ' EXPECT: FBL-DECL-019

#macro HiddenProcedureText()
Sub ProcedureFromMacroBody()
End Sub
#endmacro

#if 0
Sub DisabledProcedure()
End Sub
#endif

' end of test_implicit_procedure_visibility.bas
