' Project: fb-linter regression tests
' File: test_compiler_diagnostic_rule_contract.bas
' Purpose: Exercise fail-closed FBL310 publication with synthetic records.
' Responsibilities: Record preflight, atomic refusal and message ownership.
' This file intentionally does NOT parse diagnostic artifacts or invoke FBC.
#lang "fb"

Const CONSTRUCT_METRIC_POSITION_LIMIT As LongInt = &H7FFFFFFF
Const SEVERITY_WARNING As Integer = 2

Type TestOptions
    SemanticAnalysis As Integer
    RequireSemantic As Integer
End Type

Type CompilerDiagnostic
    SeverityText As String
    KindText As String
    SourcePath As String
    MessageText As String
    DetailText As String
    CustomText As String
    Code As LongInt
    SourceLine As LongInt
    PhysicalLine As LongInt
    PhysicalColumn As LongInt
    PhysicalPoint As Integer
End Type

Dim Shared Options As TestOptions
Dim Shared CompilerDiagnostics() As CompilerDiagnostic
Dim Shared As LongInt CompilerDiagnosticCount
Dim Shared As Integer CompilerDiagnosticsSignatureMismatchesComplete
Dim Shared As Integer CompilerDiagnosticsVariableCaseCollisionsComplete
Dim Shared As Integer CompilerDiagnosticsUnclosedProceduresComplete
Dim Shared As Integer CompilerDiagnosticsErrorResumeSyntaxComplete
Dim Shared As Integer CompilerDiagnosticsSuffixAsConflictsComplete
Dim Shared As Integer CompilerDiagnosticsComplete
Dim Shared As String CompilerDiagnosticsRoot
Dim Shared As LongInt SelectedRuleCount
Dim Shared As String SelectedRuleText
Dim Shared As LongInt FailureCount, FindingCount
Dim Shared As String LastFailure, LastRule, LastMessage

' -------------------------------------------------------------------------
' Production integration stubs
' -------------------------------------------------------------------------

Function RuleIsEnabled(ByRef RuleId As String, ByRef CategoryText As String) As Integer
    Return (UCase(RuleId) = UCase(SelectedRuleText))
End Function

Function SourceReadPath(ByRef FilePath As String) As String
    Return FilePath
End Function

Function ComparablePath(ByRef FilePath As String) As String
    Return UCase(FilePath)
End Function

Sub RecordAnalysisFailure(ByRef MessageText As String)
    FailureCount += 1
    LastFailure = MessageText
End Sub

Sub ConstantReportAt(ByRef SourcePath As String, ByVal LineNumber As LongInt, _
    ByVal ColumnNumber As LongInt, ByRef RuleId As String, ByRef MessageText As String, _
    ByRef CategoryText As String = "bool", ByVal Severity As Integer = SEVERITY_WARNING)
    FindingCount += 1
    LastRule = RuleId
    LastMessage = MessageText
End Sub

#include "src/fb_linter_compiler_diagnostic_rules.bi"

' -------------------------------------------------------------------------
' Synthetic diagnostic cases
' -------------------------------------------------------------------------

Sub ResetCase(ByRef RuleText As String, ByVal RecordCount As LongInt)
    Options.SemanticAnalysis = -1
    Options.RequireSemantic = -1
    SelectedRuleText = RuleText
    SelectedRuleCount = 1
    CompilerDiagnosticsComplete = -1
    CompilerDiagnosticsSignatureMismatchesComplete = -1
    CompilerDiagnosticsVariableCaseCollisionsComplete = -1
    CompilerDiagnosticsUnclosedProceduresComplete = -1
    CompilerDiagnosticsErrorResumeSyntaxComplete = -1
    CompilerDiagnosticsSuffixAsConflictsComplete = -1
    CompilerDiagnosticsRoot = "C:\case.bas"
    CompilerDiagnosticCount = RecordCount
    ReDim CompilerDiagnostics(0 To RecordCount - 1)
    FailureCount = 0
    FindingCount = 0
    LastFailure = ""
    LastRule = ""
    LastMessage = ""
End Sub

Sub SetUndefinedName(ByVal Slot As LongInt, ByRef NameText As String, _
    ByVal HasPhysicalPoint As Integer = -1)
    With CompilerDiagnostics(Slot)
        .SeverityText = "error"
        .Code = 42
        .SourcePath = CompilerDiagnosticsRoot
        .SourceLine = 3
        .PhysicalPoint = HasPhysicalPoint
        .PhysicalLine = IIf(HasPhysicalPoint, 3, 0)
        .PhysicalColumn = 0
        .DetailText = NameText
    End With
