'' Project: fb-linter dangling-handle completion qualification
'' File: dangling_handle_budget.bas
'' Purpose: Exercise atomic refusal for missing facts and state-budget exhaustion.
'' Responsibilities: One aggregate-only borrowed-pointer escape.
'' This file intentionally does NOT contain a direct lifetime-extending field write.

#Lang "fb"

Type BudgetHandle
    DataPointer As Long Ptr
End Type

Dim Shared BudgetGlobal As BudgetHandle

Sub BudgetAggregateEscape()
    Dim LocalValue As Long
    Dim LocalHandle As BudgetHandle
    LocalHandle.DataPointer = @LocalValue
    BudgetGlobal = LocalHandle '' EXPECT: FBL-PTR-011
End Sub

BudgetAggregateEscape()

'' end of dangling_handle_budget.bas
