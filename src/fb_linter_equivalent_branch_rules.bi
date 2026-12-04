' Project: fb-linter
' File: fb_linter_equivalent_branch_rules.bi
' Purpose: Preserve conditional policy dispatch and exact original IF arm sites.
' Responsibilities: Shared AST tags, length-prefixed keys, original arm markers and dispatch.
' This file intentionally does NOT infer branches or values from source text,
' compare declarations or offer an automatic control-flow rewrite.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_EQUIVALENT_BRANCH_RULES_BI
#Define FB_LINTER_EQUIVALENT_BRANCH_RULES_BI

' Shared native comparers retain these compiler AST tag identities.
Const EQUIVALENT_BRANCH_NODE_ASSIGN As LongInt = 2
Const EQUIVALENT_BRANCH_NODE_ADDROF As LongInt = 6
Const EQUIVALENT_BRANCH_NODE_INDEX As LongInt = 18
Const EQUIVALENT_BRANCH_NODE_FIELD As LongInt = 19
Const EQUIVALENT_BRANCH_NODE_ARGUMENT As LongInt = 22
Const EQUIVALENT_BRANCH_NODE_OFFSET As LongInt = 23

Private Function EquivalentBranchPart(ByRef ValueText As String) As String
    Return LTrim(Str(Len(ValueText))) + ":" + ValueText
End Function

Private Function EquivalentBranchArmSite(ByRef Arm As IfArmInput, ByRef Site As FormalSpanFinding, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt LocationRow = Arm.LocationRow
    If Schema27Value(LocationRow, 11) <> "mapped" AndAlso Arm.MacroOriginRow > 0 Then
        Dim As String NameText
        If DeniedApiMacroSite(Schema27Number(Arm.MacroOriginRow, 3), LocationRow, NameText, WorkLeft, FailureText) = 0 Then Return 0
    End If
    Dim As LongInt SourceRow = Schema27Find("SRC", Schema27Value(LocationRow, 4))
    Dim As LongInt FileRow = Schema27Find("FILE", Schema27Value(SourceRow, 3))
    Dim As LongInt LineValue = Schema27Number(LocationRow, 5), ColumnValue = Schema27Number(LocationRow, 6)
    If Schema27Value(LocationRow, 11) <> "mapped" OrElse FileRow = 0 OrElse LineValue < 1 OrElse _
       LineValue > CONSTRUCT_METRIC_POSITION_LIMIT OrElse ColumnValue < 0 OrElse _
       ColumnValue >= CONSTRUCT_METRIC_POSITION_LIMIT Then
        FailureText = "equivalent branch ELSE has no physical reporting site": Return 0
    End If
    Site.Path = Schema27Value(FileRow, 2): Site.LineNumber = CInt(LineValue): Site.ColumnNumber = CInt(ColumnValue + 1)
    Return -1
End Function

Declare Sub RunBranchCloneBodyChecks(ByRef RootPath As String)

Sub RunEquivalentBranchChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse RuleIsEnabled("FBL-BOOL-009", "bool") = 0 Then Exit Sub
    RunBranchCloneBodyChecks RootPath
End Sub

#EndIf
' end of fb_linter_equivalent_branch_rules.bi
