' Project: fb-linter module storage scope boundaries
' File: scope_boundaries.bas
' Purpose: Check linkage, declaration forms and exact procedure ownership.
' Responsibilities: Initialized/dynamic/managed storage and quiet interfaces.
' This file intentionally does NOT execute the subject procedures.
#lang "fb"

Dim Shared As Long InitializedState = 7 ' CLOSER: InitializedState
Function InitializedUser() As Long
    InitializedState += 1
    Return InitializedState
End Function

Dim Shared DynamicState() As Long ' CLOSER: DynamicState
Sub DynamicUser()
    ReDim DynamicState(0 To 2)
    DynamicState(0) = 9
End Sub

Dim Shared As Long MacroOneScope ' CLOSER: MacroOneScope
Dim Shared As Long MacroTwoScopes
#Macro CHANGE_BOTH()
    MacroOneScope += 1
    MacroTwoScopes += 1
#EndMacro
Sub OneMacroUser()
    CHANGE_BOTH()
    Scope
        #Define NESTED_CHANGE() MacroOneScope += 1
        NESTED_CHANGE()
    End Scope
End Sub
Sub AnotherMacroUser()
    #Define OTHER_CHANGE() MacroTwoScopes += 1
    OTHER_CHANGE()
End Sub

Extern ExternalState As Long
Sub ExternalUser()
    ExternalState = 11
End Sub

Common Shared As Long CommonState
Sub CommonUser()
    CommonState = 13
End Sub

Extern AliasedState Alias "wire_state" As Long
Dim Shared AliasedState As Long
Sub AliasedUser()
    AliasedState = 15
End Sub

Dim Shared As Long BackingState
Dim Shared ByRef As Long ReferenceState = BackingState
Sub ReferenceUser()
    ReferenceState = 17
End Sub

Const ConstantState As Long = 19
Function ConstantUser() As Long
    Return ConstantState
End Function

Sub StaticLocalUser()
    Static As Long LocalState
    LocalState += 1
End Sub

Dim Shared As Long PropertyState
Type PropertyValue
    Value As Long
    Declare Property ReadValue() As Long
End Type
Property PropertyValue.ReadValue() As Long
    Return PropertyState
End Property

Dim Shared As Long FunctionState ' CLOSER: FunctionState
Function FunctionUser() As Long
    Return FunctionState
End Function

Type ResourceValue
    Value As Long
    Declare Constructor()
    Declare Destructor()
End Type
Constructor ResourceValue()
    Value = 23
End Constructor
Destructor ResourceValue()
    Value = 0
End Destructor
Dim Shared As ResourceValue ManagedState ' CLOSER: ManagedState
Function ManagedUser() As Long
    Return ManagedState.Value
End Function

' end of scope_boundaries.bas
