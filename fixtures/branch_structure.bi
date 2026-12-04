' Project: fb-linter regression tests
' File: branch_structure.bi
' Purpose: Exercise included compiler-owned branch structure.
' Responsibilities: An independently reviewed nested-condition site.
' This file intentionally does NOT provide production helpers.
#Pragma Once
Sub IncludedBranchStructure(ByVal LeftValue As Integer, ByVal RightValue As Integer)
    If LeftValue Then ' EXPECT: 033@If
        If RightValue Then
            Print LeftValue + RightValue
        End If
    End If
End Sub
' end of branch_structure.bi
