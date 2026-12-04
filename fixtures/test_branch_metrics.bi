' Project: fb-linter regression tests
' File: test_branch_metrics.bi
' Purpose: Verify included and object-oriented routine branch ownership.
' Responsibilities: Methods, construction, destruction, properties and operators.
' This file intentionally does NOT duplicate the production branch collector.
#Ifndef TEST_BRANCH_METRICS_BI
#Define TEST_BRANCH_METRICS_BI

Sub IncludedBranches(ByVal Condition As Integer) ' EXPECT-BRANCHES: 2
    If Condition Then Print "include one" Else Print "include two"
End Sub
Type BranchOwner
    Value As Integer
    Declare Constructor(ByVal Condition As Integer)
    Declare Destructor()
    Declare Sub Change(ByVal Condition As Integer)
    Declare Property Number() As Integer
    Declare Property Number(ByVal Condition As Integer)
    Declare Operator Cast() As Integer
End Type
Constructor BranchOwner(ByVal Condition As Integer) ' EXPECT-BRANCHES: 1
    If Condition Then This.Value = Condition
End Constructor
Destructor BranchOwner() ' EXPECT-BRANCHES: 0
End Destructor
Sub BranchOwner.Change(ByVal Condition As Integer) ' EXPECT-BRANCHES: 2
    If Condition Then This.Value = Condition Else This.Value = 0
End Sub
Property BranchOwner.Number() As Integer ' EXPECT-BRANCHES: 1
    If This.Value Then Return This.Value
    Return 0
End Property
Property BranchOwner.Number(ByVal Condition As Integer) ' EXPECT-BRANCHES: 2
    If Condition Then This.Value = Condition Else This.Value = 0
End Property
Operator BranchOwner.Cast() As Integer ' EXPECT-BRANCHES: 1
    If This.Value Then Return This.Value
    Return 0
End Operator

#EndIf
' end of test_branch_metrics.bi
