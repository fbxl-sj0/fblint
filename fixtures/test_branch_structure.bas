' Project: fb-linter regression tests
' File: test_branch_structure.bas
' Purpose: Verify complete conditional-wrapper ownership, not indentation.
' Responsibilities: Branch chains, calls, source sites and deliberate counterexamples.
' This file intentionally does NOT execute the parser-only cases.
#Lang "fb"
#Include Once "branch_structure.bi"
#Define BranchTruth(Value) ((Value) > 0)

Function ObservedCondition(ByVal Value As Integer) As Integer
    Return Value
End Function

Type BranchTemporary
    Value As Integer
    Declare Destructor()
End Type
Destructor BranchTemporary()
    Print "temporary"
End Destructor
Function TemporaryCondition() As BranchTemporary
    Return Type<BranchTemporary>(1)
End Function

Sub BranchStructures(ByVal OuterValue As Integer, ByVal InnerValue As Double, ByVal Address As Integer Ptr)
    If OuterValue Then ' EXPECT: 033@If
        If InnerValue Then
            Dim As Integer BodyLocal = OuterValue
            Print BodyLocal
        End If
    End If
    If ObservedCondition(OuterValue) Then ' EXPECT: 033@If
        If ObservedCondition(OuterValue + 1) Then
            Print OuterValue
        End If
    End If
    If Address Then ' EXPECT: 033@If
        If InnerValue Then
            Print *Address
        End If
    End If
    If OuterValue Then If InnerValue Then Print OuterValue ' EXPECT: 033@If
    If OuterValue _ ' EXPECT: 033@If
        Then
        If InnerValue Then
            Print OuterValue
        End If
    End If
    If OuterValue < 0 Then
        Print "negative"
    ElseIf OuterValue > 0 Then ' EXPECT: 033@ElseIf
        If InnerValue Then
            Print "positive"
        End If
    End If
    If OuterValue Then ' EXPECT: 033@If
        If InnerValue Then
            If Address Then
                Print *Address
            End If
        End If
    End If
    If BranchTruth(OuterValue) Then ' EXPECT: 033@If
        If BranchTruth(InnerValue) Then
            Print OuterValue
        End If
    End If
    If OuterValue Then
        Print "first"
    Else ' EXPECT: 034@Else
        ' This comment must survive a manual change to ElseIf.
        If InnerValue Then
            Print "second"
        ElseIf Address Then
            Print *Address
        Else
            Print "last"
        End If
    End If
    If OuterValue Then Print "first" Else If InnerValue Then Print "second" ' EXPECT: 034@If
    If OuterValue Then
        Print "first"
    Else ' EXPECT: 034@Else
        If TemporaryCondition().Value Then
            Print "temporary condition cleanup is unchanged by ElseIf"
        End If
    End If

    ' These wrappers have another action, scope or declaration to preserve.
    If OuterValue Then
        Print "before"
        If InnerValue Then Print "body"
    End If
    If OuterValue Then
        If InnerValue Then Print "body"
        Print "after"
    End If
    If OuterValue Then
        Const ArmValue = 1
        If InnerValue Then Print ArmValue
    End If
    If OuterValue Then
        Dim As Integer ArmValue
        If InnerValue Then Print ArmValue
    End If
    If OuterValue Then
        BranchEntry:
        If InnerValue Then Print "labelled body"
    End If
    If OuterValue Then
        Scope
            If InnerValue Then Print "explicit scope"
        End Scope
    End If
    If OuterValue Then
        If InnerValue Then Print "inner" Else Print "inner else"
    End If
    If OuterValue Then
        If InnerValue Then Print "inner"
    Else
        Print "outer else"
    End If
    If OuterValue Then
        Print "first"
    Else
        Print "before"
        If InnerValue Then Print "second"
    End If
    ' Combining these tests delays destruction until after the right operand.
    If TemporaryCondition().Value Then
        If ObservedCondition(OuterValue) Then Print "cleanup-sensitive"
    End If
    #Line 1000 "virtual-branch-structure.bas"
    If OuterValue Then ' EXPECT: 033@If
        If InnerValue Then Print "mapped physical reporting site"
    End If
    If TemporaryCondition().Value Then
        If ObservedCondition(OuterValue) Then Print "mapped cleanup-sensitive condition"
    End If
End Sub

Sub CallbackWrappers(ByVal Callback As Sub(ByVal FirstValue As Integer, ByVal SecondValue As Integer), _
    ByVal OuterValue As Integer, ByVal InnerValue As Integer)
    ' The call has an unmatched parser dispatch as well as its accepted ST.
    ' It remains one real body statement, never a shifted replay-frame slot.
    If OuterValue Then ' EXPECT: 033@If
        If InnerValue Then Callback(OuterValue, InnerValue)
    End If
    If OuterValue Then
        Print "first arm"
    Else ' EXPECT: 034@Else
        If InnerValue Then Callback(OuterValue, InnerValue)
    End If
End Sub
' end of test_branch_structure.bas
