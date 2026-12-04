''
'' Project: fb-linter regression tests
'' -----------------------------------
''
'' File: test_new_delete_overload_pairs_unsafe.bas
''
'' Purpose:
''
''     Verify that unmatched UDT allocation overload declarations are reported.
''
'' Responsibilities:
''
''     - cover scalar and array New overloads without matching Delete overloads
''     - cover scalar and array Delete overloads without matching New overloads
''
'' This file intentionally does NOT contain:
''
''     - matched allocation/deallocation overload pairs
''     - placement allocation operators
''

#lang "fb"

Type ScalarNewOnly
    Value As Integer
    Declare Operator New (ByVal size As UInteger) As Any Ptr ' EXPECT: FBL-PTR-033
End Type

Type ArrayNewOnly
    Value As Integer
    Declare Operator New[] (ByVal size As UInteger) As Any Ptr ' EXPECT: FBL-PTR-033
End Type

Type ScalarDeleteOnly
    Value As Integer
    Declare Operator Delete (ByVal buffer As Any Ptr) ' EXPECT: FBL-PTR-033
End Type

Type ArrayDeleteOnly
    Value As Integer
    Declare Operator Delete[] (ByVal buffer As Any Ptr) ' EXPECT: FBL-PTR-033
End Type

'' end of test_new_delete_overload_pairs_unsafe.bas
