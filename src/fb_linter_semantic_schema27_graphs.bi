' Project: fb-linter
' File: fb_linter_semantic_schema27_graphs.bi
' Purpose: Check completed schema-27 graph relationships.
' Responsibilities: Referential closure, AST payloads, evaluation and transfers.
' This file intentionally does NOT derive alias or external-call effects.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_SCHEMA27_GRAPHS_BI
#Define FB_LINTER_SEMANTIC_SCHEMA27_GRAPHS_BI
#Include Once "fb_linter_semantic_preprocessor_expressions.bi"
#Include Once "fb_linter_semantic_storage_receipts.bi"
#Include Once "fb_linter_semantic_pointer_origins.bi"
#Include Once "fb_linter_semantic_array_storage.bi"
#Include Once "fb_linter_semantic_numeric_receipts.bi"
#Include Once "fb_linter_semantic_numeric_conversions.bi"
#Include Once "fb_linter_semantic_credential_receipts.bi"
#Include Once "fb_linter_semantic_call_inputs.bi"
#Include Once "fb_linter_semantic_for_steps.bi"
#Include Once "fb_linter_semantic_for_bounds.bi"
#Include Once "fb_linter_semantic_for_entry.bi"
#Include Once "fb_linter_semantic_file_transfers.bi"
#Include Once "fb_linter_semantic_string_intrinsics.bi"
#Include Once "fb_linter_semantic_string_initializers.bi"
#Include Once "fb_linter_semantic_loop_conditions.bi"
#Include Once "fb_linter_semantic_comment_inputs.bi"
#Include Once "fb_linter_semantic_if_conditions.bi"
#Include Once "fb_linter_semantic_if_arms.bi"
#Include Once "fb_linter_semantic_assignment_inputs.bi"
#Include Once "fb_linter_semantic_assignment_storage.bi"
#Include Once "fb_linter_semantic_logical_storage.bi"
#Include Once "fb_linter_semantic_array_subscripts.bi"
#Include Once "fb_linter_semantic_array_initializers.bi"
#Include Once "fb_linter_semantic_array_bounds.bi"
#Include Once "fb_linter_semantic_procedure_exits.bi"
#Include Once "fb_linter_semantic_sequence_branches.bi"
#Include Once "fb_linter_semantic_wide_literals.bi"
#Include Once "fb_linter_semantic_query_inputs.bi"
#Include Once "fb_linter_semantic_member_selections.bi"
#Include Once "fb_linter_semantic_nonfield_members.bi"
#Include Once "fb_linter_semantic_macro_calls.bi"
#Include Once "fb_linter_semantic_select_inputs.bi"
#Include Once "fb_linter_declaration_inputs.bi"
#Include Once "fb_linter_procedure_inputs.bi"
#Include Once "fb_linter_aggregate_access_inputs.bi"
#Include Once "fb_linter_string_declaration_inputs.bi"
#Include Once "fb_linter_declaration_repeat_inputs.bi"
#Include Once "fb_linter_callback_inputs.bi"
#Include Once "fb_linter_semantic_abi_policy.bi"
#Include Once "fb_linter_semantic_header_policy.bi"
#Include Once "fb_linter_semantic_result_inputs.bi"
#Include Once "fb_linter_semantic_exit_inputs.bi"
#Include Once "fb_linter_semantic_option_routes.bi"
#Include Once "fb_linter_semantic_literal_inputs.bi"
#Include Once "fb_linter_namespace_inputs.bi"
#Include Once "fb_linter_aggregate_field_inputs.bi"
#Include Once "fb_linter_enum_inputs.bi"
#Include Once "fb_linter_type_spelling_inputs.bi"
#Include Once "fb_linter_variable_name_inputs.bi"
#Include Once "fb_linter_member_name_inputs.bi"
#Include Once "fb_linter_semantic_iif_inputs.bi"
Declare Function Schema27Property(ByVal IdentityText As String, ByVal PropertyText As String) As String
#Include Once "fb_linter_semantic_expression_receipts.bi"
#Include Once "fb_linter_semantic_expression_coverage.bi"
#Include Once "fb_linter_semantic_procedure_typing.bi"

' Schema-27 S records use FBC's procedure class code for prototype owners.
Const SCHEMA27_PROCEDURE_CLASS As LongInt = 3

' -------------------------------------------------------------------------
' References, physical locations and source operands
' -------------------------------------------------------------------------

Function Schema27SourceOperator(ByRef Family As String, ByRef OperatorText As String) As Integer
    Select Case Family
    Case "binary"
        Return Schema20Choice(OperatorText, "|add|subtract|multiply|divide|integer-divide|modulo|and|or|logical-and|logical-or|xor|equivalence|implication|shift-left|shift-right|power|concatenate|equal|greater-than|less-than|not-equal|greater-or-equal|less-or-equal|identity-test|")
    Case "unary": Return Schema20Choice(OperatorText, "|negate|unary-plus|not|dereference|")
    Case "intrinsic-unary"
        Return Schema20Choice(OperatorText, "|absolute-value|sign|sine|arcsine|cosine|arccosine|tangent|arctangent|square-root|logarithm|exponential|floor|truncate|fractional-part|")
    Case "intrinsic-binary": Return OperatorText = "arctangent2"
    Case "group": Return OperatorText = "parentheses"
    Case "cast": Return OperatorText = "cast"
    Case "runtime-macro"
        Return Schema20Choice(OperatorText, _
            "|va-start|va-end|va-copy|va-arg|")
    End Select
    Return 0
End Function

Function Schema27VaListOperandType(ByVal TypeRow As LongInt) As Integer
    If TypeRow < 1 OrElse TypeRow > Schema27RowCount Then Return 0
    If Schema27Value(TypeRow, 10) = "va_list" Then Return -1
    ' Pointer-based ABIs deliberately accept Any Ptr expressions. The native
    ' Cva_List alias can retain the backend's character mangle modifier there,
    ' so the normalized primitive and indirection are the stable contract.
    Return (Schema27Value(TypeRow, 4) = "any" AndAlso _
        Schema27Number(TypeRow, 6) > 0)
End Function

