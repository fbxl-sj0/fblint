' Project: fb-linter regression tests
' File: test_memory_operator_pairs.bas
' Purpose: Exercise compiler-defined allocation overload pairing.
' Responsibilities: Owners, macros, continuations and accessible signatures.
' This file intentionally does NOT allocate or release storage.
#Lang "fb"
#Define ScalarAllocate Declare Operator New(ByVal bytes As UInteger) As Any Ptr
#Define ScalarRelease Declare Operator Delete(ByVal buffer As Any Ptr)

Type CompletePair
    value As Integer
    ScalarAllocate
    ScalarRelease
End Type
Type MacroNewOnly
    value As Integer
    ScalarAllocate
End Type
Type ContinuedDeleteOnly
    value As Integer
    Declare Operator _
        Delete(ByVal buffer As Any Ptr)
End Type
Type ArraysOnly
    value As Integer
    Declare Static Operator New[](ByVal bytes As UInteger) As Any Ptr
End Type
Type PrivateNewOnly
    Private:
    value As Integer
    Declare Operator New(ByVal bytes As UInteger) As Any Ptr
End Type
Namespace FirstOwner
    Type SameName
        value As Integer
        Declare Operator New(ByVal bytes As UInteger) As Any Ptr
    End Type
End Namespace
Namespace SecondOwner
    Type SameName
        value As Integer
        Declare Operator Delete(ByVal buffer As Any Ptr)
    End Type
End Namespace
Type OuterOwner
    value As Integer
    Type InnerOwner
        value As Integer
        Declare Operator New(ByVal bytes As UInteger) As Any Ptr
        Declare Operator Delete(ByVal buffer As Any Ptr)
    End Type
    Declare Operator New(ByVal bytes As UInteger) As Any Ptr
End Type
#If 0
Type InactiveOwner
    value As Integer
    Declare Operator Delete(ByVal buffer As Any Ptr)
End Type
#EndIf
' end of test_memory_operator_pairs.bas
