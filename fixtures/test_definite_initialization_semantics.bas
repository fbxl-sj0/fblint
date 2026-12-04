' Project: fb-linter regression fixtures
' File: test_definite_initialization_semantics.bas
' Purpose: Exercise compiler-proven reads of explicit Any local storage.
' Responsibilities: Cover access roles, paths, joins, loops and scalar types.
' This file intentionally does NOT execute its deliberately uninitialized code.
#Lang "fb"

Sub ConsumeInteger(ByVal Value As Integer)
End Sub

Sub ConsumeSingle(ByVal Value As Single)
End Sub

Sub ConsumePointer(ByVal Value As Integer Ptr)
End Sub

Sub ObserveReference(ByRef Value As Integer)
    If Value = 0 Then Exit Sub
End Sub

Sub InitializeReference(ByRef Value As Integer)
    Value = 1
End Sub

Function BinaryRead() As Integer
    Dim Value As Integer = Any
    Return Value + 1 ' EXPECT: FBL-INIT-001@Value
End Function

Sub BranchRead()
    Dim Value As Integer = Any
    If Value Then ConsumeInteger 1 ' EXPECT: FBL-INIT-001@Value
End Sub

Sub IndexRead()
    Dim Values(0 To 3) As Integer
    Dim Index As Integer = Any
    ConsumeInteger Values(Index) ' EXPECT: FBL-INIT-001@Index
End Sub

Sub AssignmentRead()
    Dim Value As Integer = Any
    Dim Destination As Integer
    Destination = Value ' EXPECT: FBL-INIT-001@Value
    ConsumeInteger Destination
End Sub

Sub CompoundRead()
    Dim Value As Integer = Any
    Value += 1 ' EXPECT: FBL-INIT-001@Value
End Sub

Sub NewArrayRead()
    Dim Count As Integer = Any
    Dim Values As Integer Ptr = New Integer[Count] ' EXPECT: FBL-INIT-001@Count
    Delete[] Values
End Sub

Function ReturnRead() As Integer
    Dim Value As Integer = Any
    Return Value ' EXPECT: FBL-INIT-001@Value
End Function

Sub PathJoin(ByVal SelectValue As Integer)
    Dim Value As Integer = Any
    If SelectValue Then Value = 1
    ConsumeInteger Value ' EXPECT: FBL-INIT-001@Value
End Sub

Sub LoopMayNotWrite(ByVal EnterLoop As Integer)
    Dim Value As Integer = Any
    While EnterLoop
        Value = 1
        Exit While
    Wend
    ConsumeInteger Value ' EXPECT: FBL-INIT-001@Value
End Sub

Sub GoToJoin(ByVal SelectValue As Integer)
    Dim Value As Integer = Any
    If SelectValue Then GoTo Initialized
    GoTo Joined
Initialized:
    Value = 1
Joined:
    ConsumeInteger Value ' EXPECT: FBL-INIT-001@Value
End Sub

Sub SelectJoin(ByVal Selector As Integer)
    Dim Value As Integer = Any
    Select Case Selector
    Case 1
        Value = 1
    Case 2
        Value = 2
    End Select
    ConsumeInteger Value ' EXPECT: FBL-INIT-001@Value
End Sub

Sub ConditionalValue(ByVal Selector As Integer)
    Dim Value As Integer = Any
    ConsumeInteger IIf(Selector, Value, 0) ' EXPECT: FBL-INIT-001@Value
End Sub

Sub LazyCondition(ByVal Selector As Integer)
    Dim Value As Integer = Any
    If Selector AndAlso Value Then ConsumeInteger 1 ' EXPECT: FBL-INIT-001@Value
End Sub

Sub FloatingRead()
    Dim Value As Single = Any
    ConsumeSingle Value ' EXPECT: FBL-INIT-001@Value
End Sub

Sub PointerRead()
    Dim Value As Integer Ptr = Any
    ConsumePointer Value ' EXPECT: FBL-INIT-001@Value
End Sub

Sub ReadBeforeEscape()
    Dim Value As Integer = Any
    ConsumeInteger Value ' EXPECT: FBL-INIT-001@Value
    ObserveReference Value
End Sub

Sub RepeatedRead()
    Dim Value As Integer = Any
    ConsumeInteger Value ' EXPECT: FBL-INIT-001@Value
    ConsumeInteger Value ' EXPECT: FBL-INIT-001@Value
End Sub

Sub DefaultInitialized()
    Dim Value As Integer
    ConsumeInteger Value
End Sub

Sub DirectWrite()
    Dim Value As Integer = Any
    Value = 1
    ConsumeInteger Value
End Sub

Sub ConstantDeadBranch()
    Dim Value As Integer = Any
    If 0 Then ConsumeInteger Value
End Sub

Sub ConstantDeadIIfArm()
    Dim Value As Integer = Any
    ConsumeInteger IIf(0, Value, 1)
End Sub

Sub FullJoin(ByVal SelectValue As Integer)
    Dim Value As Integer = Any
    If SelectValue Then
        Value = 1
    Else
        Value = 2
    End If
    ConsumeInteger Value
End Sub

Sub TerminatedAlternative(ByVal SelectValue As Integer)
    Dim Value As Integer = Any
    If SelectValue Then
        Value = 1
    Else
        Exit Sub
    End If
    ConsumeInteger Value
End Sub

Sub ForCounterWrite()
    Dim Counter As Integer = Any
    For Counter = 0 To 1
    Next Counter
    ConsumeInteger Counter
End Sub

Sub AddressOnly()
    Dim Value As Integer = Any
    Dim Address As Integer Ptr = @Value
    ConsumePointer Address
End Sub

Sub ByRefOnly()
    Dim Value As Integer = Any
    ObserveReference Value
End Sub

Sub InitializingByRef()
    Dim Value As Integer = Any
    InitializeReference Value
    ConsumeInteger Value
End Sub

Function UnevaluatedSize() As Integer
    Dim Value As Integer = Any
    Return SizeOf(Value)
End Function

Function DefaultFunctionResult() As Integer
End Function

' end of test_definite_initialization_semantics.bas
