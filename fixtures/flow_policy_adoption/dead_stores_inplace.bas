' Project: fb-linter dead-store regression fixtures
' File: dead_stores_inplace.bas
' Purpose: Distinguish in-place writes from the earlier values they read.
' Responsibilities: Binary, unary, cast, macro and live-result controls across backends.
' This file intentionally does NOT run its diagnostic procedures.

Private Sub DeadMultiply()
    Dim Value As Long = 7
    Value = Value * 2 ' DEAD: Value
End Sub

Private Sub LiveMultiply()
    Dim Value As Long = 7
    Value = Value * 2
    Print Value
End Sub

Private Sub DeadAdd()
    Dim Value As Long = 7
    Value = Value + 3 ' DEAD: Value
End Sub

Private Sub LiveAdd()
    Dim Value As Long = 7
    Value = Value + 3
    Print Value
End Sub

Private Sub DeadNegate()
    Dim Value As Long = 7
    Value = -Value ' DEAD: Value
End Sub

Private Sub LiveNegate()
    Dim Value As Long = 7
    Value = -Value
    Print Value
End Sub

Private Sub DeadNot()
    Dim Value As Long = 7
    Value = Not Value ' DEAD: Value
End Sub

Private Sub LiveNot()
    Dim Value As Long = 7
    Value = Not Value
    Print Value
End Sub

Private Sub DeadCast()
    Dim Value As Long = 7
    Value = CUInt(Value) + 3 ' DEAD: Value
End Sub

Private Sub LiveCast()
    Dim Value As Long = 7
    Value = CUInt(Value) + 3
    Print Value
End Sub

#Define CopyValue(Value) Value = 1

Private Sub MacroWritesStayExcluded()
    Dim Value As Long
    CopyValue(Value)
    Value = 2
    Print Value
End Sub

' end of dead_stores_inplace.bas
