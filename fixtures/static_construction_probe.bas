' Project: fb-linter static construction tests
' File: static_construction_probe.bas
' Purpose: Distinguish runtime construction from constructor-free static values.
' Responsibilities: Explicit/generated constructors, arrays and storage owners.
' This file intentionally does NOT execute or rely on constructor name spelling.
#lang "fb"

Type PlainRecord
    Value As Integer
End Type

Type ActiveRecord
    Value As Integer
    Declare Constructor()
    Declare Constructor(ByVal InitialValue As Integer)
    Declare Constructor(ByRef SourceValue As Const ActiveRecord)
End Type
Constructor ActiveRecord()
    Value = 1
End Constructor
Constructor ActiveRecord(ByVal InitialValue As Integer)
    Value = InitialValue
End Constructor
Constructor ActiveRecord(ByRef SourceValue As Const ActiveRecord)
    Value = SourceValue.Value
End Constructor

Type GeneratedRecord
    InnerValue As ActiveRecord
End Type

Type ManagedRecord
    TextValue As String
End Type

Type VirtualRecord Extends Object
    Value As Integer
End Type

Dim Shared As ActiveRecord GlobalDefault
Dim Shared As ActiveRecord GlobalExplicit = ActiveRecord(3)
Dim Shared As ActiveRecord GlobalCopy = GlobalDefault
Static As ActiveRecord ModuleStatic
Dim Shared GlobalArray(1 To 3) As ActiveRecord
Dim Shared As GeneratedRecord GeneratedGlobal
Dim Shared As ManagedRecord ManagedGlobal
Dim Shared As VirtualRecord VirtualGlobal
Dim Shared As PlainRecord PlainGlobal = (2)
Dim Shared As ActiveRecord SkippedGlobal = Any
Dim Shared As ActiveRecord Ptr PointerGlobal
Dim As ActiveRecord AutomaticModuleValue

Namespace OuterScope
    Dim Shared As ActiveRecord NamespaceGlobal
End Namespace

Type MemberContainer
    MemberValue As Integer
    Static As ActiveRecord PersistentMember
End Type
Dim As ActiveRecord MemberContainer.PersistentMember

Sub LocalControls()
    Static As ActiveRecord LocalStatic
    Dim As ActiveRecord LocalAutomatic
End Sub

Sub StaticRoutineControls() Static
    Dim As ActiveRecord RoutineStatic
End Sub

Scope
    Static As ActiveRecord ScopeStatic
End Scope

' end of static_construction_probe.bas
