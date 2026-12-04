' Project: fb-linter nontrivial local qualification
' File: unused_nontrivial.bas
' Purpose: Distinguish unused automatic objects from written uses and storage controls.
' Responsibilities: Copy/destruction, nested ownership, aliases and trivial negatives.
' This file intentionally does NOT invoke the fixture procedures.

Namespace Domain
    Type Plain
        Storage As Long
    End Type
    Type ConstructorOnly
        Storage As Long
        Declare Constructor()
    End Type
    Constructor ConstructorOnly()
        Storage = 0
    End Constructor
    Type Managed
        Storage As Long
        Declare Destructor()
    End Type
    Destructor Managed()
    End Destructor
    Type Copied
        Storage As Long
        Declare Constructor()
        Declare Constructor(ByRef Other As Copied)
    End Type
    Constructor Copied()
    End Constructor
    Constructor Copied(ByRef Other As Copied)
        Storage = Other.Storage
    End Constructor
    Type Nested
        Item As Managed
    End Type
    Type Guard
        Storage As Long
        Declare Destructor()
    End Type
    Destructor Guard()
    End Destructor
    Type ManagedText
        Storage As String
    End Type
    Type Polymorphic Extends Object
        Storage As Long
        Declare Virtual Sub Touch()
    End Type
    Sub Polymorphic.Touch()
    End Sub
    Type TrackedIterator
        Storage As Long
        Declare Constructor(ByVal Value As Long)
        Declare Destructor()
        Declare Operator For()
        Declare Operator Step()
        Declare Operator Next(ByRef Last As TrackedIterator) As Integer
    End Type
    Constructor TrackedIterator(ByVal Value As Long)
        Storage = Value
    End Constructor
    Destructor TrackedIterator()
    End Destructor
    Operator TrackedIterator.For()
    End Operator
    Operator TrackedIterator.Step()
        Storage += 1
    End Operator
    Operator TrackedIterator.Next(ByRef Last As TrackedIterator) As Integer
        Return Storage <= Last.Storage
    End Operator
    Type ManagedAlias As Managed
End Namespace

Declare Sub AcceptObject(ByRef Item As Domain.Managed)
Declare Sub AcceptAddress(ByVal Item As Domain.Managed Ptr)

Dim Shared GlobalObject As Domain.Managed

Sub UnusedObjects()
    Dim UnusedDestructor As Domain.Managed
    Dim UnusedCopy As Domain.Copied
    Dim UnusedNested As Domain.Nested
    Dim UnusedAlias As Domain.ManagedAlias
    Dim DeliberateGuard As Domain.Guard
    Dim UnusedText As Domain.ManagedText
    Dim UnusedVirtual As Domain.Polymorphic
    Dim TrivialControl As Domain.Plain
    Dim ConstructorControl As Domain.ConstructorOnly
    Dim PointerControl As Domain.Managed Ptr
    Static StaticControl As Domain.Managed
    Dim FixedControl(0 To 1) As Domain.Managed
    Dim DynamicControl(Any) As Domain.Managed
End Sub

Sub WrittenUses()
    Dim FieldRead As Domain.Managed
    Print FieldRead.Storage
    Dim FieldWrite As Domain.Managed
    FieldWrite.Storage = 1
    Dim AddressUse As Domain.Managed
    AcceptAddress(@AddressUse)
    Dim ReferenceUse As Domain.Managed
    AcceptObject(ReferenceUse)
    Dim Aliased As Domain.Managed
    Dim ByRef ReferenceAlias As Domain.Managed = Aliased
    Dim QueryUse As Domain.Managed
    Print SizeOf(QueryUse)
    Dim TypeQueryUse As Domain.Managed
    Dim TypeQueryResultUnused As TypeOf(TypeQueryUse)
End Sub

Sub FormalControls(ByVal Copied As Domain.Managed, ByRef Referenced As Domain.Managed)
End Sub

Sub NestedScopes()
    Scope
        Dim NestedUnused As Domain.Managed
    End Scope
End Sub

#Define DECLARE_UNUSED() Dim MacroUnused As Domain.Managed
#Define USE_OBJECT(value) Print value.Storage
Sub MacroSites()
    DECLARE_UNUSED()
    Dim MacroUsed As Domain.Managed
    USE_OBJECT(MacroUsed)
End Sub

Sub ImplicitLoopControl()
    For Cursor As Domain.TrackedIterator = 0 To 1
    Next
End Sub

' end of unused_nontrivial.bas
