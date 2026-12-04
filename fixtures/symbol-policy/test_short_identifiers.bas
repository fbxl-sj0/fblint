' Project: fb-linter regression fixtures
' File: test_short_identifiers.bas
' Purpose: Separate minimum identifier length from ambiguous I/L/O spelling.
' Responsibilities: Binding kinds, exemptions, prototypes and inherited names.
' This file intentionally does NOT rename declarations or enable restriction rules.
#lang "fb"
Namespace Q ' EXPECT: FBL-NAME-006@Q
Type A As Integer ' EXPECT: FBL-NAME-006@A
Enum E Explicit ' EXPECT: FBL-NAME-006@E
    v = 1 ' EXPECT: FBL-NAME-006@v
End Enum
Const k As Integer = 2 ' EXPECT: FBL-NAME-006@k
Dim Shared a As Integer ' EXPECT: FBL-NAME-006@a
Dim Shared i As Integer
Dim Shared _b As Integer
Type T Extends Object ' EXPECT: FBL-NAME-006@T
    b As Integer ' EXPECT: FBL-NAME-006@b
    Declare Virtual Sub q(ByVal v As Integer) ' EXPECT: FBL-NAME-006@q; EXPECT: FBL-NAME-006@v
End Type
Sub T.q(ByVal v As Integer) ' EXPECT: FBL-NAME-006@q; EXPECT: FBL-NAME-006@v
End Sub
Type ChildSame Extends T
    Declare Sub q(ByVal v As Integer) Override
End Type
Sub ChildSame.q(ByVal v As Integer)
End Sub
Type ChildRenamed Extends T
    Declare Sub q(ByVal b As Integer) Override ' EXPECT: FBL-NAME-006@b
End Type
Sub ChildRenamed.q(ByVal b As Integer) ' EXPECT: FBL-NAME-006@b
End Sub
Type AbstractBase Extends Object
    Declare Abstract Sub q(ByVal v As Integer) ' EXPECT: FBL-NAME-006@q; EXPECT: FBL-NAME-006@v
End Type
Type AbstractChild Extends AbstractBase
    Declare Sub q(ByVal v As Integer) Override
End Type
Sub AbstractChild.q(ByVal v As Integer)
End Sub
Declare Sub AnotherInterface(ByVal v As Integer) ' EXPECT: FBL-NAME-006@v
Sub AnotherInterface(ByVal namedValue As Integer)
End Sub
Declare Sub z Cdecl Alias "external_z"(ByVal v As Integer)
Sub Calculate()
    For f As Integer = 0 To 1 ' EXPECT: FBL-NAME-006@f
        Dim b As Integer ' EXPECT: FBL-NAME-006@b
    Next
End Sub
End Namespace
' end of test_short_identifiers.bas