Function Schema27ValidateLocation(Fields() As String) As Integer
    Dim As LongInt SubjectIndex = Schema27Subject(Fields(1), Fields(2))
    Dim As LongInt SourceIndex = Schema27Find("SRC", Fields(4))
    Dim As LongInt FileIndex, StartLine, EndLine, StartColumn, EndColumn, StartByte, EndByte
    If SubjectIndex = 0 OrElse SourceIndex = 0 OrElse Len(Fields(3)) = 0 Then Return 0
    For I As Integer = 5 To 10
        If Schema20Decimal(Fields(I), I >= 9) = 0 Then Return 0
    Next I
    If FblintParseSemanticInteger(Fields(5), StartLine) = 0 OrElse _
       FblintParseSemanticInteger(Fields(6), StartColumn) = 0 OrElse _
       FblintParseSemanticInteger(Fields(7), EndLine) = 0 OrElse _
       FblintParseSemanticInteger(Fields(8), EndColumn) = 0 Then Return 0
    If StartLine < 1 OrElse EndLine < StartLine OrElse _
       (EndLine = StartLine AndAlso EndColumn < StartColumn) Then Return 0
    ' Columns are UTF-16 offsets. Byte offsets are separately checked against
    ' the captured file size; neither coordinate system implies the other.
    If FblintParseSemanticSignedInteger(Fields(9), StartByte) = 0 OrElse _
       FblintParseSemanticSignedInteger(Fields(10), EndByte) = 0 Then Return 0
    FileIndex = Schema27Find("FILE", Schema27Value(SourceIndex, 3))
    If Fields(11) = "mapped" Then
        If Schema27Value(FileIndex, 6) <> "regular" OrElse StartByte < 0 OrElse _
           EndByte < StartByte OrElse EndByte > Schema27Number(FileIndex, 3) Then Return 0
    ElseIf Fields(11) <> "unverified" OrElse StartByte <> -1 OrElse EndByte <> -1 Then
        Return 0
    End If
    Select Case Fields(1)
    Case "node", "symbol": Return 0
    Case "comment"
        ' The compiler can honestly mark a comment location unverified. The
        ' common LOC checks already require both byte sentinels to be -1.
        ' Consumers needing physical text must still require mapped locations.
        If Fields(3) <> "marker" OrElse StartLine <> EndLine OrElse _
           EndColumn - StartColumn <> IIf(Schema27Value(SubjectIndex, 3) = "rem", 3, 1) OrElse _
           Schema27Number(SourceIndex, 4) <> Schema27Rows(SubjectIndex).ModuleOrdinal Then Return 0
    Case "statement", "construct"
        Dim As String EndTag = IIf(Fields(1) = "statement", "STE", "BEND")
        Dim As Integer SourceField = IIf(Fields(1) = "statement", 5, 6)
        If Schema27Find(EndTag, Fields(2)) = 0 Then Return 0
        If (Fields(1) = "construct" AndAlso Left(Fields(3), 7) = "if-arm:") OrElse _
           (Fields(1) = "statement" AndAlso (Left(Fields(3), 20) = "assignment-operator:" OrElse _
            Left(Fields(3), 23) = "assignment-destination:")) Then
            If Schema27Number(SourceIndex, 4) <> Schema27Rows(SubjectIndex).ModuleOrdinal Then Return 0
        ElseIf Schema27Value(SubjectIndex, SourceField) <> Fields(4) Then
            Return 0
        End If
    Case "macro-argument"
        If Left(Fields(3), 7) <> "formal-" OrElse _
           Schema27Find("MA", Fields(2), Mid(Fields(3), 8)) = 0 Then Return 0
    Case "declaration"
        If Schema20Choice(Fields(3), "|formal|formal-generated|") <> 0 Then
            If Schema20Choice(Schema27Value(SubjectIndex, 3), _
                "|parameter-prototype|parameter-definition|") = 0 Then Return 0
            ' Callback signatures can be interned. The original S identity
            ' retains its parameter class even when T describes only the final
            ' canonical signature; DCL still owns the actually written name.
            Dim As LongInt ParameterRow = Schema27Subject("symbol", Schema27Value(SubjectIndex, 2))
            Dim As LongInt OriginRow = Schema27Find("ORIG", "declaration", Fields(2))
            Dim As LongInt KindRow = Schema27Find("K", "symbol", Schema27Value(SubjectIndex, 2), "formal-span-kind")
            If Schema27Number(ParameterRow, 3) <> FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM OrElse _
               Schema27Value(OriginRow, 3) <> Fields(4) Then Return 0
            Dim As String OtherRole = IIf(Fields(3) = "formal", "formal-generated", "formal")
            If Schema27Find("LOC", "declaration", Fields(2), OtherRole) > 0 Then Return 0
            Dim As String ExpectedKind = IIf(Fields(3) = "formal", "physical", "generated")
            If Schema27Value(KindRow, 4) <> ExpectedKind Then Return 0
            If Fields(3) = "formal" Then
                Dim As LongInt NameRow = Schema27Find("LOC", "declaration", Fields(2), "range")
                If NameRow = 0 OrElse Schema27Value(NameRow, 4) <> Fields(4) Then Return 0
                If StartLine > Schema27Number(NameRow, 5) OrElse _
                   (StartLine = Schema27Number(NameRow, 5) AndAlso StartColumn > Schema27Number(NameRow, 6)) OrElse _
                   EndLine < Schema27Number(NameRow, 7) OrElse _
                   (EndLine = Schema27Number(NameRow, 7) AndAlso EndColumn < Schema27Number(NameRow, 8)) Then Return 0
            End If
        End If
    End Select
    Return -1
End Function

Function Schema27ValidateFormalFacts() As Integer
    ' The capability is extensible. Older exports remain valid, but absence
    ' never turns into a negative observation about a written formal.
    Dim As LongInt RowIndex = Schema27First("DCL")
    Dim As LongInt CapabilityRow, KindRow, LocationRow
    Dim As String ParameterId, KindText
    Dim As Integer Observed()
    ReDim Observed(0 To Schema27Count("S"))
    Do While RowIndex > 0
        If Schema20Choice(Schema27Value(RowIndex, 3), "|parameter-prototype|parameter-definition|") <> 0 Then
            ParameterId = Schema27Value(RowIndex, 2)
            KindRow = Schema27Find("K", "symbol", ParameterId, "formal-span-kind")
            CapabilityRow = Schema27Find("CAP", LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal)), "formal-parameter-spans")
            KindText = Schema27Value(KindRow, 4)
            If Schema27Value(CapabilityRow, 3) = "available" AndAlso KindRow = 0 Then Return 0
            If KindText = "physical" Then
                LocationRow = Schema27Find("LOC", "declaration", Schema27Value(RowIndex, 1), "formal")
                If LocationRow = 0 Then Return 0
                Dim As LongInt ParameterIndex = Schema27Number(RowIndex, 2)
                If ParameterIndex < 1 OrElse ParameterIndex > UBound(Observed) Then Return 0
                Observed(ParameterIndex) = -1
            ElseIf KindText = "generated" AndAlso Schema27Number(RowIndex, 5) <> 0 Then
                LocationRow = Schema27Find("LOC", "declaration", Schema27Value(RowIndex, 1), "formal-generated")
                ' A generated first mode token has no physical extent, even
                ' when DCL's separate name is physical. Require its actual MR.
                If LocationRow = 0 AndAlso Schema27Number(Schema27Find("MR", "symbol", ParameterId, "formal-start"), 3) < 1 Then Return 0
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        If Schema27Value(RowIndex, 3) = "formal-span-kind" AndAlso Schema27Value(RowIndex, 4) = "physical" Then
            Dim As LongInt ParameterIndex = Schema27Number(RowIndex, 2)
            If ParameterIndex < 1 OrElse ParameterIndex > UBound(Observed) Then Return 0
            If Observed(ParameterIndex) = 0 Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

' Only these tags have a relationship check in the reference pass below.
' Other rows already passed wire, source-record and identity validation.
Const SCHEMA27_REFERENCE_TAGS As String = "|DCL|MD|NT|K|H|ASM|USE|ORIG|OWN|MR|ST|BLK|DI|PPT|ACC|LOC|COM|EX|"

