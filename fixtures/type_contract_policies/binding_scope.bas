' Project: fb-linter whole-binding scope audit
' File: binding_scope.bas
' Purpose: Keep ordinary locals and remaining static/constant opportunities visible.
' Responsibilities: Native numeric behavior and independently marked declarations.
' This file intentionally does NOT infer a warning from successful execution.
#Lang "fb"

Const SharedNumber As Long = 7

Private Function OrdinaryValue() As Double
    Dim LocalNumber As Long = 7 ' BINDING: LocalNumber
    Return CDbl(LocalNumber) + CDbl(LocalNumber)
End Function

Private Function StaticValue() As Double
    Static SavedNumber As Long = 7 ' BINDING-OPEN: SavedNumber
    Return CDbl(SavedNumber) + CDbl(SavedNumber)
End Function

Private Function ConstantValue() As Double
    Return CDbl(SharedNumber) + CDbl(SharedNumber)
End Function

Assert(OrdinaryValue() = 14)
Assert(StaticValue() = 14)
Assert(StaticValue() = 14)
Assert(ConstantValue() = 14)
Print "BINDING_SCOPE_RUNTIME_PASS"

' end of binding_scope.bas
