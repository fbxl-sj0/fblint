' Project: fb-linter special member policy fixtures
' File: special_members.bas
' Purpose: Mark incomplete source-declared rule-of-three interfaces.
' Responsibilities: All member combinations and compiler-generated quiet cases.
' This file intentionally does NOT execute the declared interfaces.
#lang "fb"

Type PlainValue
    Value As Long
End Type

Type OnlyDestructor ' SPECIAL: OnlyDestructor
    Value As Long
    Declare Destructor()
End Type
Destructor OnlyDestructor()
End Destructor

Type OnlyCopyConstructor ' SPECIAL: OnlyCopyConstructor
    Value As Long
    Declare Constructor(ByRef As Const OnlyCopyConstructor)
End Type
Constructor OnlyCopyConstructor(ByRef Other As Const OnlyCopyConstructor)
    Value = Other.Value
End Constructor

Type OnlyAssignment ' SPECIAL: OnlyAssignment
    Value As Long
    Declare Operator Let(ByRef As Const OnlyAssignment)
End Type
Operator OnlyAssignment.Let(ByRef Other As Const OnlyAssignment)
    Value = Other.Value
End Operator

Type ConstructorAssignment ' SPECIAL: ConstructorAssignment
    Value As Long
    Declare Constructor(ByRef As Const ConstructorAssignment)
    Declare Operator Let(ByRef As Const ConstructorAssignment)
End Type
Constructor ConstructorAssignment(ByRef Other As Const ConstructorAssignment)
    Value = Other.Value
End Constructor
Operator ConstructorAssignment.Let(ByRef Other As Const ConstructorAssignment)
    Value = Other.Value
End Operator

Type ConstructorDestructor ' SPECIAL: ConstructorDestructor
    Value As Long
    Declare Constructor(ByRef As Const ConstructorDestructor)
    Declare Destructor()
End Type
Constructor ConstructorDestructor(ByRef Other As Const ConstructorDestructor)
    Value = Other.Value
End Constructor
Destructor ConstructorDestructor()
End Destructor

Type AssignmentDestructor ' SPECIAL: AssignmentDestructor
    Value As Long
    Declare Operator Let(ByRef As Const AssignmentDestructor)
    Declare Destructor()
End Type
Operator AssignmentDestructor.Let(ByRef Other As Const AssignmentDestructor)
    Value = Other.Value
End Operator
Destructor AssignmentDestructor()
End Destructor

Type CompleteValue
    Value As Long
    Declare Constructor(ByRef As Const CompleteValue)
    Declare Operator Let(ByRef As Const CompleteValue)
    Declare Destructor()
End Type
Constructor CompleteValue(ByRef Other As Const CompleteValue)
    Value = Other.Value
End Constructor
Operator CompleteValue.Let(ByRef Other As Const CompleteValue)
    Value = Other.Value
End Operator
Destructor CompleteValue()
End Destructor

Type DefaultConstructorOnly
    Value As Long
    Declare Constructor()
End Type
Constructor DefaultConstructorOnly()
    Value = 7
End Constructor

Type GeneratedManaged
    Value As String
End Type

' end of special_members.bas
