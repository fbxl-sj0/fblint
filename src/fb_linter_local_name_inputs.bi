' Project: fb-linter procedure-local naming inputs
' File: fb_linter_local_name_inputs.bi
' Purpose: Establish complete accepted local storage without source guesses.
' Responsibilities: Current native owners, nested scopes and declaration closure.
' This file intentionally does NOT select a casing convention or infer scope.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_LOCAL_NAME_INPUTS_BI
#Define FB_LINTER_LOCAL_NAME_INPUTS_BI

' FB_SYMBATTRIB_DESCRIPTOR marks hidden array descriptor variables.
Const LOCAL_NAME_DESCRIPTOR As LongInt = &H2000

Function LocalNameProcedure(ByVal SymbolRow As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As LongInt
    If Schema27Number(SymbolRow, 3) <> FBLINT_SEMANTIC_SYMBOL_CLASS_VAR Then Return 0
    Dim As LongInt TypeRow = Schema27Find("T", Schema27Value(SymbolRow, 1))
    If TypeRow = 0 Then FailureText = "local-name variable snapshot is missing": Return 0
    If Schema27Value(TypeRow, 18) <> "source" Then Return 0
    Dim As LongInt Attributes = Schema27Number(TypeRow, 10)
    ' Formal body variables, array descriptors and hidden function results
    ' are not local declarations. Their native attributes identify them.
    If (Attributes And (FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYVAL Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYREF Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_PARAMVARBYDESC Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_TEMP Or LOCAL_NAME_DESCRIPTOR Or _
        FBLINT_SEMANTIC_SYMBOL_ATTRIB_FUNCRESULT Or FBLINT_SEMANTIC_SYMBOL_ATTRIB_INSTANCEPARAM)) <> 0 Then Return 0
    Dim As LongInt ModuleOrdinal = Schema27Rows(SymbolRow).ModuleOrdinal
    Dim As LongInt OwnerId = Schema27Number(TypeRow, 8), Visits
    Do
        WorkLeft -= 1: Visits += 1
        If WorkLeft < 0 OrElse Visits > Schema27RowCount Then
            FailureText = "local-name owner traversal exceeded its bound": Return 0
        End If
        Dim As LongInt OwnerRow = Schema27Subject("symbol", LTrim(Str(OwnerId)))
        If OwnerRow = 0 OrElse Schema27Rows(OwnerRow).ModuleOrdinal <> ModuleOrdinal Then
            FailureText = "local-name owner is missing or crosses modules": Return 0
        End If
        Select Case Schema27Number(OwnerRow, 3)
        Case FBLINT_SEMANTIC_SYMBOL_CLASS_PROC, 15
            ' Scope objects have native parent snapshots too. Following the
            ' real scope chain distinguishes local FOR/SCOPE from module FOR.
            TypeRow = Schema27Find("T", LTrim(Str(OwnerId)))
            If TypeRow = 0 Then FailureText = "local-name owner snapshot is missing": Return 0
            If Schema27Number(OwnerRow, 3) = FBLINT_SEMANTIC_SYMBOL_CLASS_PROC Then
                If (Schema27Number(TypeRow, 12) And VARIABLE_NAME_MODULE_PROC) <> 0 Then Return 0
                Return OwnerRow
            End If
            OwnerId = Schema27Number(TypeRow, 8)
        Case Else
            Return 0
        End Select
    Loop
End Function

Function IndexLocalNameSpellings(Inputs() As VariableDeclarationSpelling, _
    ByRef InputCount As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If IndexVariableDeclarationSpellings(Inputs(), InputCount) = 0 Then
        FailureText = "local-name variable spelling contract is incomplete": Return 0
    End If
    Dim As Long FirstInputs(), NextInputs(), LocalOwners()
    ReDim FirstInputs(0 To Schema27RowCount): ReDim LocalOwners(0 To Schema27RowCount)
    ReDim NextInputs(0 To InputCount)
    For Slot As LongInt = 1 To InputCount
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        NextInputs(Slot) = FirstInputs(Inputs(Slot).SymbolRow)
        FirstInputs(Inputs(Slot).SymbolRow) = CLng(Slot)
    Next Slot
    Dim As LongInt RowIndex = Schema27First("S")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        LocalOwners(RowIndex) = CLng(LocalNameProcedure(RowIndex, WorkLeft, FailureText))
        If Len(FailureText) Then Return 0
        If LocalOwners(RowIndex) > 0 AndAlso FirstInputs(RowIndex) = 0 Then
            FailureText = "local-name accepted declaration spelling is missing": Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    ' Exact module counts alone cannot prove that one quiet occurrence was
    ' not removed along with its count. Match every native declaration site.
    Dim As LongInt BindingOrdinal
    RowIndex = Schema27First("B")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        BindingOrdinal += 1
        Dim As LongInt SymbolRow = Schema27Subject("symbol", Schema27Value(RowIndex, 1))
        If Schema27Value(RowIndex, 2) = "declaration" AndAlso LocalOwners(SymbolRow) > 0 Then
            Dim As LongInt BindingLocation = Schema27Find("LOC", "binding", LTrim(Str(BindingOrdinal)), "range")
            Dim As LongInt Slot = FirstInputs(SymbolRow)
            Dim As Integer Found
            Do While Slot > 0
                WorkLeft -= 1: If WorkLeft < 0 Then Return 0
                If Inputs(Slot).LocationRow > 0 AndAlso BindingLocation > 0 Then
                    Found = -1
                    For FieldIndex As Integer = 4 To 10
                        If Schema27Value(Inputs(Slot).LocationRow, FieldIndex) <> Schema27Value(BindingLocation, FieldIndex) Then Found = 0: Exit For
                    Next FieldIndex
                    If Found Then Exit Do
                End If
                Slot = NextInputs(Slot)
            Loop
            If Found = 0 Then FailureText = "local-name physical declaration coverage is incomplete": Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("MR")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt SymbolRow = Schema27Subject("symbol", Schema27Value(RowIndex, 2))
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Left(Schema27Value(RowIndex, 4), 12) = "declaration-" AndAlso LocalOwners(SymbolRow) > 0 Then
            Dim As LongInt Slot = FirstInputs(SymbolRow)
            Dim As Integer Found
            Do While Slot > 0
                WorkLeft -= 1: If WorkLeft < 0 Then Return 0
                If Inputs(Slot).MacroId = Schema27Number(RowIndex, 3) Then Found = -1: Exit Do
                Slot = NextInputs(Slot)
            Loop
            If Found = 0 Then FailureText = "local-name generated declaration coverage is incomplete": Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

#EndIf
' end of fb_linter_local_name_inputs.bi
