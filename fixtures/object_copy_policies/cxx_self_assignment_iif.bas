''
'' Project: fb-linter self-assignment path qualification
'' File: cxx_self_assignment_iif.bas
'' Purpose: Verify source truth arms for compiler-lowered IIF conditions.
'' Responsibilities: Separate an alias-safe arm from an alias-faulting arm.
'' This file intentionally does NOT allocate memory or execute the operators.
''

#Lang "fb"

Dim Shared As Integer IIfFlag

Type SafeIIf
    Data As Integer Ptr
    Declare Operator Let(ByRef Other As SafeIIf)
End Type

Operator SafeIIf.Let(ByRef Other As SafeIIf)
    Delete This.Data
    This.Data = IIf(@This = @Other, CPtr(Integer Ptr, 0), Other.Data)
End Operator

Type FaultingIIf
    Data As Integer Ptr
    Declare Operator Let(ByRef Other As FaultingIIf)
End Type

Operator FaultingIIf.Let(ByRef Other As FaultingIIf)
    Delete This.Data
    This.Data = IIf(@This <> @Other, CPtr(Integer Ptr, 0), Other.Data)
End Operator

Type CorrelatedIIf
    Data As Integer Ptr
    Declare Operator Let(ByRef Other As CorrelatedIIf)
End Type

Operator CorrelatedIIf.Let(ByRef Other As CorrelatedIIf)
    If IIfFlag <> 0 Then Delete This.Data
    This.Data = IIf(IIfFlag = 0, Other.Data, CPtr(Integer Ptr, 0))
End Operator

Sub SelectCopyOperators()
    Dim As SafeIIf A1, A2
    Dim As FaultingIIf B1, B2
    Dim As CorrelatedIIf C1, C2
    A1 = A2
    B1 = B2
    C1 = C2
End Sub

'' end of cxx_self_assignment_iif.bas
