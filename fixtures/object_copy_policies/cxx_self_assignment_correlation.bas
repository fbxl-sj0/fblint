''
'' Project: fb-linter self-assignment path qualification
'' File: cxx_self_assignment_correlation.bas
'' Purpose: Separate correlated quiet paths from independently reachable faults.
'' Responsibilities: Exercise repeated branch conditions in copy Operator Let.
'' This file intentionally does NOT execute the pointer operations at runtime.
''

#Lang "fb"

Dim Shared As Integer FirstFlag
Dim Shared As Integer SecondFlag

Type CorrelatedBranches
    Data As Integer Ptr
    Declare Operator Let(ByRef Other As CorrelatedBranches)
End Type

Operator CorrelatedBranches.Let(ByRef Other As CorrelatedBranches)
    If FirstFlag <> 0 Then Delete This.Data
    If FirstFlag = 0 Then This.Data = Other.Data
End Operator

Type IndependentBranches
    Data As Integer Ptr
    Declare Operator Let(ByRef Other As IndependentBranches)
End Type

Operator IndependentBranches.Let(ByRef Other As IndependentBranches)
    If FirstFlag <> 0 Then Delete This.Data
    If SecondFlag <> 0 Then This.Data = Other.Data
End Operator

Type DefiniteRelease
    Data As Integer Ptr
    Declare Operator Let(ByRef Other As DefiniteRelease)
End Type

Operator DefiniteRelease.Let(ByRef Other As DefiniteRelease)
    Deallocate This.Data
    This.Data = Other.Data
End Operator

Type BranchThenRead
    Data As Integer Ptr
    Declare Operator Let(ByRef Other As BranchThenRead)
End Type

Operator BranchThenRead.Let(ByRef Other As BranchThenRead)
    If FirstFlag <> 0 Then Deallocate This.Data
    This.Data = Other.Data
End Operator

Type TwoBranchesThenRead
    Data As Integer Ptr
    Declare Operator Let(ByRef Other As TwoBranchesThenRead)
End Type

Operator TwoBranchesThenRead.Let(ByRef Other As TwoBranchesThenRead)
    If FirstFlag <> 0 Then Deallocate This.Data
    If SecondFlag <> 0 Then Print "control"
    This.Data = Other.Data
End Operator

Type DefiniteDelete
    Data As Integer Ptr
    Declare Operator Let(ByRef Other As DefiniteDelete)
End Type

Operator DefiniteDelete.Let(ByRef Other As DefiniteDelete)
    Delete This.Data
    This.Data = Other.Data
End Operator

Sub SelectCopyOperators()
    Dim As CorrelatedBranches CorrelatedLeft, CorrelatedRight
    Dim As IndependentBranches IndependentLeft, IndependentRight
    Dim As DefiniteRelease DefiniteLeft, DefiniteRight
    Dim As BranchThenRead BranchLeft, BranchRight
    Dim As TwoBranchesThenRead TwoBranchLeft, TwoBranchRight
    Dim As DefiniteDelete DeleteLeft, DeleteRight
    CorrelatedLeft = CorrelatedRight
    IndependentLeft = IndependentRight
    DefiniteLeft = DefiniteRight
    BranchLeft = BranchRight
    TwoBranchLeft = TwoBranchRight
    DeleteLeft = DeleteRight
End Sub

'' end of cxx_self_assignment_correlation.bas
