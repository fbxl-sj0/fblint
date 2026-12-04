''
'' Project: fb-linter member-initialization qualification
'' File: member_init_probe.bas
'' Purpose: Exercise strict constructor initialization of explicit Any fields.
'' Responsibilities: Cover normal paths, branches, exits, overloads, pointers
'' and conservative proof barriers.
'' This file intentionally does NOT read deliberately uninitialized storage.
''
#Lang "fb"

Private Sub InitializeInteger(ByRef Value As Integer)
    Value = 1
End Sub

Private Sub ObserveObject(ByVal Value As Any Ptr)
End Sub

Private Sub NeverReturns()
    End
End Sub

Type EmptyBody
    Value As Integer = Any
    Declare Constructor()
End Type

Constructor EmptyBody() ' finding: Value
End Constructor

Type EmptyPair
    FirstValue As Integer = Any
    SecondValue As Integer Ptr = Any
    Declare Constructor()
End Type

Constructor EmptyPair() ' finding: FirstValue, SecondValue
End Constructor

Type BranchGap
    Value As Integer = Any
    Declare Constructor(ByVal Selector As Integer)
End Type

Constructor BranchGap(ByVal Selector As Integer) ' finding: Value
    If Selector > 0 Then Value = Selector
End Constructor

Type EarlyExitGap
    Value As Integer = Any
    Declare Constructor(ByVal LeaveEarly As Integer)
End Type

Constructor EarlyExitGap(ByVal LeaveEarly As Integer) ' finding: Value
    If LeaveEarly Then Exit Constructor
    Value = 1
End Constructor

Type CompleteBranches
    Value As Integer = Any
    Declare Constructor(ByVal Selector As Integer)
End Type

Constructor CompleteBranches(ByVal Selector As Integer)
    If Selector > 0 Then
        Value = 1
    Else
        Value = 2
    End If
End Constructor

Type PointerGap
    Value As Integer Ptr = Any
    Declare Constructor()
End Type

Constructor PointerGap() ' finding: Value
End Constructor

Type DefaultInitialized
    Value As Integer
    Declare Constructor()
End Type

Constructor DefaultInitialized()
End Constructor

Type NestedValue
    Number As Integer
End Type

Type UnsupportedNested
    Value As NestedValue = Any
    Declare Constructor()
End Type

Constructor UnsupportedNested()
End Constructor

Type ByRefBarrier
    Value As Integer = Any
    Declare Constructor()
End Type

Constructor ByRefBarrier()
    InitializeInteger Value
End Constructor

Type ReceiverEscape
    Value As Integer = Any
    Declare Constructor()
End Type

Constructor ReceiverEscape()
    ObserveObject @This
End Constructor

Type MethodBarrier
    Value As Integer = Any
    Declare Constructor()
    Declare Sub Observe()
End Type

Sub MethodBarrier.Observe()
End Sub

Constructor MethodBarrier()
    This.Observe()
End Constructor

Type Overloaded
    Value As Integer = Any
    Declare Constructor()
    Declare Constructor(ByVal InitialValue As Integer)
End Type

Constructor Overloaded() ' finding: Value
End Constructor

Constructor Overloaded(ByVal InitialValue As Integer)
    Value = InitialValue
End Constructor

Type NoReturnPath
    Value As Integer = Any
    Declare Constructor(ByVal StopNow As Integer)
End Type

Constructor NoReturnPath(ByVal StopNow As Integer)
    If StopNow Then NeverReturns()
    Value = 1
End Constructor

Type FoldedFalse
    Value As Integer = Any
    Declare Constructor()
End Type

Constructor FoldedFalse() ' finding: Value
    If 0 Then Value = 1
End Constructor

Type OtherInstance
    Value As Integer = Any
    Declare Constructor(ByRef Other As OtherInstance)
End Type

Constructor OtherInstance(ByRef Other As OtherInstance) ' finding: Value
    Other.Value = 1
End Constructor

'' end of member_init_probe.bas
