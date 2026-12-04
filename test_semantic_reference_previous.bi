' Project: fb-linter regression tests
' File: test_semantic_reference_previous.bi
' Purpose: Retain the complete previous reference pass as an independent control.
' Responsibilities: Compare accepted relationships and equal-input validation cost.
' This file intentionally does NOT call the new row-membership helper.
#Ifndef TEST_SEMANTIC_REFERENCE_PREVIOUS_BI
#Define TEST_SEMANTIC_REFERENCE_PREVIOUS_BI

Function PreviousSchema27ValidateReferences() As Integer
    Dim As LongInt ArrayRanks(), ArrayModules()
    If Schema27ArrayRankIndex(ArrayRanks(), ArrayModules()) = 0 Then Return 0
    Dim As LongInt CallOwners(), CallWorkLeft = Schema27Count("N") * 4
    Dim As Long StaticCallTargets()
    If Schema27IndexStaticCallTargets(StaticCallTargets()) = 0 Then Return 0
    Dim As String Fields(0 To 18)
    Dim As String TagText
    Dim As LongInt SubjectIndex, TargetIndex, SourceIndex, NumberValue, LeftId, RightId
    For RowIndex As LongInt = 1 To Schema27RowCount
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
                   Schema20Choice(Fields(3), "|original-float-text|original-float-text-complete|original-float-digits|original-float-exponent|original-float-initializer|original-float-initializer-symbol|") = 0 Then Return 0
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
                ' Raw dtype bits include qualifiers. Only scalar numeric base
                ' types belong to this receipt; pointers and aggregates do not.
                Select Case NumberValue And 31
                Case 1, 2, 3, 5, 6, 8, 9, 11, 12, 13, 14, 15, 16
                Case Else: Return 0
                End Select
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

#Endif

' end of test_semantic_reference_previous.bi
