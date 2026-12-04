' Project: fb-linter array type qualification
' File: test-compiler-array-types.bas
' Purpose: Exercise the production reader without compiling the full linter.
' Responsibilities: Validate production type resolution and enforce atomic refusal.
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

Dim As String ModelPath = Command(1), Expected = Command(2), LatestTypes()
Dim As LongInt CanonicalIds()
Dim As Integer Accepted = FblintValidateSchema27Metadata(ModelPath, LatestTypes(), CanonicalIds())
If (Accepted <> 0) <> (Expected = "valid") Then
    Print "MODEL_TYPE_FAILURE "; Schema27Failure: End 1
End If
If Accepted = 0 Then
    If Schema27FactsComplete OrElse Schema27RowCount Then End 1
    Print "MODEL_TYPE_REFUSAL_PASS"
Else
    Print "MODEL_TYPE_PASS"
End If
' end of test-compiler-array-types.bas
