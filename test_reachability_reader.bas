' Project: fb-linter regression tests
' File: test_reachability_reader.bas
' Purpose: Exercise the production graph and no-return summaries directly.
' Responsibilities: Repeatability, bounded work and source-owned reports.
' This file intentionally does NOT substitute a separate reachability engine.
#Lang "fb"
#Include Once "test_fixture_symbol_classes.bi"
#Include Once "test_fixture_semantic_timing.bi"
Const FBLINT_MAX_SEMANTIC_SYMBOL_TYPES As LongInt = 250000
Const FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES As LongInt = 1000000
Const FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS As LongInt = 1024
Const FBLINT_SEMANTIC_MAX_INTEGER As LongInt = 4294967295
Const DECIMAL_RADIX As Integer = 10
#Include "src/fb_linter_semantic_wire.bi"
#Include "src/fb_linter_semantic_schema20.bi"
#Include "src/fb_linter_semantic_schema27.bi"
#Include "src/fb_linter_empty_bodies.bi"
#Include "src/fb_linter_reachability.bi"

Dim As String LatestTypes(), FailureText
Dim As String ModelPath = Command(1)
Dim As String ModeText = Command(2)
Dim As LongInt CanonicalIds(), BlockCount, WorkLeft, Reachable(), DeadStatements(), DeadCount, LoopHeaders(), LoopCount
Dim As LongInt FirstDead(), FirstLoops(), InitialDeadCount, InitialLoopCount
Dim As UByte UnknownPhases(), NoReturnProcedures()
Dim As CompilerControlBlock Blocks()
If FblintValidateSchema27Metadata(ModelPath, LatestTypes(), CanonicalIds()) = 0 Then End 2
For Pass As Integer = 1 To 2
    If IndexCompilerControlFlow(Blocks(), BlockCount, WorkLeft, FailureText) = 0 Then Print FailureText: End 1
    If Len(ModeText) > 0 Then
        Select Case ModeText
        Case "statement-budget": Schema27TagCounts(Schema27Tag("ST")) = REACHABILITY_STATEMENT_LIMIT + 1
        Case "phase-budget": Schema27TagCounts(Schema27Tag("PH")) = REACHABILITY_STATEMENT_LIMIT + 1
        Case "block-budget": Schema27TagCounts(Schema27Tag("BLK")) = REACHABILITY_STATEMENT_LIMIT + 1
        Case "work-budget": WorkLeft = 0
        Case Else: End 1
        End Select
        If ApplyCompilerNoReturnCalls(Blocks(), BlockCount, Reachable(), UnknownPhases(), _
           NoReturnProcedures(), WorkLeft) <> 0 Then End 1
        Print "Reachability budget rejected."
        End 0
    End If
    If ApplyCompilerNoReturnCalls(Blocks(), BlockCount, Reachable(), UnknownPhases(), _
       NoReturnProcedures(), WorkLeft) = 0 Then End 1
    If CollectUnreachableStatements(Blocks(), BlockCount, Reachable(), UnknownPhases(), _
       DeadStatements(), DeadCount, WorkLeft) = 0 Then End 1
    If CollectNonrepeatingLoops(Blocks(), BlockCount, Reachable(), UnknownPhases(), LoopHeaders(), LoopCount, WorkLeft) = 0 Then End 1
    If Pass = 1 Then
        InitialDeadCount = DeadCount: InitialLoopCount = LoopCount
        ReDim FirstDead(0 To DeadCount)
        ReDim FirstLoops(0 To LoopCount)
        For Slot As LongInt = 1 To DeadCount
            FirstDead(Slot) = DeadStatements(Slot)
            Print "DEAD|"; Schema27Number(DeadStatements(Slot), 13)
        Next Slot
        For Slot As LongInt = 1 To LoopCount
            FirstLoops(Slot) = LoopHeaders(Slot)
            Print "ONCE|"; Schema27Number(LoopHeaders(Slot), 13)
        Next Slot
    Else
        If DeadCount <> InitialDeadCount OrElse LoopCount <> InitialLoopCount Then End 1
        For Slot As LongInt = 1 To DeadCount
            If FirstDead(Slot) <> DeadStatements(Slot) Then End 1
        Next Slot
        For Slot As LongInt = 1 To LoopCount
            If FirstLoops(Slot) <> LoopHeaders(Slot) Then End 1
        Next Slot
    End If
Next Pass
Print "Repeated reachability and no-return proofs agree."
End 0
' end of test_reachability_reader.bas
