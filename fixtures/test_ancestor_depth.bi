' Project: fb-linter regression fixtures
' File: test_ancestor_depth.bi
' Purpose: Supply an included hierarchy with exact threshold controls.
' Responsibilities: Canonical bases, aliases, namespaces and suppressions.
' This file intentionally does NOT implement a second inheritance parser.

#Ifndef TEST_ANCESTOR_DEPTH_BI
#Define TEST_ANCESTOR_DEPTH_BI

Namespace AncestorFixture
    Type Root
        Value As Integer
    End Type
    Type Level1 Extends Root ' DEPTH: 1@Level1
    End Type
    Type Level2 Extends Level1 ' DEPTH: 2@Level2
    End Type
    Type Level3 Extends Level2 ' DEPTH: 3@Level3
    End Type
    Type Level4 Extends Level3 ' DEPTH: 4@Level4
    End Type
    Type Level5 Extends Level4 ' DEPTH: 5@Level5
    End Type
    Type Level6 Extends Level5 ' DEPTH: 6@Level6
    End Type
    Type Level7 Extends Level6 ' DEPTH: 7@Level7
    End Type
    Type Alias7 As Level7
    ' This deliberate exception tests an included-header suppression.
    ' fblint: disable-next-line FBL-DESIGN-006
    Type Suppressed8 Extends Alias7 ' SUPPRESSED-DEPTH: 8@Suppressed8
    End Type
End Namespace

#EndIf
' end of test_ancestor_depth.bi
