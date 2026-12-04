' Project: fb-linter object copy policies
' File: included_copy_swap.bas
' Purpose: Keep copy-first order across a source include boundary.
' Responsibilities: Supply a safe copy-and-swap assignment as a quiet control.
' This file intentionally does NOT execute the assignment or own storage.

#Lang "fb"

Type IncludeOwned
    Data As Integer Ptr
    Declare Constructor()
    Declare Constructor(ByRef Other As IncludeOwned)
    Declare Operator Let(ByRef Other As IncludeOwned)
End Type

Constructor IncludeOwned()
    This.Data = 0
End Constructor

Constructor IncludeOwned(ByRef Other As IncludeOwned)
    This.Data = Other.Data
End Constructor

' Included implementation fragments retain their own physical line numbers.
' The copy must therefore precede the swap in parser order, even when the
' swap is reported at an earlier line in a different file.
Operator IncludeOwned.Let(ByRef Other As IncludeOwned)
    Dim Replacement As IncludeOwned = Other
    #Include "copy_swap_fields.bi"
End Operator

' end of included_copy_swap.bas
