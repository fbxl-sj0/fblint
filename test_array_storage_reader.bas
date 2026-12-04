' Project: fb-linter regression tests
' File: test_array_storage_reader.bas
' Purpose: Exercise the production reader's original array storage contract.
' Responsibilities: Exact group counts and rejection of incomplete snapshots.
' This file intentionally does NOT infer findings from source spelling.

#Include "test_array_guard_reader.bas"
#Include "test_if_chain_reader.bas"
#Include "test_nested_boolean_reader.bas"
#Include "test_if_arm_reader.bas"
#Include "test_equivalent_branch_reader.bas"
#Include "test_assignment_input_reader.bas"
#Include "test_assignment_storage_reader.bas"
If Left(Command(2), 6) = "guard-" Then RunArrayGuardReader()
If Left(Command(2), 6) = "chain-" Then RunIfChainReader()
If Left(Command(2), 7) = "nested-" Then RunNestedBooleanReader()
If Left(Command(2), 5) = "arms-" Then RunIfArmReader()
If Left(Command(2), 6) = "equiv-" Then RunEquivalentBranchReader()
If Left(Command(2), 7) = "assign-" Then RunAssignmentInputReader()
If Left(Command(2), 8) = "storage-" Then RunAssignmentStorageReader()

Dim As String StorageModel = Command(1), StorageMode = Command(2), StorageTypes()
Dim As LongInt StorageIds(), StorageFields, StorageVariables, StorageRoots, StorageRow
InitializeOptions
Options.SemanticAnalysis = -1: Options.RequireSemantic = -1: Options.Profile = "strict"
FblintSemanticAuthoritative = -1
FblintSemanticCompilerVersion = FBLINT_SEMANTIC_AST_CODES_VERSION
FblintSemanticSchemaVersion = FBLINT_SEMANTIC_SCHEMA_V27
If FblintValidateSchema27Metadata(StorageModel, StorageTypes(), StorageIds()) = 0 Then
    If StorageMode = "reject-model" Then Print "Array storage reject-model passed": End 0
    Print "Array storage model rejected: "; Schema27Failure: End 2
End If
If StorageMode = "reject-model" Then Print "Array storage malformed model accepted": End 1
StorageRow = Schema27First("K")
Do While StorageRow > 0
    If Schema27Value(StorageRow, 3) = "array-storage-kind" Then
        If Schema27Value(StorageRow, 4) = "field" Then StorageFields += 1 Else StorageVariables += 1
    End If
    StorageRow = Schema27Rows(StorageRow).NextTag
Loop
StorageRow = Schema27First("H")
Do While StorageRow > 0
    If Schema27Value(StorageRow, 5) = "array-storage-root" Then StorageRoots += 1
    StorageRow = Schema27Rows(StorageRow).NextTag
Loop
If StorageFields <> ValLng(Command(3)) OrElse StorageVariables <> ValLng(Command(4)) OrElse _
   StorageRoots <> ValLng(Command(5)) Then
    Print "Array storage counts differ: "; StorageFields; StorageVariables; StorageRoots: End 1
End If
Print "Array storage reader passed"
End 0
' end of test_array_storage_reader.bas