Function Schema27ReferenceRows(SelectedRows() As UByte, ByRef SelectedCount As LongInt) As Integer
    Schema27Failure = "reference tag inventory"
    SelectedCount = 0
    If Schema27RowCount < 1 OrElse Schema27RowCount > SCHEMA27_ROW_LIMIT OrElse _
       UBound(Schema27Rows) < Schema27RowCount Then Return 0
    ' This caller-owned byte map costs at most the existing row limit plus
    ' its zero slot. No shared work field or cached model state is borrowed.
    ReDim SelectedRows(0 To Schema27RowCount)
    Dim As Integer Position = 2, NextPosition, TagIndex, TagLength
    Dim As LongInt ExpectedCount, ChainCount, RowIndex, LastRow
    Do While Position < Len(SCHEMA27_REFERENCE_TAGS)
        NextPosition = InStr(Position, SCHEMA27_REFERENCE_TAGS, "|")
        If NextPosition <= Position Then Return 0
        Dim As String TagText = Mid(SCHEMA27_REFERENCE_TAGS, Position, NextPosition - Position)
        TagIndex = Schema27Tag(TagText): TagLength = Len(TagText)
        Dim As Const UByte Ptr TagBytes = StrPtr(TagText)
        If TagIndex < 0 OrElse TagIndex > UBound(Schema27TagHeads) OrElse _
           TagIndex > UBound(Schema27TagTails) OrElse TagIndex > UBound(Schema27TagCounts) Then Return 0
        If Schema27TagCounts(TagIndex) < 0 OrElse _
           Schema27TagCounts(TagIndex) > Schema27RowCount - ExpectedCount Then Return 0
        ExpectedCount += Schema27TagCounts(TagIndex)
        ChainCount = 0: LastRow = 0
        RowIndex = Schema27TagHeads(TagIndex)
        Do While RowIndex <> 0
            If RowIndex < 1 OrElse RowIndex > Schema27RowCount Then Return 0
            If SelectedRows(RowIndex) <> 0 Then Return 0
            ' Index keys begin with the validated decoded tag followed by ':'.
            ' Checking those bytes also rejects a cross-link to an ignored tag,
            ' without allocating a second decoded field for each handled row.
            If Len(Schema27Rows(RowIndex).KeyText) < TagLength + 1 Then Return 0
            Dim As Const UByte Ptr KeyBytes = StrPtr(Schema27Rows(RowIndex).KeyText)
            For ByteIndex As Integer = 0 To TagLength - 1
                If KeyBytes[ByteIndex] <> TagBytes[ByteIndex] Then Return 0
            Next ByteIndex
            If KeyBytes[TagLength] <> Asc(":") Then Return 0
            SelectedRows(RowIndex) = 1
            SelectedCount += 1: ChainCount += 1
            If ChainCount > Schema27TagCounts(TagIndex) Then Return 0
            LastRow = RowIndex
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
        If ChainCount <> Schema27TagCounts(TagIndex) OrElse LastRow <> Schema27TagTails(TagIndex) Then Return 0
        Position = NextPosition + 1
    Loop
    Return (SelectedCount = ExpectedCount)
End Function

