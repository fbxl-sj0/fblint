' Project: fb-linter regression tests
' File: test_equivalent_branch_reader.bas
' Purpose: Exercise compiler-selected equivalent branch statements.
' Responsibilities: Exact findings, atomic failures and immutable shared indexes.
' This file intentionally does NOT derive expectations from native tree keys.

Sub RunEquivalentBranchReader()
    Dim As String ModelPath = Command(1), Mode = Mid(Command(2), 7), RootPath = Command(3), Types()
    Dim As LongInt Ids(), Expected = ValLng(Command(4)), RowIndex
    Dim As Integer FailureExpected, BudgetOnly
    InitializeOptions
    Options.SemanticAnalysis = -1: Options.RequireSemantic = -1: Options.Profile = "strict"
    FblintSemanticAuthoritative = -1
    FblintSemanticCompilerVersion = FBLINT_SEMANTIC_AST_CODES_VERSION
    FblintSemanticSchemaVersion = FBLINT_SEMANTIC_SCHEMA_V27
    If FblintValidateSchema27Metadata(ModelPath, Types(), Ids()) = 0 Then
        If Mode = "reject-model" Then Print "Equivalent branch reject-model passed": End 0
        Print "Equivalent branch model rejected: "; Schema27Failure: End 2
    End If
    If Mode = "reject-model" Then End 1
    If CaptureSemanticContracts(ModelPath, Types(), Ids(), "27") = 0 Then End 2
    Schema27FieldCacheBudget = 0
    Select Case Mode
    Case "disabled": Options.SemanticAnalysis = 0: Expected = 0
    Case "ignored": IgnoredRules(0) = "FBL-BOOL-009": IgnoredRuleCount = 1: Expected = 0
    Case "unavailable": Schema27FactsComplete = 0: FailureExpected = -1
    Case "missing-contracts": ContractFactsComplete = 0: FailureExpected = -1
    Case "unknown-producer": FblintSemanticCompilerVersion = "unknown": FailureExpected = -1
    Case "source-revision": FailureExpected = -1
    Case "missing-arm-capability", "missing-native-capability"
        Dim As String Capability = IIf(Mode = "missing-arm-capability", "if-arm-inputs", "lowered-ast")
        RowIndex = Schema27Find("CAP", "1", Capability)
        If RowIndex = 0 Then End 1
        Schema27Rows(RowIndex).KeyText = "fixture-missing-capability": FailureExpected = -1
    Case "missing-mode", "missing-member", "missing-marker", "missing-location", "missing-ownership", "missing-constant", "missing-call-count", "missing-conversion"
        Dim As String Tag = "K", Domain = "symbol", KeyPrefix = "if-construct:"
        Select Case Mode
        Case "missing-member": KeyPrefix = "if-arm-statement:"
        Case "missing-marker": Tag = "H": Domain = "symbol"
        Case "missing-location": Tag = "LOC": Domain = "construct"
        Case "missing-ownership": Tag = "OWN": Domain = "node"
        Case "missing-constant": Tag = "C": Domain = "node"
        Case "missing-call-count": Domain = "node": KeyPrefix = "argument-count"
        Case "missing-conversion": Domain = "node": KeyPrefix = "conversion"
        End Select
        RowIndex = Schema27First(Tag)
        Do While RowIndex > 0
            If Schema27Value(RowIndex, 1) = Domain Then
                Select Case Mode
                Case "missing-marker": If Schema27Value(RowIndex, 5) = "if-construct" Then Exit Do
                Case "missing-location": If Left(Schema27Value(RowIndex, 3), 7) = "if-arm:" Then Exit Do
                Case "missing-ownership"
                    Dim As LongInt NodeRow = Schema27Find("N", Schema27Value(RowIndex, 2))
                    If Schema27Value(NodeRow, 3) = "root" AndAlso Schema27Number(NodeRow, 4) = EQUIVALENT_BRANCH_NODE_ASSIGN Then Exit Do
                Case "missing-constant"
                    Dim As LongInt OwnerRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", Schema27Value(RowIndex, 2)), 3))
                    Dim As LongInt MemberRow = Schema27Find("K", "symbol", Schema27Value(OwnerRow, 4), "if-arm-statement:" + Schema27Value(OwnerRow, 1))
                    If MemberRow > 0 Then Exit Do
                Case "missing-call-count", "missing-conversion"
                    If Schema27Value(RowIndex, 3) = KeyPrefix Then
                        Dim As LongInt OwnerRow = Schema27Find("ST", Schema27Value(Schema27Find("OWN", "node", Schema27Value(RowIndex, 2)), 3))
                        Dim As LongInt NodeId = Schema27Number(RowIndex, 2)
                        If NodeId > 0 AndAlso NodeId <= UBound(ContractNodes) Then
                            Dim As LongInt RootId = ContractNodes(NodeId).RootId
                            If RootId > 0 AndAlso RootId <= UBound(ContractNodes) AndAlso _
                               (ContractNodes(RootId).ClassId = EQUIVALENT_BRANCH_NODE_ASSIGN OrElse _
                                ContractNodes(RootId).ClassId = FBLINT_SEMANTIC_NODE_CLASS_CALL) AndAlso _
                               Schema27Find("K", "symbol", Schema27Value(OwnerRow, 4), "if-arm-statement:" + Schema27Value(OwnerRow, 1)) > 0 Then Exit Do
                        End If
                    End If
                Case Else
                    If Left(Schema27Value(RowIndex, 3), Len(KeyPrefix)) = KeyPrefix Then Exit Do
                End Select
            End If
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
        If RowIndex = 0 Then Print "Equivalent branch mutation missing: "; Mode: End 1
        Schema27Rows(RowIndex).LineLength = 0: FailureExpected = -1
    Case "publication-budget"
        For Bucket As Integer = 0 To FINDING_HASH_SIZE - 1
            FindingHashBucketCounts(Bucket) = &H7FFFFFFF
        Next Bucket
        FailureExpected = -1
    Case "key-budget"
        Dim As LongInt WorkLeft, NodeRow = Schema27First("N")
        Dim As String FailureText, KeyText = EquivalentBranchNodeKey(Schema27Number(NodeRow, 1), 0, 0, WorkLeft, FailureText)
        If Len(KeyText) OrElse WorkLeft >= 0 Then End 1
        BudgetOnly = -1: Expected = 0
    End Select
    Dim As Schema27Record SavedRows()
    Dim As Schema27AliasRecord SavedAliases()
    ReDim SavedRows(0 To Schema27RowCount): ReDim SavedAliases(0 To Schema27AliasCount)
    For RowIndex = 1 To Schema27RowCount
        Schema27Rows(RowIndex).WorkCount = RowIndex + 71
        Schema27Rows(RowIndex).WorkValue = RowIndex + 73
        Schema27Rows(RowIndex).WorkOrdinal = RowIndex + 79
        SavedRows(RowIndex) = Schema27Rows(RowIndex)
    Next RowIndex
    For RowIndex = 1 To Schema27AliasCount
        SavedAliases(RowIndex) = Schema27Aliases(RowIndex)
    Next RowIndex
    Dim As String SavedPool = Schema27LinePool
    If BudgetOnly = 0 Then RunEquivalentBranchChecks RootPath
    If FailureExpected Then
        If OperationalErrorCount = 0 OrElse FindingCount <> 0 Then
            Print "Equivalent branch partial result: "; Mode; " failures="; OperationalErrorCount; " findings="; FindingCount: End 1
        End If
    Else
        If OperationalErrorCount <> 0 OrElse FindingCount <> Expected Then
            Print "Equivalent branch unexpected result: "; Mode; " failures="; OperationalErrorCount; " findings="; FindingCount: End 1
        End If
        If Mode = "repeat" Then
            RunEquivalentBranchChecks RootPath
            If OperationalErrorCount <> 0 OrElse FindingCount <> Expected Then End 1
        End If
    End If
    If SavedPool <> Schema27LinePool Then End 1
    For RowIndex = 1 To Schema27RowCount
        With Schema27Rows(RowIndex)
            If .LineOffset <> SavedRows(RowIndex).LineOffset OrElse .LineLength <> SavedRows(RowIndex).LineLength OrElse _
               .KeyText <> SavedRows(RowIndex).KeyText OrElse .NextTag <> SavedRows(RowIndex).NextTag OrElse _
               .NextHash <> SavedRows(RowIndex).NextHash OrElse .AliasIndex <> SavedRows(RowIndex).AliasIndex OrElse _
               .ModuleOrdinal <> SavedRows(RowIndex).ModuleOrdinal OrElse .WorkCount <> SavedRows(RowIndex).WorkCount OrElse _
               .WorkValue <> SavedRows(RowIndex).WorkValue OrElse .WorkOrdinal <> SavedRows(RowIndex).WorkOrdinal Then End 1
        End With
    Next RowIndex
    For RowIndex = 1 To Schema27AliasCount
        With Schema27Aliases(RowIndex)
            If .KeyText <> SavedAliases(RowIndex).KeyText OrElse .RowIndex <> SavedAliases(RowIndex).RowIndex OrElse _
               .NextHash <> SavedAliases(RowIndex).NextHash Then End 1
        End With
    Next RowIndex
    Print "Equivalent branch "; Mode; " passed; findings="; FindingCount
    End 0
End Sub
' end of test_equivalent_branch_reader.bas
