' Project: fb-linter formal name regressions
' File: overrides.bas
' Purpose: Exercise original names in exact virtual interface slots.
' Responsibilities: Renames, dummy names, inherited methods and unrelated overloads.
' This file intentionally does NOT turn positional calls into keyword calls.
#Lang "fb"
Type NameBase Extends Object
    Declare Abstract Sub Work(ByVal SourceValue As Long)
    Declare Abstract Sub DummyBase(ByVal _original As Long)
    Declare Abstract Sub DummyChild(ByVal OriginalValue As Long)
    Declare Abstract Sub CaseOnly(ByVal OriginalValue As Long)
    Declare Abstract Sub PrefixOnly(ByVal OriginalValue As Long)
    Declare Abstract Sub MissingName(ByVal As Long)
    Declare Abstract Sub UnusedName(ByVal unused_value As Long)
    Declare Abstract Sub DummySuffix(ByVal OriginalValue As Long)
End Type
Type NameChild Extends NameBase
    Declare Abstract Sub Work(ByVal DifferentValue As Long) Override ' EXPECT: FBL-API-015@DifferentValue
    Declare Abstract Sub DummyBase(ByVal CurrentValue As Long) Override ' NO-DUMMY: FBL-API-015@CurrentValue
    Declare Abstract Sub DummyChild(ByVal dummy_value As Long) Override ' NO-DUMMY: FBL-API-015@dummy_value
    Declare Abstract Sub CaseOnly(ByVal originalvalue As Long) Override
    Declare Abstract Sub PrefixOnly(ByVal InOriginalValue As Long) Override ' EXPECT: FBL-API-015@InOriginalValue
    Declare Abstract Sub MissingName(ByVal ActualValue As Long) Override
    Declare Abstract Sub UnusedName(ByVal ActualValue As Long) Override ' NO-DUMMY: FBL-API-015@ActualValue
    Declare Abstract Sub DummySuffix(ByVal not_dummy As Long) Override ' EXPECT: FBL-API-015@not_dummy
End Type
Type NameIntermediate Extends NameBase
End Type
Type NameGrandchild Extends NameIntermediate
    Declare Abstract Sub Work(ByVal LaterValue As Long) Override ' EXPECT: FBL-API-015@LaterValue
End Type
Type SeparateNames Extends NameBase
    Declare Sub Work Overload(ByVal DifferentValue As Long, ByVal OtherValue As Long)
End Type
' end of overrides.bas