Function Schema27ValidateReferences() As Integer
    Dim As UByte SelectedRows()
    Dim As LongInt SelectedCount
    If Schema27ReferenceRows(SelectedRows(), SelectedCount) = 0 Then Return 0
    Dim As LongInt ArrayRanks(), ArrayModules()
    If Schema27ArrayRankIndex(ArrayRanks(), ArrayModules()) = 0 Then Return 0
    Dim As LongInt CallOwners(), CallWorkLeft = Schema27Count("N") * 4
    Dim As Long StaticCallTargets()
    If Schema27IndexStaticCallTargets(StaticCallTargets()) = 0 Then Return 0
    Dim As String Fields(0 To 18)
    Dim As String TagText
    Dim As LongInt SubjectIndex, TargetIndex, SourceIndex, NumberValue, LeftId, RightId
    For RowIndex As LongInt = 1 To Schema27RowCount
        If SelectedRows(RowIndex) = 0 Then Continue For
        If Schema27Fields(RowIndex, Fields()) = 0 Then Return 0
        TagText = Fields(0)
        If TagText = "K" Then
            Schema27Failure = "references K " + Fields(1) + ":" + Fields(2) + " " + Fields(3)
        Else
            Schema27Failure = "references " + TagText
        End If
        Select Case TagText
        Case "DCL", "MD"
            If Schema27Subject("symbol", Fields(2)) = 0 Then Return 0
        Case "NT"
            If Schema27Subject(Fields(1), Fields(2)) = 0 OrElse Schema27Subject("symbol", Fields(5), -1) = 0 Then Return 0
        Case "K"
            If Left(Fields(3), 17) = "macro-input-unit:" Then
                If Fields(1) <> "expression" OrElse Schema20Decimal(Mid(Fields(3), 18), 0) = 0 OrElse _
                   Schema20Decimal(Fields(4), 0) = 0 Then Return 0
                TargetIndex = Schema27Find("MI", Mid(Fields(3), 18))
                SubjectIndex = Schema27Find("ME", Mid(Fields(3), 18))
                If TargetIndex = 0 OrElse SubjectIndex = 0 OrElse Schema27Rows(TargetIndex).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal OrElse _
                   Schema27Number(RowIndex, 4) >= Schema27Number(SubjectIndex, 4) Then Return 0
            End If
            If Left(Fields(3), 14) = "pp-identifier-" Then
                If Fields(1) <> "expression" OrElse Schema20Choice(Fields(3), "|pp-identifier-name|pp-identifier-symbol|pp-identifier-branch|") = 0 Then Return 0
                Dim As LongInt NameRow = Schema27Find("K", "expression", Fields(2), "pp-identifier-name")
                Dim As LongInt SymbolRow = Schema27Find("K", "expression", Fields(2), "pp-identifier-symbol")
                Dim As LongInt BranchKeyRow = Schema27Find("K", "expression", Fields(2), "pp-identifier-branch")
                If NameRow = 0 OrElse SymbolRow = 0 OrElse BranchKeyRow = 0 OrElse Len(Schema27Value(NameRow, 4)) = 0 OrElse _
                   Schema20Decimal(Schema27Value(SymbolRow, 4), 0) = 0 OrElse Schema20Decimal(Schema27Value(BranchKeyRow, 4), 0) = 0 Then Return 0
                SubjectIndex = Schema27Find("PPB", Schema27Value(BranchKeyRow, 4))
                If SubjectIndex = 0 OrElse Schema27Rows(SubjectIndex).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal OrElse _
                   Schema27Subject("symbol", Schema27Value(SymbolRow, 4), -1) = 0 Then Return 0
            End If
            If Schema27ValidateCallAtom(RowIndex, Fields()) = 0 Then Return 0
            If Left(Fields(3), 12) = "array-bound-" Then
                If Schema27ValidateArrayBound(RowIndex, Fields(), ArrayModules()) = 0 Then Return 0
            End If
            If Left(Fields(3), 16) = "array-subscript-" Then
                If Schema27ValidateArraySubscript(RowIndex, Fields(), ArrayRanks(), ArrayModules()) = 0 Then Return 0
            End If
            If Left(Fields(3), 18) = "array-initializer-" Then
                If Schema27ValidateArrayInitializer(RowIndex, Fields(), ArrayRanks(), ArrayModules()) = 0 Then Return 0
            End If
            If Left(Fields(3), 15) = "loop-condition-" Then
                If Schema27ValidateLoopCondition(RowIndex, Fields()) = 0 Then Return 0
            End If
            If Left(Fields(3), 19) = "string-initializer-" Then
                If Schema27ValidateStringInitializer(RowIndex, Fields()) = 0 Then Return 0
            End If
            If Left(Fields(3), 17) = "string-intrinsic-" Then
                If Schema27ValidateStringIntrinsic(RowIndex, Fields()) = 0 Then Return 0
            End If
            If Left(Fields(3), 14) = "file-transfer-" Then
                If Schema27ValidateFileTransfer(RowIndex, Fields()) = 0 Then Return 0
            End If
            If Left(Fields(3), 18) = "for-step-selected-" Then
                If Schema27ValidateForStepSelection(RowIndex, Fields()) = 0 Then Return 0
            ElseIf Left(Fields(3), 9) = "for-step-" Then
                If Schema27ValidateForStep(RowIndex, Fields()) = 0 Then Return 0
            End If
            If Left(Fields(3), 21) = "for-start-expression:" OrElse Left(Fields(3), 21) = "for-limit-expression:" Then
                If Schema27ValidateForBound(RowIndex, Fields()) = 0 Then Return 0
            End If
            If Left(Fields(3), 17) = "for-entry-result:" Then
                If Schema27ValidateForEntry(RowIndex, Fields()) = 0 Then Return 0
            End If
            If Fields(3) = "call-argument-expression" Then
                If Schema27ValidateCallInput(RowIndex, Fields(), CallOwners(), CallWorkLeft) = 0 Then Return 0
            End If
            If Left(Fields(3), 30) = "procedure-prototype-statement-" Then
                SubjectIndex = Schema27Subject("symbol", Fields(2))
                TargetIndex = Schema27Find("ST", Fields(4))
                If Fields(1) <> "symbol" OrElse SubjectIndex = 0 OrElse TargetIndex = 0 OrElse _
                   Schema20Decimal(Fields(4), 0) = 0 OrElse Mid(Fields(3), 31) <> Fields(4) OrElse _
                   Schema27Number(SubjectIndex, 3) <> SCHEMA27_PROCEDURE_CLASS OrElse _
                   Schema27Rows(SubjectIndex).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal OrElse _
                   Schema27Rows(TargetIndex).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then Return 0
            End If
            If Left(Fields(3), 20) = "pointer-dereference-" Then
                If Schema27ValidateDereference(RowIndex, Fields()) = 0 Then Return 0
            End If
            If Left(Fields(3), 14) = "pointer-index-" Then
                If Schema27ValidatePointerIndex(RowIndex, Fields()) = 0 Then Return 0
            End If
            If Left(Fields(3), 16) = "numeric-literal-" Then
                If Schema27ValidateNumericLiteral(RowIndex, Fields()) = 0 Then Return 0
            End If
            If Left(Fields(3), 15) = "original-float-" Then
                SubjectIndex = Schema27Subject("expression", Fields(2))
                If Fields(1) <> "expression" OrElse SubjectIndex = 0 OrElse _
                   Schema27Rows(SubjectIndex).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal OrElse _
                   Schema20Choice(Fields(3), "|original-float-text|original-float-text-complete|original-float-leading-zeros|original-float-digits|original-float-exponent|original-float-initializer|original-float-initializer-symbol|original-float-provenance|") = 0 Then Return 0
                If Schema27ValidateOriginalFloatLiteral(SubjectIndex) = 0 Then Return 0
            End If
            If Left(Fields(3), 17) = "numeric-selected-" Then
                If Schema27ValidateNumericSelections(RowIndex, Fields()) = 0 Then Return 0
            End If
            If Fields(3) = "source-assignment-symbol" OrElse _
               Fields(3) = "source-assignment-kind" OrElse _
               Fields(3) = "formal-default-expression" Then
                If Schema27ValidateCredentialReceipt(RowIndex, Fields()) = 0 Then Return 0
            End If
            If Left(Fields(3), 16) = "pointer-address-" OrElse Left(Fields(3), 11) = "memory-new-" OrElse _
               Left(Fields(3), 15) = "memory-release-" Then
                If Schema27ValidateStorageReceipt(RowIndex, Fields()) = 0 Then Return 0
            End If
            If Left(Fields(3), 11) = "size-query-" Then
                SubjectIndex = Schema27Subject("expression", Fields(2))
                If Fields(1) <> "expression" OrElse SubjectIndex = 0 Then Return 0
                If Schema27Rows(SubjectIndex).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then Return 0
                Dim As String QueryKeys = "|size-query-kind|size-query-dtype|size-query-subtype|size-query-operand|size-query-input|"
                If Schema20Choice(Fields(3), QueryKeys) = 0 Then Return 0
                Dim As String RequiredKeys(0 To 4) = {"size-query-kind", "size-query-dtype", "size-query-subtype", "size-query-operand", "size-query-input"}
                For QueryKey As Integer = 0 To 4
                    TargetIndex = Schema27Find("K", "expression", Fields(2), RequiredKeys(QueryKey))
                    If TargetIndex = 0 OrElse Schema27Rows(TargetIndex).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then Return 0
                Next QueryKey
                Select Case Fields(3)
                Case "size-query-kind"
                    If Schema20Choice(Fields(4), "|len|sizeof|") = 0 Then Return 0
                Case "size-query-input"
                    If Schema20Choice(Fields(4), "|type|expression|array|") = 0 Then Return 0
                    If Fields(4) = "type" AndAlso Schema27Number(Schema27Find("K", "expression", Fields(2), "size-query-operand"), 4) <> 0 Then Return 0
                Case Else
                    If Schema20Decimal(Fields(4), 0) = 0 Then Return 0
                    NumberValue = Schema27Number(RowIndex, 4)
                    If Fields(3) = "size-query-dtype" Then
                        If ((NumberValue And &h1e0) Shr 5) > 8 OrElse _
                           Schema27Find("Y", LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal)), LTrim(Str(NumberValue And 31))) = 0 Then Return 0
                    ElseIf Fields(3) = "size-query-subtype" Then
                        If Schema27Subject("symbol", Fields(4), -1) = 0 Then Return 0
                    ElseIf NumberValue > 0 Then
                        TargetIndex = Schema27Subject("expression", Fields(4))
                        If TargetIndex = 0 OrElse Schema27Rows(TargetIndex).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then Return 0
                    End If
                End Select
            End If
            If Fields(3) = "assignment-target-dtype" OrElse Fields(3) = "assignment-kind" Then
                SubjectIndex = Schema27Subject("expression", Fields(2))
                If Fields(1) <> "expression" OrElse SubjectIndex = 0 Then Return 0
                If Schema27Rows(SubjectIndex).ModuleOrdinal <> Schema27Rows(RowIndex).ModuleOrdinal Then Return 0
                TargetIndex = Schema27Find("K", "expression", Fields(2), "assignment-target-dtype")
                If TargetIndex = 0 OrElse Schema27Find("K", "expression", Fields(2), "assignment-kind") = 0 Then Return 0
                NumberValue = Schema27Number(TargetIndex, 4)
                If NumberValue < 0 OrElse (NumberValue And &h1e0) <> 0 OrElse _
                   Schema27Find("Y", LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal)), LTrim(Str(NumberValue And 31))) = 0 Then Return 0
                ' The module's validated primitive table identifies numeric
                ' types in both stable and extended dtype orderings.
                If Schema27NumericPrimitiveClass(NumberValue, Schema27Rows(RowIndex).ModuleOrdinal) = 0 Then Return 0
                If Fields(3) = "assignment-target-dtype" Then
                    If Schema20Decimal(Fields(4), 0) = 0 Then Return 0
                ElseIf Schema20Choice(Fields(4), "|assignment|initializer|") = 0 Then
                    Return 0
                End If
            End If
            If Fields(3) = "formal-span-kind" Then
                TargetIndex = Schema27Subject("symbol", Fields(2))
                If Fields(1) <> "symbol" OrElse Schema27Number(TargetIndex, 3) <> FBLINT_SEMANTIC_SYMBOL_CLASS_PARAM OrElse _
                   Schema20Choice(Fields(4), "|physical|generated|") = 0 Then Return 0
            End If
        Case "H"
            If Schema27ValidateCallBinding(RowIndex, Fields(), StaticCallTargets()) = 0 Then Return 0
            If Schema27Subject(Fields(1), Fields(2)) = 0 OrElse Schema27Subject(Fields(3), Fields(4)) = 0 Then Return 0
            If Schema27ValidateCredentialDefaultRelation(RowIndex, Fields()) = 0 Then Return 0
            If Fields(1) = "node" AndAlso Fields(3) = "expression" AndAlso Fields(5) = "source-expression" Then
                SubjectIndex = Schema27Subject("node", Fields(2))
                If Schema27Number(SubjectIndex, 4) = 22 AndAlso Schema27Value(Schema27Find("CAP", _
                    LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal)), "selected-call-argument-inputs"), 3) = "available" Then
                    If Schema27Value(Schema27Find("K", "node", Fields(2), "call-argument-expression"), 4) <> Fields(4) Then Return 0
                End If
            End If
            If Fields(5) = "size-query-source" OrElse Fields(5) = "parsed-expression-source" Then
                If Fields(1) <> "expression" OrElse Fields(3) <> "expression" OrElse Fields(6) <> "0" Then Return 0
                SubjectIndex = Schema27Subject("expression", Fields(2))
                TargetIndex = Schema27Subject("expression", Fields(4))
                If Schema27Number(SubjectIndex, 1) <= Schema27Number(TargetIndex, 1) OrElse _
                   Schema27Rows(SubjectIndex).ModuleOrdinal <> Schema27Rows(TargetIndex).ModuleOrdinal OrElse _
                   Schema27Rows(RowIndex).ModuleOrdinal <> Schema27Rows(SubjectIndex).ModuleOrdinal Then Return 0
                If Fields(5) = "size-query-source" AndAlso _
                   Schema27Find("K", "expression", Fields(4), "size-query-kind") = 0 Then Return 0
            End If
        Case "ASM"
            If Schema27Subject("node", Fields(1)) = 0 OrElse Schema27Subject("symbol", Fields(4), Fields(3) = "text") = 0 Then Return 0
        Case "USE", "ORIG", "OWN", "MR"
            SubjectIndex = Schema27Subject(Fields(1), Fields(2))
            If SubjectIndex = 0 Then Return 0
            If TagText = "OWN" Then
                TargetIndex = Schema27Find("ST", Fields(3))
                If Schema27Rows(SubjectIndex).ModuleOrdinal <> Schema27Number(TargetIndex, 7) Then Return 0
            End If
        Case "ST", "BLK"
            If Schema27Subject("symbol", Fields(4), -1) = 0 Then Return 0
        Case "DI"
            If Schema27Subject("symbol", Fields(11), -1) = 0 Then Return 0
        Case "PPT"
            If Schema27Subject("symbol", Fields(4), -1) = 0 Then Return 0
        Case "ACC"
            If Schema27Subject("binding", Fields(1)) = 0 Then Return 0
        Case "LOC"
            If Schema27ValidateLocation(Fields()) = 0 Then Return 0
        Case "COM"
            If Schema27Find("LOC", "comment", Fields(1), "marker") = 0 Then Return 0
        Case "EX"
            If Schema27SourceOperator(Fields(2), Fields(3)) = 0 OrElse _
               Schema27Location(Fields(), 8) = 0 Then Return 0
            SubjectIndex = Schema27Subject("expression", Fields(1))
            SourceIndex = Schema27Find("SRC", Fields(6))
            If SubjectIndex = 0 OrElse SourceIndex = 0 OrElse _
               Schema27Rows(SubjectIndex).ModuleOrdinal <> Schema27Number(SourceIndex, 4) Then Return 0
            If FblintParseSemanticInteger(Fields(1), NumberValue) = 0 OrElse _
               FblintParseSemanticInteger(Fields(4), LeftId) = 0 OrElse _
               FblintParseSemanticInteger(Fields(5), RightId) = 0 Then Return 0
            If (LeftId = 0 AndAlso RightId = 0) OrElse LeftId >= NumberValue OrElse RightId >= NumberValue Then Return 0
            If Fields(2) = "unary" AndAlso Fields(3) = "dereference" Then
                If Schema27Value(Schema27Find("CAP", _
                   LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal)), "parsed-unary-prefixes"), 3) <> "available" Then Return 0
                Dim As String Roles(0 To 1) = {"operator", "unary-input"}
                For RoleIndex As Integer = 0 To UBound(Roles)
                    If Schema27Find("LOC", "expression", Fields(1), Roles(RoleIndex)) = 0 AndAlso _
                       Schema27Find("MR", "expression", Fields(1), Roles(RoleIndex)) = 0 Then Return 0
                Next RoleIndex
            End If
            If Fields(2) = "runtime-macro" Then
                If Schema27Value(Schema27Find("CAP", _
                   LTrim(Str(Schema27Rows(RowIndex).ModuleOrdinal)), _
                   "source-va-list-operations"), 3) <> "available" Then Return 0
                If Schema27Value(SubjectIndex, 10) <> Fields(3) OrElse _
                   Schema27Value(SubjectIndex, 11) <> "builtin" Then Return 0
                Dim As LongInt LeftType = Schema27Find("NT", _
                    "expression", Fields(4), "value")
                If Schema27VaListOperandType(LeftType) = 0 Then Return 0
                If Schema20Choice(Fields(3), "|va-start|va-copy|") <> 0 Then
                    If LeftId = 0 OrElse RightId = 0 Then Return 0
                ElseIf LeftId = 0 OrElse RightId <> 0 Then
                    Return 0
                End If
                If Fields(3) = "va-copy" Then
                    Dim As LongInt RightType = Schema27Find("NT", _
                        "expression", Fields(5), "value")
                    If Schema27VaListOperandType(RightType) = 0 Then Return 0
                End If
            ElseIf Fields(2) <> "binary" AndAlso _
                   Fields(2) <> "intrinsic-binary" AndAlso RightId <> 0 Then
                Return 0
            End If
            For I As Integer = 4 To 5
                TargetIndex = Schema27Subject("expression", Fields(I), -1)
                If TargetIndex = 0 Then Return 0
                If TargetIndex > 0 AndAlso Schema27Rows(TargetIndex).ModuleOrdinal <> Schema27Rows(SubjectIndex).ModuleOrdinal Then Return 0
            Next I
        End Select
    Next RowIndex
    Schema27Failure = "formal parameter spans"
    If Schema27ValidateForStepCoverage() = 0 Then Return 0
    If Schema27ValidateForBoundCoverage() = 0 Then Return 0
    If Schema27ValidateForEntryCoverage() = 0 Then Return 0
    If Schema27ValidateFileTransferCoverage() = 0 Then Return 0
    If Schema27ValidateStringIntrinsicCoverage() = 0 Then Return 0
    If Schema27ValidateStringInitializerCoverage() = 0 Then Return 0
    If Schema27ValidateLoopConditionCoverage() = 0 Then Return 0
    If Schema27ValidateCommentCoverage() = 0 Then Return 0
    If Schema27ValidateArraySubscriptCoverage() = 0 Then Return 0
    If Schema27ValidateArrayBoundCoverage() = 0 Then Return 0
    If Schema27ValidateCredentialCoverage() = 0 Then Return 0
    Return Schema27ValidateFormalFacts()
