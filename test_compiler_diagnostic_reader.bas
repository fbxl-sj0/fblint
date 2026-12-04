' Project: fb-linter regression tests
' File: test_compiler_diagnostic_reader.bas
' Purpose: Exercise the production diagnostic reader with runtime checking.
' Responsibilities: Acceptance, retained observations and rejection cleanup.
' This file intentionally does NOT implement a second protocol validator.
#lang "fb"
Const FBLINT_MAX_SEMANTIC_SYMBOL_TYPES As LongInt = FBLINT_TEST_SYMBOL_LIMIT
Const FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES As LongInt = 1000000
Const FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS As LongInt = FBLINT_TEST_PARAMETER_LIMIT
Const FBLINT_SEMANTIC_MAX_INTEGER As LongInt = FBLINT_TEST_INTEGER_LIMIT
Const FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM As LongInt = FBLINT_TEST_PARAM_CLASS
Const FBLINT_SEMANTIC_AST_CODES_VERSION As String = "1.20.4"
Const DECIMAL_RADIX As Integer = 10
#include "src/fb_linter_semantic_wire.bi"
#include "src/fb_linter_semantic_schema20.bi"

' The oracle supplies the same absolute root spelling used by FBC. Path
' canonicalization belongs to the linter's source layer, outside this test.
Function ComparablePath(ByRef PathText As String) As String
    Return PathText
End Function
#include "src/fb_linter_compiler_diagnostics.bi"

Dim As String ArtifactPath = Command(1)
Dim As String RootPath = Command(2)
Dim As String Expected = Command(3)
Dim As Integer CompilerExitCode = ValInt(Command(4))
If Len(ArtifactPath) = 0 OrElse Len(RootPath) = 0 OrElse _
   (Expected <> "valid" AndAlso Expected <> "invalid") Then End 2
Dim As Integer Accepted = LoadCompilerDiagnostics(ArtifactPath, RootPath, CompilerExitCode)
If (Accepted <> 0) <> (Expected = "valid") Then Print "Unexpected diagnostic acceptance": End 1
If Accepted Then
    If CompilerDiagnosticsComplete = 0 OrElse CompilerDiagnosticsRoot <> RootPath Then End 1
    If Len(Command(5)) Then
        If (CompilerDiagnosticsSignatureMismatchesComplete <> 0) <> (Command(5) = "available") Then End 1
    End If
    If Len(Command(6)) Then
        If (CompilerDiagnosticsVariableCaseCollisionsComplete <> 0) <> (Command(6) = "available") Then End 1
    End If
    If Len(Command(7)) Then
        If (CompilerDiagnosticsUnclosedProceduresComplete <> 0) <> (Command(7) = "available") Then End 1
    End If
    If Len(Command(8)) Then
        If (CompilerDiagnosticsErrorResumeSyntaxComplete <> 0) <> (Command(8) = "available") Then End 1
    End If
    If Len(Command(9)) Then
        If (CompilerDiagnosticsSuffixAsConflictsComplete <> 0) <> (Command(9) = "available") Then End 1
    End If
Else
    If CompilerDiagnosticsComplete OrElse CompilerDiagnosticsSignatureMismatchesComplete OrElse _
       CompilerDiagnosticsVariableCaseCollisionsComplete OrElse CompilerDiagnosticsUnclosedProceduresComplete OrElse _
       CompilerDiagnosticsErrorResumeSyntaxComplete OrElse CompilerDiagnosticsSuffixAsConflictsComplete OrElse _
       CompilerDiagnosticCount <> 0 OrElse UBound(CompilerDiagnostics) >= 0 Then End 1
End If
End 0
' end of test_compiler_diagnostic_reader.bas
