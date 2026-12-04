' Project: fb-linter regression tests
' File: test_copy_effects.bas
' Purpose: Exercise actual source mutations in copy constructors and LET.
' Responsibilities: Storage paths, aliases, lowering and proved method writes.
' This file intentionally does NOT provide production copy implementations.

#Lang "fb"
#Include Once "test_copy_included.bi"

Namespace CopyEffects
    Type NumericValue
        Value As Long
        Declare Constructor()
        Declare Constructor(ByRef PrototypeName As NumericValue)
        Declare Operator Let(ByRef PrototypeName As NumericValue)
        Declare Sub ChangeOnce()
        Declare Sub ChangeTwice()
    End Type
    Constructor NumericValue()
        Value = 20
    End Constructor
    Constructor NumericValue(ByRef InputValue As NumericValue) ' EXPECT: FBL-CTOR-002
        If InputValue.Value > 0 Then InputValue.Value += 1
        This.Value = InputValue.Value
    End Constructor
    Operator NumericValue.Let(ByRef InputValue As NumericValue) ' EXPECT: FBL-CTOR-002
        InputValue.ChangeTwice()
        This.Value = InputValue.Value
    End Operator
    Sub NumericValue.ChangeOnce()
        This.Value += 1
    End Sub
    Sub NumericValue.ChangeTwice()
        This.ChangeOnce()
        This.ChangeOnce()
    End Sub

    Type SwappedValue
        Value As Long
        Declare Constructor(ByRef InputValue As SwappedValue)
    End Type
    Constructor SwappedValue(ByRef InputValue As SwappedValue) ' EXPECT: FBL-CTOR-002
        Swap This.Value, InputValue.Value
    End Constructor

    Type StringValue
        Text As String
        Declare Constructor(ByRef InputValue As StringValue)
    End Type
    Constructor StringValue(ByRef InputValue As StringValue) ' EXPECT: FBL-CTOR-002
        InputValue.Text = "changed"
        This.Text = InputValue.Text
    End Constructor

    Type PointerValue
        Address As Long Ptr
        Declare Constructor(ByRef InputValue As Const PointerValue)
    End Type
    Constructor PointerValue(ByRef InputValue As Const PointerValue) ' EXPECT: FBL-CTOR-002
        InputValue.Address[0] += 1
        This.Address = InputValue.Address
    End Constructor

    Type AliasedValue
        Value As Long
        Declare Constructor(ByRef InputValue As AliasedValue)
    End Type
    Constructor AliasedValue(ByRef InputValue As AliasedValue) ' EXPECT: FBL-CTOR-002
        Dim ByRef RenamedAlias As AliasedValue = InputValue
        RenamedAlias.Value += 1
        This.Value = InputValue.Value
    End Constructor

    Type MemberValue
        Value As Long
        Declare Constructor(ByRef InputValue As MemberValue)
        Declare Sub UpdateValue()
    End Type
    Constructor MemberValue(ByRef InputValue As MemberValue) ' EXPECT: FBL-CTOR-002
        InputValue.UpdateValue()
        This.Value = InputValue.Value
    End Constructor
    Sub MemberValue.UpdateValue()
        This.Value = 42
    End Sub

    Type WholeValue
        Value As Long
        Declare Constructor()
        Declare Constructor(ByRef InputValue As WholeValue)
    End Type
    Constructor WholeValue()
        Value = 42
    End Constructor
    Constructor WholeValue(ByRef InputValue As WholeValue) ' EXPECT: FBL-CTOR-002
        Dim Replacement As WholeValue
        InputValue = Replacement
        This.Value = InputValue.Value
    End Constructor

    Type ArrayValue
        Items(0 To 2) As Long
        Declare Constructor(ByRef InputValue As ArrayValue)
    End Type
    Constructor ArrayValue(ByRef InputValue As ArrayValue) ' EXPECT: FBL-CTOR-002
        Dim ItemIndex As Long = 1
        InputValue.Items(ItemIndex) = 7
        This.Items(1) = InputValue.Items(1)
    End Constructor

    Type ContinuedValue
        Value As Long
        Declare Constructor(ByRef InputValue As ContinuedValue)
    End Type
    Constructor ContinuedValue(ByRef InputValue As ContinuedValue) ' EXPECT: FBL-CTOR-002
        InputValue. _
            Value = _
            InputValue.Value + 1
        This.Value = InputValue.Value
    End Constructor

    Type ReadOnlyValue
        Value As Long
        Declare Constructor(ByRef InputValue As ReadOnlyValue)
        Declare Operator Let(ByRef InputValue As ReadOnlyValue)
        Declare Function Observe() As Long
        Declare Sub LocalWork()
    End Type
    Constructor ReadOnlyValue(ByRef InputValue As ReadOnlyValue)
        This.Value = InputValue.Observe()
        InputValue.LocalWork()
        Scope
            Dim InputValue As Long = 1
            InputValue += 1
        End Scope
    End Constructor
    Operator ReadOnlyValue.Let(ByRef InputValue As ReadOnlyValue)
        With This
            .Value = InputValue.Value
        End With
    End Operator
    Function ReadOnlyValue.Observe() As Long
        Return This.Value
    End Function
    Sub ReadOnlyValue.LocalWork()
        Dim Temporary As Long = This.Value
        Temporary += 1
    End Sub

    Type RecursiveValue
        Value As Long
        Declare Constructor(ByRef InputValue As RecursiveValue)
        Declare Sub FirstStep()
        Declare Sub SecondStep()
    End Type
    Constructor RecursiveValue(ByRef InputValue As RecursiveValue)
        InputValue.FirstStep()
        This.Value = InputValue.Value
    End Constructor
    Sub RecursiveValue.FirstStep()
        This.SecondStep()
    End Sub
    Sub RecursiveValue.SecondStep()
        This.FirstStep()
    End Sub

    Type ForeignValue
        Value As Long
    End Type
    Type OtherConstructor
        Value As Long
        Declare Constructor(ByRef InputValue As ForeignValue)
        Declare Operator Let(ByRef InputValue As ForeignValue)
    End Type
    Constructor OtherConstructor(ByRef InputValue As ForeignValue)
        InputValue.Value += 1
        This.Value = InputValue.Value
    End Constructor
    Operator OtherConstructor.Let(ByRef InputValue As ForeignValue)
        InputValue.Value += 1
        This.Value = InputValue.Value
    End Operator

    Sub OrdinaryMutation(ByRef InputValue As ForeignValue)
        InputValue.Value += 1
    End Sub
End Namespace

Dim Original As CopyEffects.NumericValue
Dim Copied As CopyEffects.NumericValue = Original
If Original.Value <> 21 OrElse Copied.Value <> 21 Then End 1
Copied = Original
If Original.Value <> 23 OrElse Copied.Value <> 23 Then End 2
Print "source="; Original.Value; ":copy="; Copied.Value

' end of test_copy_effects.bas
