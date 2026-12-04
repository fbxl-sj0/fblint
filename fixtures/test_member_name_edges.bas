' Project: fb-linter member naming boundary qualification
' File: test_member_name_edges.bas
' Purpose: Cover qualified static definitions and accepted keyword fields.
' Responsibilities: Exact declared names and native enum/member distinctions.
' This file intentionally does NOT expose a foreign ABI or execute methods.
#Lang "fb"

Type MemberRecord
    Static sharedCase As Long
    nAmE As Long
    pRinT As Long
    Enum Choice
        enumCase
    End Enum
    Const constantCase = 1
    Const enumConstantCase As Choice = enumCase
End Type
Dim Shared MemberRecord.sharedCase As Long

' end of test_member_name_edges.bas
