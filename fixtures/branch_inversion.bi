' Project: fb-linter conditional policy tests
' File: branch_inversion.bi
' Purpose: Supply included physical If/Else sites for inversion advice.
' Responsibilities: Source ownership, suppression and continued conditions.
' This file intentionally does NOT contain macros or declaration-name fixtures.
#Ifndef BRANCH_INVERSION_FIXTURE_BI
#Define BRANCH_INVERSION_FIXTURE_BI
Sub IncludedInversion(ByVal HeaderFlag As Boolean, ByVal HeaderNumber As Integer)
    If Not HeaderFlag Then ' EXPECT-INVERT
        Print "header false"
    Else
        Print "header true"
    End If
    If Not _
        (HeaderNumber = 17) Then ' EXPECT-INVERT-CONTINUED
        Print "header different"
    Else
        Print "header equal"
    End If
    If Not HeaderFlag Then ' EXPECT-INVERT-SUPPRESSED; fblint: disable-line FBL-BOOL-035
        Print "suppressed"
    Else
        Print "other"
    End If
End Sub
#EndIf
' end of branch_inversion.bi
