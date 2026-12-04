' Project: fb-linter declaration-policy tests
' File: test_declaration_policy.bi
' Purpose: Supply physical included declarations and compiler-owned members.
' Responsibilities: Alias/extern history, header visibility and empty fields.
' This file intentionally does NOT hide findings behind include guards.

Type TextAlias As String
Type TextAlias As String ' EXPECT: FBL-DECL-030@TextAlias
Extern RepeatValue As Long
Extern RepeatValue As Long ' EXPECT: FBL-DECL-030@RepeatValue

Type HeaderHolder
    Public:
    HeaderNumber As Long
    Public: ' EXPECT: FBL-DECL-029@Public
    HeaderText As String = "" ' EXPECT: FBL-DECL-031@HeaderText
End Type
' end of test_declaration_policy.bi
