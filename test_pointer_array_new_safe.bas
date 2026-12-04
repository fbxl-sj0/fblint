''
'' Project: fb-linter regression tests
'' -----------------------------------
''
'' File: test_pointer_array_new_safe.bas
''
'' Purpose:
''
''     Ensure that New[] allocation counts and Delete[] operator declarations
''     are not diagnosed as pointer indexing by FBL525.
''
'' Responsibilities:
''
''     - allocate an array through FreeBASIC's New[] syntax
''     - place an array through FreeBASIC's New(storage) syntax
''     - release the owned allocation with the matching Delete[] form
''     - declare and define a Delete[] operator with a pointer parameter
''
'' This file intentionally does NOT contain:
''
''     - pointer dereference or indexed pointer access
''     - unchecked Allocate or Callocate ownership
''

#lang "fb"

Type ArrayOwner
    Declare Operator Delete[] (ByVal buffer As Any Ptr)
End Type

Operator ArrayOwner.Delete[] (ByVal buffer As Any Ptr)
End Operator

Dim As Integer Ptr Values = New Integer[2]

Delete[] Values

Dim As Byte Storage(1 To SizeOf(Integer) * 2)
Dim As Any Ptr StorageAddress = @Storage(1)
Dim As Integer Ptr PlacementValues = New(StorageAddress) Integer[2]

'' end of test_pointer_array_new_safe.bas
