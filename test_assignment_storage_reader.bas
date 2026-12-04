' Project: fb-linter regression tests
' File: test_assignment_storage_reader.bas
' Purpose: Exercise private original assignment storage indexes.
' Responsibilities: Forest counts, immutable rows and post-load missing facts.
' This file intentionally does NOT reconstruct storage from source text.

Sub RunAssignmentStorageReader()
    Dim As String ModelPath = Command(1), Mode = Mid(Command(2), 9), Types()
    Dim As LongInt Ids(), ExpectedStores = ValLng(Command(3)), ExpectedNodes = ValLng(Command(4))
    InitializeOptions
    FblintSemanticAuthoritative = -1
    FblintSemanticCompilerVersion = FBLINT_SEMANTIC_AST_CODES_VERSION
    FblintSemanticSchemaVersion = FBLINT_SEMANTIC_SCHEMA_V27
    If FblintValidateSchema27Metadata(ModelPath, Types(), Ids()) = 0 Then
        If Mode = "reject-model" Then Print "Assignment storage reject-model passed": End 0
        Print "Assignment storage model rejected: "; Schema27Failure: End 2
    End If
    If Mode = "reject-model" Then Print "Assignment storage malformed model accepted": End 1
    Schema27FieldCacheBudget = 0
    Dim As Integer Failure = (Mode <> "valid" AndAlso Mode <> "repeat")
    If Left(Mode, 8) = "missing-" Then
        Dim As String Prefix, Tag = "K"
        Dim As Integer RoleField = 3
        Select Case Mode
        Case "missing-group", "missing-group-pair": Prefix = "assignment-storage:"
        Case "missing-node", "missing-node-pair": Prefix = "assignment-tree:"
        Case "missing-marker": Tag = "H": RoleField = 5: Prefix = "assignment-tree:"
        Case "missing-destination": Tag = "LOC": Prefix = "assignment-destination:"
        Case Else: End 1
        End Select
        Dim As LongInt RowIndex = Schema27First(Tag)
        Do While RowIndex > 0
            If Left(Schema27Value(RowIndex, RoleField), Len(Prefix)) = Prefix Then Exit Do
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
        If RowIndex = 0 Then End 1
        If Right(Mode, 5) = "-pair" Then
            Dim As String Key = Schema27Value(RowIndex, 3)
            Dim As String Kind
            Dim As LongInt Statement, Ordinal, NodeId
            If AssignmentStorageKey(Key, Kind, Statement, Ordinal, NodeId) <> 1 Then End 1
            Dim As String Role = Kind + ":" + LTrim(Str(Ordinal))
            If Kind = "assignment-tree" Then Role += ":" + LTrim(Str(NodeId))
            Dim As LongInt Marker = Schema27First("H")
            Do While Marker > 0
                If Schema27Value(Marker, 5) = Role AndAlso Schema27Value(Marker, 6) = LTrim(Str(Statement)) Then Exit Do
                Marker = Schema27Rows(Marker).NextTag
            Loop
            If Marker = 0 Then End 1
            Schema27Rows(Marker).LineLength = 0
        End If
        Schema27Rows(RowIndex).LineLength = 0
    End If
    Dim As Schema27Record SavedRows()
    Dim As Schema27AliasRecord SavedAliases()
    ReDim SavedRows(0 To Schema27RowCount), SavedAliases(0 To Schema27AliasCount)
    For RowIndex As LongInt = 1 To Schema27RowCount
        Schema27Rows(RowIndex).WorkCount = RowIndex Mod 17
        Schema27Rows(RowIndex).WorkValue = RowIndex Mod 19
        Schema27Rows(RowIndex).WorkOrdinal = RowIndex Mod 23
        SavedRows(RowIndex) = Schema27Rows(RowIndex)
    Next RowIndex
    For RowIndex As LongInt = 1 To Schema27AliasCount
        SavedAliases(RowIndex) = Schema27Aliases(RowIndex)
    Next RowIndex
    Dim As String SavedPool = Schema27LinePool
    Dim As AssignmentStorage Stores()
    Dim As Long Nodes()
    Dim As LongInt StoreCount, NodeCount
    Dim As Integer Accepted
    If Mode = "budget" Then
        Accepted = IndexAssignmentStorage(Stores(), StoreCount, Nodes(), NodeCount, 0)
    Else
        Accepted = IndexAssignmentStorage(Stores(), StoreCount, Nodes(), NodeCount)
    End If
    If Failure Then
        If Accepted Then Print "Assignment storage incomplete index accepted: "; Mode: End 1
    Else
        If Accepted = 0 OrElse StoreCount <> ExpectedStores OrElse NodeCount <> ExpectedNodes Then
            Print "Assignment storage unexpected count: "; StoreCount; " nodes="; NodeCount: End 1
        End If
        If Mode = "repeat" Then
            If IndexAssignmentStorage(Stores(), StoreCount, Nodes(), NodeCount) = 0 OrElse _
               StoreCount <> ExpectedStores OrElse NodeCount <> ExpectedNodes Then End 1
        End If
    End If
    If SavedPool <> Schema27LinePool Then End 1
    For RowIndex As LongInt = 1 To Schema27RowCount
        With Schema27Rows(RowIndex)
            If .LineOffset <> SavedRows(RowIndex).LineOffset OrElse .LineLength <> SavedRows(RowIndex).LineLength OrElse _
               .KeyText <> SavedRows(RowIndex).KeyText OrElse .NextTag <> SavedRows(RowIndex).NextTag OrElse _
               .NextHash <> SavedRows(RowIndex).NextHash OrElse .AliasIndex <> SavedRows(RowIndex).AliasIndex OrElse _
               .ModuleOrdinal <> SavedRows(RowIndex).ModuleOrdinal OrElse .WorkCount <> SavedRows(RowIndex).WorkCount OrElse _
               .WorkValue <> SavedRows(RowIndex).WorkValue OrElse .WorkOrdinal <> SavedRows(RowIndex).WorkOrdinal Then End 1
        End With
    Next RowIndex
    For RowIndex As LongInt = 1 To Schema27AliasCount
        With Schema27Aliases(RowIndex)
            If .KeyText <> SavedAliases(RowIndex).KeyText OrElse .RowIndex <> SavedAliases(RowIndex).RowIndex OrElse _
               .NextHash <> SavedAliases(RowIndex).NextHash Then End 1
        End With
    Next RowIndex
    Print "Assignment storage "; Mode; " passed"
    End 0
End Sub
' end of test_assignment_storage_reader.bas
