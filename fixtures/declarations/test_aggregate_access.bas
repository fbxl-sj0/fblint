' Project: fb-linter aggregate access regression
' File: test_aggregate_access.bas
' Purpose: Exercise complete accepted visibility sections and their owners.
' Responsibilities: Nested types, macros, inline sections and active branches.
' This file intentionally does NOT execute member-access examples.
#Lang "fb"
#Define PUBLIC_SECTION Public:
Type AccessOwner
    Public:
    ValueOne As Long
    PUBLIC_SECTION ' EXPECT: FBL-DECL-029@PUBLIC_SECTION
    Public: ValueTwo As Long ' EXPECT: FBL-DECL-029@Public
    Private:
    PrivateValue As Long
    Private: ' EXPECT: FBL-DECL-029@Private
    Protected:
    ProtectedValue As Long
    Protected: ' EXPECT: FBL-DECL-029@Protected
    Public:
    Type NestedOwner
        Public:
        NestedValue As Long
        Public: ' EXPECT: FBL-DECL-029@Public
    End Type
    Union
        UnionOne As Long
        UnionTwo As Long
    End Union
    Public: ' EXPECT: FBL-DECL-029@Public
End Type
#If 1
Type ActiveOwner
    Public:
    ActiveValue As Long
    Public: ' EXPECT: FBL-DECL-029@Public
End Type
#Else
Type InactiveOwner
    Public:
    Public:
End Type
#EndIf
Type DefaultOwner
    DefaultValue As Long
    Public:
    Public: ' SUPPRESSED: FBL-DECL-029@Public; fblint: disable-line FBL-DECL-029; explicit API documentation control.
End Type
' end of test_aggregate_access.bas
