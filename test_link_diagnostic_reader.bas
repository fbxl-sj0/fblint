' Project: fb-linter native link observations
' File: test_link_diagnostic_reader.bas
' Purpose: Exercise the production link reader with runtime checking.
' Responsibilities: Acceptance, retained facts and atomic rejection cleanup.
' This file intentionally does NOT implement a second protocol validator.
#lang "fb"
Const FBLINT_MAX_SEMANTIC_SYMBOL_TYPES As LongInt = 1000000
Const FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES As LongInt = 1000000
Const FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS As LongInt = 100000
Const FBLINT_SEMANTIC_MAX_INTEGER As LongInt = &h7FFFFFFFFFFFFFFFll
Const FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM As LongInt = 4
Const FBLINT_SEMANTIC_AST_CODES_VERSION As String = "1.20.4"
Const DECIMAL_RADIX As Integer = 10
#include "src/fb_linter_semantic_wire.bi"
#include "src/fb_linter_semantic_schema20.bi"

Function ComparablePath(ByRef PathText As String) As String
    Return PathText
End Function
#include "src/fb_linter_link_diagnostics.bi"

Dim As String ArtifactPath = Command(1), RootPath = Command(2), Expected = Command(3)
Dim As Long CompilerExitCode = ValInt(Command(4))
If Len(ArtifactPath) = 0 OrElse (Expected <> "valid" AndAlso Expected <> "invalid") Then End 2
Dim As Integer Accepted = LoadLinkDiagnostics(ArtifactPath, RootPath, CompilerExitCode)
If (Accepted <> 0) <> (Expected = "valid") Then Print "Unexpected link diagnostic acceptance": End 1
If Accepted Then
    If LinkDiagnosticsComplete = 0 OrElse LinkDiagnosticsRoot <> RootPath Then End 1
    Print "LINK-READER "; LinkDiagnosticModuleCount; " "; LinkDiagnosticSourceCount; " "; _
        LinkDiagnosticProcedureCount; " "; LinkDiagnosticCallbackCount
Else
    If LinkDiagnosticsComplete OrElse LinkDiagnosticModuleCount OrElse LinkDiagnosticSourceCount OrElse _
       LinkDiagnosticProcedureCount OrElse LinkDiagnosticCallbackCount OrElse UBound(LinkDiagnosticModules) >= 0 OrElse _
       UBound(LinkDiagnosticSources) >= 0 OrElse UBound(LinkDiagnosticProcedures) >= 0 OrElse UBound(LinkDiagnosticCallbacks) >= 0 Then End 1
End If
End 0
' end of test_link_diagnostic_reader.bas
