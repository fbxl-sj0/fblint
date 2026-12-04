' Project: fb-linter selected-call provenance qualification
' File: test-selected-call-origins.bas
' Purpose: Exercise the production reader without compiling the full linter.
' Responsibilities: Project native calls and preserve genuine ambiguity refusal.
' This file intentionally does NOT implement a second wire-format reader.
#lang "fb"

Const FBLINT_MAX_SEMANTIC_SYMBOL_TYPES As LongInt = 250000
Const FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES As LongInt = 1000000
Const FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS As LongInt = 1024
Const FBLINT_SEMANTIC_MAX_INTEGER As LongInt = 4294967295
Const FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM As LongInt = 4
' Native FBC 1.20.4 symbol classes, matching the production metadata gate.
Const FBLINT_SEMANTIC_SYMBOL_CLASS_VAR As LongInt = 1
Const FBLINT_SEMANTIC_SYMBOL_CLASS_CONST As LongInt = 2
Const FBLINT_SEMANTIC_SYMBOL_CLASS_PROC As LongInt = 3
Const FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD As LongInt = 12
Const FBLINT_SEMANTIC_SYMBOL_CLASS_NAMESPACE As LongInt = 8
Const FBLINT_SEMANTIC_SYMBOL_CLASS_ENUM As LongInt = 9
Const FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT As LongInt = 10
Const FBLINT_SEMANTIC_SYMBOL_CLASS_CLASS As LongInt = 11
Const FBLINT_SEMANTIC_FBC_DATATYPE_ENUM As Integer = 10
Const DECIMAL_RADIX As Integer = 10

' The reader accumulates these optional phase counters in its owning host.
Dim Shared As Double TimingSemanticSchemaLoadSeconds, TimingSemanticTokenizeSeconds
Dim Shared As Double TimingSemanticSchemaGraphSeconds, TimingSemanticIdentitySeconds
Dim Shared As Double TimingSemanticGraphReferencesSeconds, TimingSemanticGraphNodesSeconds
Dim Shared As Double TimingSemanticGraphFlowSeconds

Function ElapsedTimerSeconds(ByVal StartedAt As Double) As Double
    Dim As Double Elapsed = Timer - StartedAt
    If Elapsed < 0.0 Then Elapsed += 86400.0
    Return Elapsed
End Function

Sub TraceLog(ByRef MessageText As String)
    Print "READER_TRACE "; MessageText
End Sub
#include "../src/fb_linter_semantic_wire.bi"
#include "../src/fb_linter_semantic_schema20.bi"
#include "../src/fb_linter_semantic_schema27.bi"
#include "../src/fb_linter_semantic_expression_facts.bi"


' The standalone host supplies the same bounded work interface as the linter.
Function SemanticValueSpendWork(ByRef WorkLeft As LongInt, ByVal Failure As String, _
    ByRef FailureText As String) As Integer
    If WorkLeft <= 0 Then FailureText = Failure: Return 0
    WorkLeft -= 1
    Return -1
End Function
#include "../src/fb_linter_semantic_native_calls.bi"

Dim As String ModelPath = Command(1), ModeText = Command(2), LatestTypes()
Dim As LongInt CanonicalIds(), WorkLeft = 8000000
If FblintValidateSchema27Metadata(ModelPath, LatestTypes(), CanonicalIds()) = 0 Then
    Print "MODEL_REFUSED "; Schema27Failure
    If ModeText = "invalid" AndAlso Schema27FactsComplete = 0 Then End 0
    End 1
End If
If ModeText = "invalid" Then End 1
Dim As SemanticCallIndex Calls
Dim As String FailureText
If ModeText = "budget" Then WorkLeft = 0
If SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 Then
    If ModeText = "budget" AndAlso Calls.Epoch = 0 Then Print "BUDGET_REFUSAL_PASS": End 0
    If ModeText = "index-invalid" AndAlso Calls.Epoch = 0 Then Print "INDEX_REFUSAL_PASS": End 0
    Print "INDEX_FAILURE "; FailureText: End 1
End If
If ModeText = "budget" Then End 1
Dim As Integer AmbiguousCount
For Slot As LongInt = 1 To Calls.NodeCount
    If Schema27Number(Calls.Nodes(Slot).RowIndex, 4) <> 9 Then Continue For
    If Calls.Nodes(Slot).SourceAmbiguous Then
        Dim As LongInt LocationRow
        If SemanticCallMappedTargetLocation(Calls, Slot, LocationRow, WorkLeft, FailureText) Then End 1
        AmbiguousCount += 1
    End If
    Print "CALL_SOURCE"; Chr(9); Schema27Number(Calls.Nodes(Slot).RowIndex, 1); Chr(9); _
        Calls.Nodes(Slot).ExpressionId; Chr(9); Calls.Nodes(Slot).SourceAmbiguous
Next Slot
If (AmbiguousCount > 0) <> (ModeText = "ambiguous") Then End 1
Print "CALL_INDEX_PASS"; Chr(9); AmbiguousCount
' end of test-selected-call-origins.bas