End Function

Function Schema27ValidateSourceClosure() As Integer
    Dim As LongInt RowIndex = Schema27First("SRC")
    Dim As LongInt DecisionIndex, GroupIndex, ParentIndex
    Dim As String IdentityText, StateText
    Dim As Integer ExpectedSelection
    Do While RowIndex > 0
        If Schema27Find("SRE", Schema27Value(RowIndex, 1)) = 0 Then Return 0
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Schema27Count("ST") <> Schema27Count("STE") OrElse Schema27Count("BLK") <> Schema27Count("BEND") Then Return 0
    RowIndex = Schema27First("PPB")
    Do While RowIndex > 0
        IdentityText = Schema27Value(RowIndex, 1)
        DecisionIndex = Schema27Find("PPD", IdentityText)
        GroupIndex = Schema27Find("PPB", Schema27Value(RowIndex, 3))
        If DecisionIndex = 0 OrElse Schema27Find("PPE", Schema27Value(RowIndex, 3)) = 0 Then Return 0
        StateText = Schema27Value(DecisionIndex, 2)
        If StateText = "parent-inactive" Then
            ParentIndex = Schema27Find("PPD", Schema27Value(RowIndex, 2))
            If ParentIndex = 0 OrElse Schema27Value(ParentIndex, 4) <> "0" Then Return 0
        ElseIf StateText = "evaluated" OrElse StateText = "unconditional" Then
            ExpectedSelection = (Schema27Rows(GroupIndex).WorkCount = 0 AndAlso _
                (StateText = "unconditional" OrElse Schema27Value(DecisionIndex, 3) = "1"))
            If (Schema27Value(DecisionIndex, 4) = "1") <> (ExpectedSelection <> 0) Then Return 0
        End If
        If Schema27Value(DecisionIndex, 4) = "1" Then Schema27Rows(GroupIndex).WorkCount = -1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("PPS")
    Do While RowIndex > 0
        DecisionIndex = Schema27Find("PPD", Schema27Value(RowIndex, 2))
        If DecisionIndex = 0 OrElse Schema27Value(DecisionIndex, 4) <> "0" Then Return 0
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

