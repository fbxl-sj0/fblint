' Project: fb-linter regression fixtures
' File: test_call_message_receivers.bas
' Purpose: Exercise compiler-owned instance-method receiver value flow.
' Responsibilities: Direct and virtual calls, guards, joins and loops.
' This file intentionally does NOT execute its unsafe method calls.

#Lang "fb"

Type DirectRecord
    Value As Integer
    Declare Function ReadValue() As Integer
End Type

Function DirectRecord.ReadValue() As Integer
    Return This.Value
End Function

Type VirtualRecord Extends Object
    Value As Integer
    Declare Virtual Function ReadValue() As Integer
End Type

Function VirtualRecord.ReadValue() As Integer
    Return This.Value
End Function

Private Sub BasicDirectCalls()
    Dim NullReceiver As DirectRecord Ptr
    Dim AnyReceiver As DirectRecord Ptr = Any
    Dim ExplicitNull As DirectRecord Ptr = 0
    Dim Instance As DirectRecord
    Dim ValidReceiver As DirectRecord Ptr = @Instance

    Print NullReceiver->ReadValue() ' EXPECT: FBL-PTR-001 null receiver
    Print AnyReceiver->ReadValue() ' EXPECT: FBL-INIT-001 uninitialized receiver
    Print ExplicitNull->ReadValue() ' EXPECT: FBL-PTR-001 null receiver
    Print ValidReceiver->ReadValue()

    ExplicitNull = @Instance
    Print ExplicitNull->ReadValue()
End Sub

Private Sub BasicVirtualCalls()
    Dim NullReceiver As VirtualRecord Ptr
    Dim AnyReceiver As VirtualRecord Ptr = Any
    Dim Instance As VirtualRecord
    Dim ValidReceiver As VirtualRecord Ptr = @Instance

    Print NullReceiver->ReadValue() ' EXPECT: FBL-PTR-001 null receiver
    Print AnyReceiver->ReadValue() ' EXPECT: FBL-INIT-001 uninitialized receiver
    Print ValidReceiver->ReadValue()
End Sub

Private Sub UncheckedParameter(ByVal Receiver As DirectRecord Ptr)
    Print Receiver->ReadValue() ' EXPECT: FBL-PTR-001 null receiver
End Sub

Private Sub CheckedReturn(ByVal Receiver As DirectRecord Ptr)
    If Receiver = 0 Then Return
    Print Receiver->ReadValue()
End Sub

Private Sub CheckedElse(ByVal Receiver As DirectRecord Ptr)
    If Receiver = 0 Then
        Print "missing"
    Else
        Print Receiver->ReadValue()
    End If
End Sub

Private Sub NullBranch(ByVal Receiver As DirectRecord Ptr)
    If Receiver = 0 Then _
        Print Receiver->ReadValue() ' EXPECT: FBL-PTR-001 null receiver
End Sub

Private Sub BranchJoin(ByVal ChooseNull As Integer)
    Dim Instance As DirectRecord
    Dim Receiver As DirectRecord Ptr = @Instance
    If ChooseNull Then Receiver = 0
    Print Receiver->ReadValue() ' EXPECT: FBL-PTR-001 null receiver
End Sub

Private Sub ConstantFalseBranch()
    Dim Instance As DirectRecord
    Dim Receiver As DirectRecord Ptr = @Instance
    If 0 Then Receiver = 0
    Print Receiver->ReadValue()
End Sub

Private Sub SafeBranchJoin(ByVal ChooseFirst As Integer)
    Dim FirstInstance As DirectRecord
    Dim SecondInstance As DirectRecord
    Dim Receiver As DirectRecord Ptr = @FirstInstance
    If ChooseFirst Then
        Receiver = @FirstInstance
    Else
        Receiver = @SecondInstance
    End If
    Print Receiver->ReadValue()
End Sub

Private Sub ConditionalValue(ByVal ChooseNull As Integer)
    Dim Instance As DirectRecord
    Dim Receiver As DirectRecord Ptr = IIf(ChooseNull, _
        CPtr(DirectRecord Ptr, 0), @Instance)
    Print Receiver->ReadValue() ' EXPECT: FBL-PTR-001 null receiver
End Sub

Private Sub GuardedLoop(ByVal Receiver As DirectRecord Ptr)
    While Receiver <> 0
        Print Receiver->ReadValue()
        Receiver = 0
    Wend
End Sub

Private Sub LoopBackedge()
    Dim Instance As DirectRecord
    Dim Receiver As DirectRecord Ptr = @Instance
    Dim Iteration As Integer
    Do
        Print Receiver->ReadValue() ' EXPECT: FBL-PTR-001 null receiver
        Receiver = 0
        Iteration += 1
    Loop While Iteration < 2
End Sub

Private Sub OpaqueAlias(ByVal SourceReceiver As DirectRecord Ptr)
    Dim Instance As DirectRecord
    Dim Receiver As DirectRecord Ptr = @Instance
    Receiver = SourceReceiver
    Print Receiver->ReadValue()
    If Receiver = 0 Then _
        Print Receiver->ReadValue() ' EXPECT: FBL-PTR-001 null receiver
End Sub

' These procedures are compile-only. The unsafe calls must never execute.
If Command(0) = "__fb_linter_never_execute__" Then
    BasicDirectCalls
    BasicVirtualCalls
    UncheckedParameter 0
    CheckedReturn 0
    CheckedElse 0
    NullBranch 0
    BranchJoin 0
    ConstantFalseBranch
    SafeBranchJoin 0
    ConditionalValue 0
    GuardedLoop 0
    LoopBackedge
    OpaqueAlias 0
End If

' end of test_call_message_receivers.bas
