' Project: fb-linter special member policy boundaries
' File: member_boundaries.bas
' Purpose: Exercise copy modes, declaration-only members and macro records.
' Responsibilities: Independent type sites and deliberately quiet interfaces.
' This file intentionally does NOT execute undefined source declarations.
#lang "fb"

Type BothCopyConstructors ' SPECIAL: BothCopyConstructors
    Value As Long
    Declare Constructor(ByRef As BothCopyConstructors)
    Declare Constructor(ByRef As Const BothCopyConstructors)
End Type
Constructor BothCopyConstructors(ByRef Other As BothCopyConstructors)
    Value = Other.Value
End Constructor
Constructor BothCopyConstructors(ByRef Other As Const BothCopyConstructors)
    Value = Other.Value
End Constructor

Type DeclarationOnly ' SPECIAL: DeclarationOnly
    Value As Long
    Declare Destructor()
End Type

Type AllDeclarations
    Value As Long
    Declare Constructor(ByRef As Const AllDeclarations)
    Declare Operator Let(ByRef As Const AllDeclarations)
    Declare Destructor()
End Type

Type PrivateCopy ' SPECIAL: PrivateCopy
    Value As Long
Private:
    Declare Constructor(ByRef As Const PrivateCopy)
End Type

Type NonCopyOperator
    Value As Long
    Declare Operator Let(ByVal As Long)
End Type
Operator NonCopyOperator.Let(ByVal Other As Long)
    Value = Other
End Operator

Type FullBase
    Value As Long
    Declare Constructor()
    Declare Constructor(ByRef As Const FullBase)
    Declare Operator Let(ByRef As Const FullBase)
    Declare Destructor()
End Type
Constructor FullBase()
End Constructor
Constructor FullBase(ByRef Other As Const FullBase)
    Value = Other.Value
End Constructor
Operator FullBase.Let(ByRef Other As Const FullBase)
    Value = Other.Value
End Operator
Destructor FullBase()
End Destructor

Type InheritedGenerated Extends FullBase
    ExtraValue As Long
End Type
Type DerivedDestructor Extends FullBase ' SPECIAL: DerivedDestructor
    Declare Destructor()
End Type
Destructor DerivedDestructor()
End Destructor

Type AliasValue As AliasTarget
Type AliasTarget ' SPECIAL: AliasTarget
    Value As Long
    Declare Constructor(ByRef As Const AliasValue)
End Type
Constructor AliasTarget(ByRef Other As Const AliasValue)
    Value = Other.Value
End Constructor

#Define MEMBER_TYPE_NAME GeneratedName
Type MEMBER_TYPE_NAME ' SPECIAL: MEMBER_TYPE_NAME
    Value As Long
    Declare Destructor()
End Type

#Macro DEFINE_WHOLE_TYPE(TypeName)
    Type TypeName
        Value As Long
        Declare Destructor()
    End Type
#EndMacro
DEFINE_WHOLE_TYPE(MacroRecord)

' end of member_boundaries.bas
