/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_copy_constructor_unsafe.bas

    Purpose:

        Exercise direct copy-constructor defects that can lose inherited
        state or modify the source object.

    Responsibilities:

        - cover a derived copy constructor without a base copy initializer
        - cover a copy constructor that writes through its ByRef source

    This file intentionally does NOT contain:

        - production object ownership logic
        - compiler-invalid constructor declarations
'/

#Lang "fb"

Type CopyBase
    Value As Integer
    Declare Constructor()
    Declare Constructor(ByRef source As CopyBase)
End Type

Constructor CopyBase()
    This.Value = 0
End Constructor

Constructor CopyBase(ByRef source As CopyBase)
    This.Value = source.Value
End Constructor

Type CopyDerived Extends CopyBase
    Declare Constructor(ByRef source As CopyDerived)
End Type

Constructor CopyDerived(ByRef source As CopyDerived)
    This.Value = source.Value
End Constructor

Type CopyDerivedDefaultBase Extends CopyBase
    Declare Constructor(ByRef source As CopyDerivedDefaultBase)
End Type

Constructor CopyDerivedDefaultBase(ByRef source As CopyDerivedDefaultBase)
    Base()
    This.Value = source.Value
End Constructor

Type CopyValue
    Value As Integer
    Declare Constructor(ByRef source As CopyValue)
End Type

Constructor CopyValue(ByRef source As CopyValue)
    source.Value = source.Value + 1
    This.Value = source.Value
End Constructor

' end of test_copy_constructor_unsafe.bas
