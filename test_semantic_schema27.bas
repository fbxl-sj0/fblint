' Project: fb-linter regression tests
' File: test_semantic_schema27.bas
' Purpose: Exercise the production schema-27 reader with runtime checking.
' Responsibilities: Model acceptance, retained records and rejection cleanup.
' This file intentionally does NOT implement a second protocol validator.
#Lang "fb"

' The isolated reader has no application trace sink. Its failure stage is
' reported by the acceptance assertion below.
Sub TraceLog(ByRef MessageText As String)
End Sub

Const FBLINT_MAX_SEMANTIC_SYMBOL_TYPES As LongInt = FBLINT_TEST_SYMBOL_LIMIT
Const FBLINT_MAX_SEMANTIC_MODEL_IDENTITIES As LongInt = FBLINT_TEST_MODEL_IDENTITY_LIMIT
Const FBLINT_MAX_SEMANTIC_PROCEDURE_PARAMETERS As LongInt = FBLINT_TEST_PARAMETER_LIMIT
Const FBLINT_SEMANTIC_MAX_INTEGER As LongInt = FBLINT_TEST_INTEGER_LIMIT
Const FBLINT_SEMANTIC_SYMBOL_CLASS_VAR As LongInt = FBLINT_TEST_VARIABLE_CLASS
Const FBLINT_SEMANTIC_SYMBOL_CLASS_CONST As LongInt = FBLINT_TEST_CONSTANT_CLASS
Const FBLINT_SEMANTIC_SYMBOL_CLASS_PROC As LongInt = FBLINT_TEST_PROC_CLASS
Const FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM As LongInt = FBLINT_TEST_PARAM_CLASS
Const FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD As LongInt = FBLINT_TEST_FIELD_CLASS
Const FBLINT_SEMANTIC_SYMBOL_CLASS_ENUM As LongInt = FBLINT_TEST_ENUM_CLASS
Const FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT As LongInt = FBLINT_TEST_STRUCT_CLASS
Const FBLINT_SEMANTIC_FBC_DATATYPE_ENUM As LongInt = FBLINT_TEST_DATATYPE_ENUM
Const DECIMAL_RADIX As Integer = 10
#Include Once "test_fixture_semantic_timing.bi"
#Include "src/fb_linter_semantic_wire.bi"
#Include "src/fb_linter_semantic_schema20.bi"
#Include "src/fb_linter_semantic_schema27.bi"

Dim As String ModelPath = Command(1)
Dim As String Expected = Command(2)
Dim As String ExpectedFailure = Command(3)
Dim As String LatestTypes()
Dim As LongInt CanonicalIds()
If Len(ModelPath) = 0 OrElse (Expected <> "valid" AndAlso Expected <> "invalid") Then End 2
Dim As Integer Accepted = FblintValidateSchema27Metadata(ModelPath, LatestTypes(), CanonicalIds())
#Ifdef FBLINT_TEST_IDENTITY_PARITY
' Primitive ABI controls exercise the cached and file-backed identity kernels.
' General graph mutations need not be rejected by this narrower shared kernel.
Dim As String IdentityTypes()
Dim As LongInt IdentityCanonicalIds()
Dim As Integer IdentityAccepted = FblintValidateSchema20Metadata( _
    ModelPath, IdentityTypes(), IdentityCanonicalIds(), "27")
If (IdentityAccepted <> 0) <> (Expected = "valid") Then
    Print "Unexpected file-backed identity acceptance="; IdentityAccepted
    End 1
End If
#Endif
If (Accepted <> 0) <> (Expected = "valid") Then
    Print "Unexpected acceptance="; Accepted; ", stage="; Schema27Failure
    End 1
End If
If Accepted <> 0 Then
    If Schema27FactsComplete = 0 OrElse Schema27Count("FILE") = 0 OrElse _
       Schema27Count("NT") = 0 OrElse UBound(CanonicalIds) < 1 Then End 1
    ' Every retained boundary must reproduce the original decoder exactly.
    ' This catches empty fields and escaped payloads before graph consumers do.
    For RowIndex As Long = 1 To Schema27RowCount
        Dim As String LineText = Schema27LineText(RowIndex)
        Dim As Integer ExpectedFields = FblintTsvFieldCount(LineText)
        If Schema27TokenFieldCount(RowIndex) <> ExpectedFields Then
            Print "Token field count mismatch at row "; RowIndex
            End 1
        End If
        For FieldIndex As Integer = 0 To ExpectedFields - 1
            Dim As String CachedValue = Schema27Value(RowIndex, FieldIndex)
            Dim As String UncachedValue = Schema27UncachedValue(RowIndex, FieldIndex)
            If CachedValue <> UncachedValue Then
                Print "Token field mismatch at row "; RowIndex; ", field "; FieldIndex
                End 1
            End If
        Next FieldIndex
    Next RowIndex
    Dim As Long CoreRows(), CoreCount, Cursor
    Dim As LongInt DetailRows
    CoreCount = Schema27BuildCoreRows(CoreRows(), DetailRows)
    If CoreCount < 1 OrElse DetailRows + CoreCount + Schema27Count("FBCSEM") <> Schema27RowCount Then End 1
    For RowIndex As Long = 1 To Schema27RowCount
        Dim As String TagText = Schema27Value(RowIndex, 0)
        Select Case TagText
        Case "M", "D", "S", "B", "I", "P", "V", "N", "E", "END"
            If Cursor >= CoreCount OrElse CoreRows(Cursor) <> RowIndex Then End 1
            Cursor += 1
        End Select
    Next RowIndex
    If Cursor <> CoreCount Then End 1
    ' A closed borrowed cursor must not keep exposing the accepted index.
    Dim As FblintModelCursor ModelCursor
    Dim As String CursorLine
    If FblintCursorOpen(ModelCursor, ModelPath) = 0 Then End 1
    If FblintCursorNext(ModelCursor, CursorLine) = 0 Then End 1
    FblintCursorClose ModelCursor
    If FblintCursorNext(ModelCursor, CursorLine) <> 0 Then End 1
    ' Force independent readers without changing the accepted graph. Reopening
    ' must release the previous dictionary and retain the new file's header.
    Dim As String SavedModelPath = Schema27LoadedModelPath
    Schema27LoadedModelPath = ""
    For Attempt As Integer = 1 To 3
        If FblintCursorOpen(ModelCursor, ModelPath) = 0 Then End 1
        If FblintCursorNext(ModelCursor, CursorLine) = 0 Then End 1
        If Left(CursorLine, 7) <> "FBCSEM" + Chr(9) Then End 1
    Next
    FblintCursorClose ModelCursor
    Schema27LoadedModelPath = SavedModelPath
Else
    If Len(ExpectedFailure) > 0 AndAlso InStr(Schema27Failure, ExpectedFailure) = 0 Then
        Print "Unexpected rejection stage="; Schema27Failure
        End 1
    End If
    If Schema27FactsComplete <> 0 OrElse Schema27RowCount <> 0 OrElse _
       UBound(LatestTypes) >= 0 OrElse UBound(CanonicalIds) >= 0 Then End 1
End If
End 0
' end of test_semantic_schema27.bas