' -------------------------------------------------------------------------
' Typed AST payloads and procedure flow
' -------------------------------------------------------------------------

Function Schema27NodeKind(ByVal ClassId As LongInt) As String
    Dim As String Names = _
        "nop|load|assignment|binary-operator|unary-operator|conversion|address-of|branch|jump-table|call|" + _
        "construction|stack|memory|loop|comparison|sequence|constant|variable|index|field|dereference|label|" + _
        "argument|offset|declaration|array|conditional|literal-text|assembly|data|debug|bounds-check|" + _
        "pointer-check|scope-begin|scope-end|scope-exit|initializer|initializer-padding|" + _
        "initializer-assignment|initializer-construction|initializer-construction-list|" + _
        "initializer-scope-begin|initializer-scope-end|procedure|runtime-macro|unicode-index|"
    Dim As Integer Position = 1, NextPosition
    If ClassId < 0 OrElse ClassId > 45 Then Return ""
    For I As LongInt = 0 To ClassId
        NextPosition = InStr(Position, Names, "|")
        If NextPosition = 0 Then Return ""
        If I = ClassId Then Return Mid(Names, Position, NextPosition - Position)
        Position = NextPosition + 1
    Next I
    Return ""
End Function

Function Schema27Property(ByVal NodeId As String, ByVal PropertyText As String) As String
    Return Schema27Value(Schema27Find("K", "node", NodeId, PropertyText), 4)
End Function

Function Schema27RequiredProperties(ByRef KindText As String) As String
    Select Case KindText
    Case "constant": Return "literal-suffix"
    Case "load": Return "result-load"
    Case "assignment": Return "operator-options|initialization"
    Case "call": Return "call-kind|argument-count|copyback-count"
    Case "argument": Return "passing-mode|bytes|default-argument"
    Case "conversion": Return "conversion|float-narrowing|const-conversion"
    Case "variable", "dereference", "offset": Return "byte-offset"
    Case "index": Return "byte-offset|index-scale"
    Case "binary-operator", "unary-operator": Return "operator-options|left-pointer-arithmetic|right-pointer-arithmetic|inverse-branch"
    Case "branch": Return "operator-options|left-pointer-arithmetic|right-pointer-arithmetic|inverse-branch|branch-kind"
    Case "jump-table": Return "jump-bias|jump-span"
    Case "memory": Return "memory-operation|bytes|fill-byte"
    Case "stack": Return "stack-operation"
    Case "runtime-macro": Return "macro-operation"
    Case "sequence": Return "result-edge"
    Case "initializer", "initializer-padding", "initializer-assignment", "initializer-construction", "initializer-scope-end": Return "byte-offset|bytes"
    Case "initializer-construction-list": Return "byte-offset|element-count"
    Case "initializer-scope-begin": Return "byte-offset|bytes|array-initializer"
    Case "assembly": Return "assembly-token-count|assembly-effects"
    End Select
    Return ""
End Function

#Include "fb_linter_semantic_schema27_ast.bi"
#Include "fb_linter_semantic_schema27_macros.bi"

