' Project: fb-linter legacy keyword controls
' File: legacy_qb_calls.bas
' Purpose: Preserve QB forward calls and verify declared-call argument behavior.
' Responsibilities: A native compatibility control and quiet obsolete-CALL advice.
' This file intentionally does NOT recommend rewriting either invocation.
#Lang "qb"
Declare Sub ChangeValue(Value As Integer)
Dim Item As Integer
Dim Shared ForwardCount As Integer
Call ChangeValue(Item)
If Item <> 1 Then End 1
ChangeValue(Item)
If Item <> 2 Then End 2
' Both declared forms update their ByRef argument. CALL also permits this
' undeclared forward call, which a bare identifier does not create.
Call ForwardExample()
If ForwardCount <> 1 Then End 3
End 0
Sub ChangeValue(Value As Integer)
    Value = Value + 1
End Sub
Sub ForwardExample()
    ForwardCount = ForwardCount + 1
End Sub
' end of legacy_qb_calls.bas
