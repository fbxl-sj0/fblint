''
'' Project: fb-linter dead-store qualification
'' File: dead_stores_probe.bas
'' Purpose: Exercise path-sensitive liveness of source local scalar stores.
'' Responsibilities: Cover overwrites, joins, loops, exits and escape barriers.
'' This file intentionally does NOT execute its diagnostic procedures.
''
#Lang "fb"

Private Function ProduceValue() As Integer
    Return 41
End Function

Private Sub ObserveValue(ByVal Value As Integer)
    If Value = 0 Then Exit Sub
End Sub

Private Sub ObserveReference(ByRef Value As Integer)
    If Value = 0 Then Exit Sub
End Sub

Private Sub OverwriteThenRead()
    Dim Value As Integer
    Value = 10 ' DEAD: Value
    Value = 20
    ObserveValue Value
End Sub

Private Sub BranchesOverwrite(ByVal ChooseLeft As Integer)
    Dim Value As Integer
    Value = 10 ' DEAD: Value
    If ChooseLeft Then
        Value = 20
    Else
        Value = 30
    End If
    ObserveValue Value
End Sub

Private Sub OneBranchReads(ByVal ChooseRead As Integer)
    Dim Value As Integer
    Value = 10
    If ChooseRead Then
        ObserveValue Value
    Else
        Value = 30
        ObserveValue Value
    End If
End Sub

Private Sub ExitOrOverwrite(ByVal LeaveNow As Integer)
    Dim Value As Integer
    Value = 10 ' DEAD: Value
    If LeaveNow Then Exit Sub
    Value = 20
    ObserveValue Value
End Sub

Private Sub LoopCarriesValue(ByVal Count As Integer)
    Dim Value As Integer
    Value = 10
    Do While Count > 0
        ObserveValue Value
        Value = Count
        Count -= 1
    Loop
End Sub

Private Sub LoopOverwritesFirst(ByVal LeaveNow As Integer)
    Dim Value As Integer
    Value = 10 ' DEAD: Value
    Do
        Value = 20
        If LeaveNow Then Exit Do
    Loop
    ObserveValue Value
End Sub

Private Sub FinalStore()
    Dim Value As Integer
    Value = 10 ' DEAD: Value
End Sub

Private Sub EffectfulRightSide()
    Dim Value As Integer
    Value = ProduceValue() ' DEAD: Value
    Value = 20
    ObserveValue Value
End Sub

Private Sub DeadReadWrite()
    Dim Value As Integer
    Value = 10
    Value += 1 ' DEAD: Value
End Sub

Private Sub SelfCopyStaysSeparate()
    Dim Value As Integer
    Value = 10
    Value = Value
    ObserveValue Value
End Sub

Private Sub EscapedReference()
    Dim Value As Integer
    Value = 10
    ObserveReference Value
    Value = 20
End Sub

Private Sub PointerStore()
    Dim First As Integer
    Dim Second As Integer
    Dim Value As Integer Ptr
    Value = @First ' DEAD: Value
    Value = @Second
    If Value <> 0 Then ObserveValue *Value
End Sub

Private Sub ManagedValueStaysOutside()
    Dim Value As String
    Value = "first"
    Value = "second"
    If Len(Value) = 0 Then Exit Sub
End Sub

Private Sub InitializerOverwritten()
    Dim Value As Integer = 10 ' DEAD: Value
    Value = 20
    ObserveValue Value
End Sub

Private Sub UnreachableStoreStaysQuiet()
    Dim Value As Integer = 20
    GoTo ValueReady
    Value = 10
ValueReady:
    ObserveValue Value
End Sub

'' end of dead_stores_probe.bas
