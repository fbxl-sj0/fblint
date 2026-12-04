''
'' Project: fb-linter unhandled self-assignment qualification
'' ----------------------------------------------------------
''
'' File: unhandled_self_assignment_probe.bas
''
'' Purpose:
''
''     Expose user-defined FreeBASIC copy-assignment bodies with and without
''     self-assignment protection to the compiler semantic model.
''
'' Responsibilities:
''
''     * provide pointer-bearing and scalar owner types
''     * exercise an exact instance/source identity guard
''     * exercise a copy-first and swap strategy
''
'' This file intentionally does NOT contain:
''
''     * runtime execution
''     * call-site self-assignment diagnostics
''     * inferred safety based on procedure or field names
''
#Lang "fb"

'' -------------------------------------------------------------------------
'' Unprotected pointer owner
'' -------------------------------------------------------------------------

Type BadOwned
    Data As Integer Ptr
    Declare Operator Let(ByRef Other As BadOwned)
End Type

Operator BadOwned.Let(ByRef Other As BadOwned)
    Delete This.Data
    This.Data = New Integer(*Other.Data)
End Operator

'' -------------------------------------------------------------------------
'' Exact identity guard
'' -------------------------------------------------------------------------

Type GuardedOwned
    Data As Integer Ptr
    Declare Operator Let(ByRef Other As GuardedOwned)
End Type

Operator GuardedOwned.Let(ByRef Other As GuardedOwned)
    If @This <> @Other Then
        Delete This.Data
        This.Data = New Integer(*Other.Data)
    End If
End Operator

'' -------------------------------------------------------------------------
'' Copy-first and swap
'' -------------------------------------------------------------------------

Type SwappedOwned
    Data As Integer Ptr
    Declare Constructor()
    Declare Constructor(ByRef Other As SwappedOwned)
    Declare Operator Let(ByRef Other As SwappedOwned)
End Type

Constructor SwappedOwned()
    This.Data = 0
End Constructor

Constructor SwappedOwned(ByRef Other As SwappedOwned)
    This.Data = Other.Data
End Constructor

Operator SwappedOwned.Let(ByRef Other As SwappedOwned)
    Dim Replacement As SwappedOwned = Other
    Swap This.Data, Replacement.Data
End Operator

'' -------------------------------------------------------------------------
'' Default suspicious-field boundary
'' -------------------------------------------------------------------------

Type ScalarOnly
    Value As Integer
    Declare Operator Let(ByRef Other As ScalarOnly)
End Type

Operator ScalarOnly.Let(ByRef Other As ScalarOnly)
    This.Value = Other.Value
End Operator

Type ArrayOwned
    Values(0 To 3) As Integer
    Declare Operator Let(ByRef Other As ArrayOwned)
End Type

Operator ArrayOwned.Let(ByRef Other As ArrayOwned)
    For Index As Integer = 0 To 3
        This.Values(Index) = Other.Values(Index)
    Next Index
End Operator

'' -------------------------------------------------------------------------
'' Early-return identity guard
'' -------------------------------------------------------------------------

Type ExitGuardOwned
    Data As Integer Ptr
    Declare Operator Let(ByRef Other As ExitGuardOwned)
End Type

Operator ExitGuardOwned.Let(ByRef Other As ExitGuardOwned)
    If @This = @Other Then Exit Operator
    Delete This.Data
    This.Data = New Integer(*Other.Data)
End Operator

'' -------------------------------------------------------------------------
'' Comparisons and partial copy-and-swap shapes that are not guards
'' -------------------------------------------------------------------------

Type ComparedOwned
    Data As Integer Ptr
    Declare Operator Let(ByRef Other As ComparedOwned)
End Type

Operator ComparedOwned.Let(ByRef Other As ComparedOwned)
    Dim SameObject As Integer = (@This = @Other)
    Delete This.Data
    This.Data = New Integer(*Other.Data)
End Operator

Type CopyOnlyOwned
    Data As Integer Ptr
    Declare Constructor()
    Declare Constructor(ByRef Other As CopyOnlyOwned)
    Declare Operator Let(ByRef Other As CopyOnlyOwned)
End Type

Constructor CopyOnlyOwned()
    This.Data = 0
End Constructor

Constructor CopyOnlyOwned(ByRef Other As CopyOnlyOwned)
    This.Data = Other.Data
End Constructor

Operator CopyOnlyOwned.Let(ByRef Other As CopyOnlyOwned)
    Dim Replacement As CopyOnlyOwned = Other
    Delete This.Data
    This.Data = Replacement.Data
End Operator

Type SwapOnlyOwned
    Data As Integer Ptr
    Declare Constructor()
    Declare Operator Let(ByRef Other As SwapOnlyOwned)
End Type

Constructor SwapOnlyOwned()
    This.Data = 0
End Constructor

Operator SwapOnlyOwned.Let(ByRef Other As SwapOnlyOwned)
    Dim Replacement As SwapOnlyOwned
    Swap This.Data, Replacement.Data
End Operator

Type WrongGuardOwned
    Data As Integer Ptr
    Declare Operator Let(ByRef Other As WrongGuardOwned)
End Type

Operator WrongGuardOwned.Let(ByRef Other As WrongGuardOwned)
    Dim Replacement As WrongGuardOwned
    If @This <> @Replacement Then
        Delete This.Data
        This.Data = New Integer(*Other.Data)
    End If
End Operator

'' -------------------------------------------------------------------------
'' Direct-field boundary
'' -------------------------------------------------------------------------

Type PointerMember
    Data As Integer Ptr
End Type

Type NestedOwned
    Member As PointerMember
    Declare Operator Let(ByRef Other As NestedOwned)
End Type

Operator NestedOwned.Let(ByRef Other As NestedOwned)
    This.Member = Other.Member
End Operator

Type DynamicArrayOwned
    Values(Any) As Integer
    Declare Operator Let(ByRef Other As DynamicArrayOwned)
End Type

Operator DynamicArrayOwned.Let(ByRef Other As DynamicArrayOwned)
    Erase This.Values
End Operator

'' -------------------------------------------------------------------------
'' Overload selection roots
'' -------------------------------------------------------------------------

Sub ExerciseAssignments()
    Dim As BadOwned BadLeft, BadRight
    Dim As GuardedOwned GuardedLeft, GuardedRight
    Dim As SwappedOwned SwappedLeft, SwappedRight
    Dim As ScalarOnly ScalarLeft, ScalarRight
    Dim As ArrayOwned ArrayLeft, ArrayRight
    Dim As ExitGuardOwned ExitLeft, ExitRight
    Dim As ComparedOwned ComparedLeft, ComparedRight
    Dim As CopyOnlyOwned CopyOnlyLeft, CopyOnlyRight
    Dim As SwapOnlyOwned SwapOnlyLeft, SwapOnlyRight
    Dim As WrongGuardOwned WrongGuardLeft, WrongGuardRight
    Dim As NestedOwned NestedLeft, NestedRight
    Dim As DynamicArrayOwned DynamicLeft, DynamicRight

    BadLeft = BadRight
    GuardedLeft = GuardedRight
    SwappedLeft = SwappedRight
    ScalarLeft = ScalarRight
    ArrayLeft = ArrayRight
    ExitLeft = ExitRight
    ComparedLeft = ComparedRight
    CopyOnlyLeft = CopyOnlyRight
    SwapOnlyLeft = SwapOnlyRight
    WrongGuardLeft = WrongGuardRight
    NestedLeft = NestedRight
    DynamicLeft = DynamicRight
End Sub

'' end of unhandled_self_assignment_probe.bas
