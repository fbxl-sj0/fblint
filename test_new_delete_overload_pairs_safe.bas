''
'' Project: fb-linter regression tests
'' -----------------------------------
''
'' File: test_new_delete_overload_pairs_safe.bas
''
'' Purpose:
''
''     Keep complete UDT allocation overload pairs outside the pairing rule.
''
'' Responsibilities:
''
''     - cover matching scalar New and Delete overload declarations
''     - cover matching array New[] and Delete[] overload declarations
''     - cover declarations in either order and in nested types
''
'' This file intentionally does NOT contain:
''
''     - unmatched allocation or deallocation overloads
''     - macro-generated operator declarations
''

#lang "fb"

Type ScalarPair
    Value As Integer
    Declare Operator New (ByVal size As UInteger) As Any Ptr
    Declare Operator Delete (ByVal buffer As Any Ptr)
End Type

Type ArrayPair
    Value As Integer
    Declare Static Operator New[] (ByVal size As UInteger) As Any Ptr
    Declare Static Operator Delete[] (ByVal buffer As Any Ptr)
End Type

Type ReverseOrderPair
    Value As Integer
    Declare Operator Delete (ByVal buffer As Any Ptr)
    Declare Operator New (ByVal size As UInteger) As Any Ptr
End Type

Type OuterPair
    Value As Integer
    Type InnerPair
        Value As Integer
        Declare Operator New (ByVal size As UInteger) As Any Ptr
        Declare Operator Delete (ByVal buffer As Any Ptr)
    End Type
End Type

Type PrivateTypeNewOnly
    Private:
        Value As Integer
        Declare Operator New (ByVal size As UInteger) As Any Ptr
End Type

'' end of test_new_delete_overload_pairs_safe.bas
