/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_copy_constructor_safe.bas

    Purpose:

        Protect intentional copy-constructor forms from constructor warnings.

    Responsibilities:

        - cover a const source copied into the base subobject
        - cover an explicit non-copy base constructor
        - keep an ordinary ByRef procedure outside copy-constructor analysis

    This file intentionally does NOT contain:

        - production object ownership logic
        - positive cases for constructor diagnostics
'/

#Lang "fb"

Type SafeBase
    Value As Integer
    Declare Constructor()
    Declare Constructor(ByVal value As Integer)
    Declare Constructor(ByRef source As Const SafeBase)
End Type

Constructor SafeBase()
    This.Value = 0
End Constructor

Constructor SafeBase(ByVal value As Integer)
    This.Value = value
End Constructor

Constructor SafeBase(ByRef source As Const SafeBase)
    This.Value = source.Value
End Constructor

Type SafeDerived Extends SafeBase
    Declare Constructor(ByRef source As Const SafeDerived)
End Type

Constructor SafeDerived(ByRef source As Const SafeDerived)
    Base(source)
End Constructor

Type CustomBaseDerived Extends SafeBase
    Declare Constructor(ByRef source As CustomBaseDerived)
End Type

Constructor CustomBaseDerived(ByRef source As CustomBaseDerived)
    Base(source.Value)
End Constructor

Sub MutateOrdinaryInput(ByRef source As SafeBase)
    source.Value += 1
End Sub

' end of test_copy_constructor_safe.bas
