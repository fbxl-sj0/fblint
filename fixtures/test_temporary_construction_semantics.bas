' Project: fb-linter explicit temporary construction fixture
' File: test_temporary_construction_semantics.bas
' Purpose: Separate source construction from named, implicit and allocated objects.
' Responsibilities: Exact type ownership, elision and constructor grammar controls.
' This file intentionally does NOT exercise runtime locking or install any tool.
Type Guard
    Value As Long
    Declare Constructor()
    Declare Constructor(ByVal InitialValue As Long)
End Type
Constructor Guard()
    Value = 0
End Constructor
Constructor Guard(ByVal InitialValue As Long)
    Value = InitialValue
End Constructor
Type GuardAlias As Guard
Type DerivedGuard Extends Guard
    Declare Constructor()
End Type
Constructor DerivedGuard()
    Base(7)
End Constructor
Namespace Nested
    Type Guard
        Value As Long
        Declare Constructor()
    End Type
    Constructor Guard()
        Value = 0
    End Constructor
End Namespace
Type PlainRecord
    Value As Long
End Type
Sub Consume(ByRef Item As Const Guard)
    Print Item.Value
End Sub
Function MakeGuard() As Guard
    Return Guard(6)
End Function
Dim As Guard NamedDefault
Dim NamedArguments As Guard = (3)
Dim NamedExplicit As Guard = Guard(4)
Var Inferred = Guard(5)
Consume Guard()
Consume GuardAlias(2)
Dim As Guard AnonymousExplicit = Type<Guard>(9)
Dim As Guard AnonymousContext = Type(10)
Dim As Guard Ptr Allocated = New Guard(11)
Dim As Guard Ptr Vector = New Guard[2]
Dim As DerivedGuard Derived = DerivedGuard()
Dim As Nested.Guard OtherNamespace = Nested.Guard()
Dim As Guard FactoryResult = MakeGuard()
Consume 12
With Guard(13)
    Print .Value
End With
Print SizeOf(Guard(14))
Dim As Guard Items(0 To 1) = {Guard(15), Guard(16)}
Dim As PlainRecord AggregateValue = Type<PlainRecord>(17)
Delete Allocated
Delete[] Vector
' end of test_temporary_construction_semantics.bas