End Sub

Sub RequireCase(ByVal ConditionValue As Integer, ByRef FailureText As String)
    If ConditionValue = 0 Then Print FailureText: End 1
End Sub

Dim As String Scenario = LCase(Command(1))
Dim As String RootPath = "C:\case.bas"
Dim As String NameText

Select Case Scenario
Case "valid"
    ResetCase "FBL310", 1
    NameText = "MissingSemanticName"
    SetUndefinedName 0, NameText
    RunCompilerDiagnosticChecks RootPath
    RequireCase FindingCount = 1 AndAlso FailureCount = 0, "valid record was not published"
    RequireCase LastRule = "FBL310", "valid record used the wrong rule"
    RequireCase LastMessage = "compiler could not resolve 'MISSINGSEMANTICNAME' in its active declaration scope.", _
        "valid record lost its compiler-owned spelling"
Case "missing-point"
    ResetCase "FBL310", 2
    NameText = "FirstName": SetUndefinedName 0, NameText
    NameText = "SecondName": SetUndefinedName 1, NameText, 0
    RunCompilerDiagnosticChecks RootPath
    RequireCase FindingCount = 0 AndAlso FailureCount = 1, "missing point did not refuse atomically"
    RequireCase InStr(LastFailure, "point is unavailable") > 0, "missing point used the wrong refusal"
Case "empty-name"
    ResetCase "FBL310", 2
    NameText = "FirstName": SetUndefinedName 0, NameText
    NameText = "": SetUndefinedName 1, NameText
    RunCompilerDiagnosticChecks RootPath
    RequireCase FindingCount = 0 AndAlso FailureCount = 1, "empty spelling did not refuse atomically"
    RequireCase InStr(LastFailure, "spelling is unavailable") > 0, "empty spelling used the wrong refusal"
Case "long-name"
    ResetCase "FBL310", 2
    NameText = "FirstName": SetUndefinedName 0, NameText
    NameText = String(129, "A"): SetUndefinedName 1, NameText
    RunCompilerDiagnosticChecks RootPath
    RequireCase FindingCount = 0 AndAlso FailureCount = 1, "long spelling did not refuse atomically"
    RequireCase InStr(LastFailure, "spelling is unavailable") > 0, "long spelling used the wrong refusal"
Case "escape-name"
    ResetCase "FBL310", 2
    NameText = "FirstName": SetUndefinedName 0, NameText
    NameText = "Bad" + Chr(27) + "Name": SetUndefinedName 1, NameText
    RunCompilerDiagnosticChecks RootPath
    RequireCase FindingCount = 0 AndAlso FailureCount = 1, "escape spelling did not refuse atomically"
    RequireCase InStr(LastFailure, "spelling is unsafe") > 0, "escape spelling used the wrong refusal"
Case "delete-name"
    ResetCase "FBL310", 2
    NameText = "FirstName": SetUndefinedName 0, NameText
    NameText = "Bad" + Chr(127) + "Name": SetUndefinedName 1, NameText
    RunCompilerDiagnosticChecks RootPath
    RequireCase FindingCount = 0 AndAlso FailureCount = 1, "delete spelling did not refuse atomically"
    RequireCase InStr(LastFailure, "spelling is unsafe") > 0, "delete spelling used the wrong refusal"
Case "unrelated-selection"
    ResetCase "FBL-STR-003", 2
    With CompilerDiagnostics(0)
        .SeverityText = "error"
        .KindText = "line-input-unknown-buffer-capacity"
        .SourcePath = CompilerDiagnosticsRoot
        .PhysicalPoint = -1
        .PhysicalLine = 8
        .PhysicalColumn = 4
    End With
    NameText = "Bad" + Chr(27) + "Name": SetUndefinedName 1, NameText, 0
    RunCompilerDiagnosticChecks RootPath
    RequireCase FindingCount = 1 AndAlso FailureCount = 0, "FBL310 preflight escaped its selection boundary"
    RequireCase LastRule = "FBL-STR-003", "unrelated selection used the wrong rule"
Case "no-match"
    ResetCase "FBL310", 1
    With CompilerDiagnostics(0)
        .SeverityText = "warning"
        .Code = 42
        .SourcePath = CompilerDiagnosticsRoot
        .DetailText = "WarningOnly"
    End With
    RunCompilerDiagnosticChecks RootPath
    RequireCase FindingCount = 0 AndAlso FailureCount = 0, "non-error code 42 was treated as an unresolved name"
Case Else
    Print "unknown scenario": End 2
End Select

Print "PASS "; Scenario
End 0
' end of test_compiler_diagnostic_rule_contract.bas
