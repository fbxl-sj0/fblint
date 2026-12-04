' Project: fb-linter regression tests
' File: test_virtual_near_miss.bas
' Purpose: Verify name policy only after compiler-compatible virtual signatures.
' Responsibilities: Edit distance, results, receivers, modes and shadow barriers.
' This file intentionally does NOT rename any deliberately distinct interface.

#Lang "fb"
Type DataParent
    Value As Long
End Type
Type DataChild Extends DataParent
End Type
Type NearParent Extends Object
    Declare Virtual Sub Process(ByVal InputValue As Long)
    Declare Virtual Function Calculate() As Long
    Declare Virtual Function ResultValue() As DataParent Ptr
    Declare Virtual Function BorrowValue() ByRef As DataParent
    Declare Virtual Function ConstResult() As Const DataParent Ptr
    Declare Virtual Function MutableResult() As DataParent Ptr
    Declare Virtual Function BorrowConstValue() ByRef As Const DataParent
    Declare Virtual Sub Items(ItemValues(Any, Any) As Long)
    Declare Virtual Sub Covered()
    Declare Virtual Sub Handle(ByRef InputValue As Long)
    Declare Const Virtual Function ReadValue() As Long
    Declare Virtual Function DifferentResult() As Long
End Type
Sub NearParent.Process(ByVal InputValue As Long)
End Sub
Function NearParent.Calculate() As Long
    Return 1
End Function
Function NearParent.ResultValue() As DataParent Ptr
    Return 0
End Function
Function NearParent.BorrowValue() ByRef As DataParent
    Static StoredValue As DataParent
    Return StoredValue
End Function
Function NearParent.ConstResult() As Const DataParent Ptr
    Return 0
End Function
Function NearParent.MutableResult() As DataParent Ptr
    Return 0
End Function
Function NearParent.BorrowConstValue() ByRef As Const DataParent
    Static StoredValue As DataParent
    Return StoredValue
End Function
Sub NearParent.Items(ItemValues(Any, Any) As Long)
End Sub
Sub NearParent.Covered()
End Sub
Sub NearParent.Handle(ByRef InputValue As Long)
End Sub
Const Function NearParent.ReadValue() As Long
    Return 1
End Function
Function NearParent.DifferentResult() As Long
    Return 1
End Function
Type NearChild Extends NearParent
    Declare Sub Proces(ByVal InputValue As Long) ' EXPECT: FBL-METH-005
    Declare Function Calcluate() As Long ' DISTANCE2: FBL-METH-005
    Declare Function ResultVale() As DataChild Ptr ' EXPECT: FBL-METH-005
    Declare Function BorrowVale() ByRef As DataChild ' EXPECT: FBL-METH-005
    Declare Function ConstResul() As DataChild Ptr ' EXPECT: FBL-METH-005
    Declare Function MutableResul() As Const DataChild Ptr
    Declare Function BorrowConstVale() ByRef As DataChild ' EXPECT: FBL-METH-005
    Declare Sub Item(ItemValues(Any, Any) As Long) ' EXPECT: FBL-METH-005
    Declare Sub Covere()
    Declare Sub Covered() Override
    Declare Sub Handl(ByVal InputValue As Long)
    Declare Function ReadVale() As Long
    Declare Function DifferentResul() As Double
    Declare Sub Processed(ByVal InputValue As Long, ByVal Extra As Long)
    Declare Static Sub ProcesStatic(ByVal InputValue As Long)
End Type
Sub NearChild.Proces(ByVal InputValue As Long)
End Sub
Function NearChild.Calcluate() As Long
    Return 2
End Function
Function NearChild.ResultVale() As DataChild Ptr
    Return 0
End Function
Function NearChild.BorrowVale() ByRef As DataChild
    Static StoredValue As DataChild
    Return StoredValue
End Function
Function NearChild.ConstResul() As DataChild Ptr
    Return 0
End Function
Function NearChild.MutableResul() As Const DataChild Ptr
    Return 0
End Function
Function NearChild.BorrowConstVale() ByRef As DataChild
    Static StoredValue As DataChild
    Return StoredValue
End Function
Sub NearChild.Item(ItemValues(Any, Any) As Long)
End Sub
Sub NearChild.Covere()
End Sub
Sub NearChild.Covered()
End Sub
Sub NearChild.Handl(ByVal InputValue As Long)
End Sub
Function NearChild.ReadVale() As Long
    Return 2
End Function
Function NearChild.DifferentResul() As Double
    Return 2
End Function
Sub NearChild.Processed(ByVal InputValue As Long, ByVal Extra As Long)
End Sub
Static Sub NearChild.ProcesStatic(ByVal InputValue As Long)
End Sub

Type NonvirtualBarrier Extends NearParent
    Declare Sub Process(ByVal InputValue As Long) Override
End Type
Sub NonvirtualBarrier.Process(ByVal InputValue As Long)
End Sub
Type BehindBarrier Extends NonvirtualBarrier
    Declare Sub Proces(ByVal InputValue As Long)
End Type
Sub BehindBarrier.Proces(ByVal InputValue As Long)
End Sub
Type EmptyGap Extends NearParent
End Type
Type AfterGap Extends EmptyGap
    Declare Sub Proces(ByVal InputValue As Long) ' EXPECT: FBL-METH-005
End Type
Sub AfterGap.Proces(ByVal InputValue As Long)
End Sub

Dim Original As NearChild
Dim As NearParent Ptr ViewPointer = @Original
If ViewPointer->Calculate() <> 1 OrElse Original.Calcluate() <> 2 Then End 1
Print "base-result="; ViewPointer->Calculate(); ":near-result="; Original.Calcluate()

' end of test_virtual_near_miss.bas