Function Schema27ValidateGraphs() As Integer
    Dim As Double PhaseStartedAt

    Schema27Trace("schema 27 references")
    PhaseStartedAt = Timer
    If Schema27ValidateReferences() = 0 Then
        TimingSemanticGraphReferencesSeconds += _
            ElapsedTimerSeconds(PhaseStartedAt)
        Return 0
    End If
    TimingSemanticGraphReferencesSeconds += _
        ElapsedTimerSeconds(PhaseStartedAt)
    Schema27Trace("schema 27 reference seconds=" + LTrim(Str(ElapsedTimerSeconds(PhaseStartedAt))))
    Schema27Failure = "source closure"
    Schema27Trace("schema 27 source closure")
    PhaseStartedAt = Timer
    If Schema27ValidateSourceClosure() = 0 Then Return 0
    Schema27Trace("schema 27 Schema27ValidateSourceClosure seconds=" + LTrim(Str(ElapsedTimerSeconds(PhaseStartedAt))))
    Schema27Failure = "macro graph"
    Schema27Trace("schema 27 macro graph")
    PhaseStartedAt = Timer
    If Schema27ValidateMacros() = 0 Then Return 0
    Schema27Trace("schema 27 Schema27ValidateMacros seconds=" + LTrim(Str(ElapsedTimerSeconds(PhaseStartedAt))))
    Schema27Failure = "AST payload"
    Schema27Trace("schema 27 AST payload")
    PhaseStartedAt = Timer
    If Schema27ValidateNodes() = 0 Then
        TimingSemanticGraphNodesSeconds += _
            ElapsedTimerSeconds(PhaseStartedAt)
        Return 0
    End If
    TimingSemanticGraphNodesSeconds += ElapsedTimerSeconds(PhaseStartedAt)
    Schema27Trace("schema 27 node seconds=" + LTrim(Str(ElapsedTimerSeconds(PhaseStartedAt))))
    Schema27Failure = "original array storage inputs"
    PhaseStartedAt = Timer
    If Schema27ValidateArrayStorage() = 0 Then Return 0
    Schema27Trace("schema 27 Schema27ValidateArrayStorage seconds=" + LTrim(Str(ElapsedTimerSeconds(PhaseStartedAt))))
    Schema27Failure = "procedure flow"
    Schema27Trace("schema 27 procedure flow")
    PhaseStartedAt = Timer
    If Schema27ValidateFlow() = 0 Then
        TimingSemanticGraphFlowSeconds += _
            ElapsedTimerSeconds(PhaseStartedAt)
        Return 0
    End If
    TimingSemanticGraphFlowSeconds += ElapsedTimerSeconds(PhaseStartedAt)
    Schema27Trace("schema 27 flow seconds=" + LTrim(Str(ElapsedTimerSeconds(PhaseStartedAt))))
    Schema27Failure = "procedure exits"
    Schema27Trace("schema 27 procedure exits")
    PhaseStartedAt = Timer
    If Schema27ValidateProcedureExits() = 0 Then Return 0
    Schema27Trace("schema 27 Schema27ValidateProcedureExits seconds=" + LTrim(Str(ElapsedTimerSeconds(PhaseStartedAt))))
    Schema27Failure = "sequence branch receipts"
    PhaseStartedAt = Timer
    If Schema27ValidateSequenceBranches() = 0 Then Return 0
    Schema27Trace("schema 27 Schema27ValidateSequenceBranches seconds=" + LTrim(Str(ElapsedTimerSeconds(PhaseStartedAt))))
    Schema27Failure = "unevaluated query inputs"
    PhaseStartedAt = Timer
    If Schema27ValidateQueryInputs() = 0 Then Return 0
    Schema27Trace("schema 27 Schema27ValidateQueryInputs seconds=" + LTrim(Str(ElapsedTimerSeconds(PhaseStartedAt))))
    Schema27Failure = "selected member reference roles"
    PhaseStartedAt = Timer
    If Schema27ValidateMemberSelections() = 0 Then Return 0
    Schema27Trace("schema 27 Schema27ValidateMemberSelections seconds=" + LTrim(Str(ElapsedTimerSeconds(PhaseStartedAt))))
    Schema27Failure = "selected nonfield member reference roles"
    PhaseStartedAt = Timer
    If Schema27ValidateNonfieldMembers() = 0 Then Return 0
    Schema27Trace("schema 27 Schema27ValidateNonfieldMembers seconds=" + LTrim(Str(ElapsedTimerSeconds(PhaseStartedAt))))
    Schema27Failure = "source macro call references"
    PhaseStartedAt = Timer
    If Schema27ValidateMacroCalls() = 0 Then Return 0
    Schema27Trace("schema 27 Schema27ValidateMacroCalls seconds=" + LTrim(Str(ElapsedTimerSeconds(PhaseStartedAt))))
    Schema27Failure = "select case inputs"
    PhaseStartedAt = Timer
    If Schema27ValidateSelectInputs() = 0 Then Return 0
    Schema27Trace("schema 27 Schema27ValidateSelectInputs seconds=" + LTrim(Str(ElapsedTimerSeconds(PhaseStartedAt))))
    Schema27Failure = "declaration typing inputs"
    PhaseStartedAt = Timer
    If Schema27ValidateDeclarationTypes() = 0 Then Return 0
    Schema27Trace("schema 27 Schema27ValidateDeclarationTypes seconds=" + LTrim(Str(ElapsedTimerSeconds(PhaseStartedAt))))
    Schema27Failure = "procedure typing inputs"
    PhaseStartedAt = Timer
    If Schema27ValidateProcedureTypes() = 0 Then Return 0
    Schema27Trace("schema 27 Schema27ValidateProcedureTypes seconds=" + LTrim(Str(ElapsedTimerSeconds(PhaseStartedAt))))
    Schema27Failure = "aggregate access sections"
    PhaseStartedAt = Timer
    If Schema27ValidateAggregateAccess() = 0 Then Return 0
    Schema27Trace("schema 27 Schema27ValidateAggregateAccess seconds=" + LTrim(Str(ElapsedTimerSeconds(PhaseStartedAt))))
    Schema27Failure = "scalar String declarations"
    PhaseStartedAt = Timer
    If Schema27ValidateStringDeclarations() = 0 Then Return 0
    Schema27Trace("schema 27 Schema27ValidateStringDeclarations seconds=" + LTrim(Str(ElapsedTimerSeconds(PhaseStartedAt))))
    Schema27Failure = "declaration repetition inputs"
    PhaseStartedAt = Timer
    If Schema27ValidateDeclarationRepeats() = 0 Then Return 0
    Schema27Trace("schema 27 Schema27ValidateDeclarationRepeats seconds=" + LTrim(Str(ElapsedTimerSeconds(PhaseStartedAt))))
    Schema27Failure = "procedure callback inputs"
    PhaseStartedAt = Timer
    If Schema27ValidateProcedureCallbacks() = 0 Then Return 0
    Schema27Trace("schema 27 Schema27ValidateProcedureCallbacks seconds=" + LTrim(Str(ElapsedTimerSeconds(PhaseStartedAt))))
    Schema27Failure = "original ABI header policy inputs"
    PhaseStartedAt = Timer
    If Schema27ValidateAbiPolicyInputs() = 0 Then Return 0
    Schema27Trace("schema 27 Schema27ValidateAbiPolicyInputs seconds=" + LTrim(Str(ElapsedTimerSeconds(PhaseStartedAt))))
    Schema27Failure = "source header policy inputs"
    PhaseStartedAt = Timer
    If Schema27ValidateSourceHeaderPolicies() = 0 Then Return 0
    Schema27Trace("schema 27 Schema27ValidateSourceHeaderPolicies seconds=" + LTrim(Str(ElapsedTimerSeconds(PhaseStartedAt))))
    Schema27Failure = "function result inputs"
    PhaseStartedAt = Timer
    If Schema27ValidateFunctionResultInputs() = 0 Then Return 0
    Schema27Trace("schema 27 Schema27ValidateFunctionResultInputs seconds=" + LTrim(Str(ElapsedTimerSeconds(PhaseStartedAt))))
    Schema27Failure = "explicit routine exit inputs"
    PhaseStartedAt = Timer
    If Schema27ValidateExplicitProcedureExits() = 0 Then Return 0
    Schema27Trace("schema 27 Schema27ValidateExplicitProcedureExits seconds=" + LTrim(Str(ElapsedTimerSeconds(PhaseStartedAt))))
    Schema27Failure = "accepted OPTION routes"
    PhaseStartedAt = Timer
    If Schema27ValidateOptionRoutes() = 0 Then Return 0
    Schema27Trace("schema 27 Schema27ValidateOptionRoutes seconds=" + LTrim(Str(ElapsedTimerSeconds(PhaseStartedAt))))
    Schema27Failure = "parsed array dimensions and string literals"
    PhaseStartedAt = Timer
    If Schema27ValidateParsedLiteralInputs() = 0 Then Return 0
    Schema27Trace("schema 27 Schema27ValidateParsedLiteralInputs seconds=" + LTrim(Str(ElapsedTimerSeconds(PhaseStartedAt))))
    Schema27Failure = "original namespace declarations"
    PhaseStartedAt = Timer
    If Schema27ValidateNamespaceDeclarations() = 0 Then Return 0
    Schema27Trace("schema 27 Schema27ValidateNamespaceDeclarations seconds=" + LTrim(Str(ElapsedTimerSeconds(PhaseStartedAt))))
    Schema27Failure = "aggregate field order"
    PhaseStartedAt = Timer
    If Schema27ValidateAggregateFields() = 0 Then Return 0
    Schema27Trace("schema 27 Schema27ValidateAggregateFields seconds=" + LTrim(Str(ElapsedTimerSeconds(PhaseStartedAt))))
    Schema27Failure = "enum declaration inputs"
    PhaseStartedAt = Timer
    If Schema27ValidateEnumDeclarations() = 0 Then Return 0
    Schema27Trace("schema 27 Schema27ValidateEnumDeclarations seconds=" + LTrim(Str(ElapsedTimerSeconds(PhaseStartedAt))))
    Schema27Failure = "original type declaration spelling"
    PhaseStartedAt = Timer
    If Schema27ValidateTypeDeclarationSpellings() = 0 Then Return 0
    Schema27Trace("schema 27 Schema27ValidateTypeDeclarationSpellings seconds=" + LTrim(Str(ElapsedTimerSeconds(PhaseStartedAt))))
    Schema27Failure = "original variable declaration spelling"
    PhaseStartedAt = Timer
    If Schema27ValidateVariableDeclarationSpellings() = 0 Then Return 0
    Schema27Trace("schema 27 Schema27ValidateVariableDeclarationSpellings seconds=" + LTrim(Str(ElapsedTimerSeconds(PhaseStartedAt))))
    Schema27Failure = "original member declaration spelling"
    PhaseStartedAt = Timer
    If Schema27ValidateMemberDeclarationSpellings() = 0 Then Return 0
    Schema27Trace("schema 27 Schema27ValidateMemberDeclarationSpellings seconds=" + LTrim(Str(ElapsedTimerSeconds(PhaseStartedAt))))
    Schema27Failure = "original IF conditions"
    PhaseStartedAt = Timer
    If Schema27ValidateIfConditions() = 0 Then Return 0
    Schema27Trace("schema 27 Schema27ValidateIfConditions seconds=" + LTrim(Str(ElapsedTimerSeconds(PhaseStartedAt))))
    Schema27Failure = "original IF arms"
    PhaseStartedAt = Timer
    If Schema27ValidateIfArms() = 0 Then Return 0
    Schema27Trace("schema 27 Schema27ValidateIfArms seconds=" + LTrim(Str(ElapsedTimerSeconds(PhaseStartedAt))))
    Schema27Failure = "original assignment inputs"
    PhaseStartedAt = Timer
    If Schema27ValidateAssignmentInputs() = 0 Then Return 0
    Schema27Trace("schema 27 Schema27ValidateAssignmentInputs seconds=" + LTrim(Str(ElapsedTimerSeconds(PhaseStartedAt))))
    Schema27Failure = "original assignment storage"
    PhaseStartedAt = Timer
    If Schema27ValidateAssignmentStorage() = 0 Then Return 0
    Schema27Trace("schema 27 Schema27ValidateAssignmentStorage seconds=" + LTrim(Str(ElapsedTimerSeconds(PhaseStartedAt))))
    Schema27Failure = "original logical operand storage"
    PhaseStartedAt = Timer
    If Schema27ValidateLogicalStorage() = 0 Then Return 0
    Schema27Trace("schema 27 Schema27ValidateLogicalStorage seconds=" + LTrim(Str(ElapsedTimerSeconds(PhaseStartedAt))))
    PhaseStartedAt = Timer
    If Schema27ValidateComparisonStorage() = 0 Then Return 0
    Schema27Trace("schema 27 Schema27ValidateComparisonStorage seconds=" + LTrim(Str(ElapsedTimerSeconds(PhaseStartedAt))))
    PhaseStartedAt = Timer
    If Schema27ValidateStringStorage() = 0 Then Return 0
    Schema27Trace("schema 27 Schema27ValidateStringStorage seconds=" + LTrim(Str(ElapsedTimerSeconds(PhaseStartedAt))))
    Schema27Failure = "original pointer access inputs"
    PhaseStartedAt = Timer
    If Schema27ValidatePointerOrigins() = 0 Then Return 0
    Schema27Trace("schema 27 Schema27ValidatePointerOrigins seconds=" + LTrim(Str(ElapsedTimerSeconds(PhaseStartedAt))))
    Schema27Failure = "source numeric conversion inputs"
    PhaseStartedAt = Timer
    If Schema27ValidateNumericConversions() = 0 Then Return 0
    Schema27Trace("schema 27 Schema27ValidateNumericConversions seconds=" + LTrim(Str(ElapsedTimerSeconds(PhaseStartedAt))))
    Schema27Failure = "original IIf inputs"
    PhaseStartedAt = Timer
    If Schema27ValidateIifInputs() = 0 Then Return 0
    Schema27Trace("schema 27 Schema27ValidateIifInputs seconds=" + LTrim(Str(ElapsedTimerSeconds(PhaseStartedAt))))
    Schema27Failure = "wide literal prefixes"
    PhaseStartedAt = Timer
    If Schema27ValidateWideLiterals() = 0 Then Return 0
    Schema27Trace("schema 27 Schema27ValidateWideLiterals seconds=" + LTrim(Str(ElapsedTimerSeconds(PhaseStartedAt))))
    Schema27Failure = "original expression receipts"
    PhaseStartedAt = Timer
    If ExpressionReceiptsValidate() = 0 Then Return 0
    Schema27Trace("schema 27 ExpressionReceiptsValidate seconds=" + LTrim(Str(ElapsedTimerSeconds(PhaseStartedAt))))
    Schema27Failure = "parsed expression input coverage"
    PhaseStartedAt = Timer
    If Schema27ValidateParsedExpressionInputs() = 0 Then Return 0
    Schema27Trace("schema 27 Schema27ValidateParsedExpressionInputs seconds=" + LTrim(Str(ElapsedTimerSeconds(PhaseStartedAt))))
    Schema27Failure = "preprocessor expression scopes"
    PhaseStartedAt = Timer
    If Schema27ValidatePreprocessorExpressions() = 0 Then Return 0
    Schema27Trace("schema 27 Schema27ValidatePreprocessorExpressions seconds=" + LTrim(Str(ElapsedTimerSeconds(PhaseStartedAt))))
    Schema27Failure = "original procedure header receipts"
    PhaseStartedAt = Timer
    If Schema27ValidateProcedureTyping() = 0 Then Return 0
    Schema27Trace("schema 27 Schema27ValidateProcedureTyping seconds=" + LTrim(Str(ElapsedTimerSeconds(PhaseStartedAt))))
    Schema27Failure = ""
    Return -1
End Function

#EndIf
' end of fb_linter_semantic_schema27_graphs.bi
