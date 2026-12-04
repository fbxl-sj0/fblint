' Project: fb-linter local item ordering qualification
' File: test_late_items.bas
' Purpose: Distinguish local items from ordinary storage and branch prefixes.
' Responsibilities: Exact scopes, item kinds and macro-context boundaries.
' This file intentionally does NOT move declarations or execute the subjects.
#lang "fb"
Print "module source is not a procedure block"
Type ModuleRecord
    value As Long
End Type
Sub Subject(ByVal condition As Long)
    Const leading = 1
    Type LeadingAlias As Long
    Dim storage As Long
    Const late = 2 ' LATE: Const
    Type LocalRecord ' LATE: Type
        value As Long
    End Type
    Union LocalUnion ' LATE: Union
        value As Long
        alternate As Single
    End Union
    Enum LocalEnum ' LATE: Enum
        enum_value = 1
    End Enum
    If condition Then
        Const branch_first = 3
        Print branch_first
        Const branch_late = 4 ' LATE: Const
    ElseIf condition = 2 Then
        Const elseif_first = 5
    Else
        Const other_first = 6
    End If
    Select Case condition
    Case 1
        Print 1
        Const case_late = 7 ' LATE: Const
    Case Else
        Const case_first = 8
    End Select
    Scope
        Const scope_first = 9
        Print scope_first
        Const scope_late = 10 ' LATE: Const
    End Scope
    #macro MacroItem()
        Const generated = 11
    #endmacro
    MacroItem()
    Const after_generated = 12
End Sub
Sub LeadingGeneratedItem()
    #macro LeadingItem()
        Const generated_first = 1
    #endmacro
    LeadingItem()
    Print 1
    Const after_statement = 2 ' LATE: Const
End Sub
Sub StorageAfterStatements()
    Print 1
    Dim local_storage As Long
    Static retained_storage As Long
End Sub
#macro WholeProcedure()
    Sub GeneratedProcedure()
        Print 1
        Const generated_late = 1
    End Sub
#endmacro
WholeProcedure() ' LATE: WholeProcedure
' end of test_late_items.bas
