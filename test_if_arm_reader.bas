' Project: fb-linter regression tests
' File: test_if_arm_reader.bas
' Purpose: Exercise the production IF arm contract and private index.
' Responsibilities: Reviewed counts, immutable rows and incomplete inputs.
' This file intentionally does NOT infer expected arm roles from source text.

Sub RunIfArmReader()
    Dim As String ModelPath = Command(1), Mode = Mid(Command(2), 6), Types()
    Dim As LongInt Ids(), ExpectedArms = ValLng(Command(3)), ExpectedItems = ValLng(Command(4)), ExpectedModes = ValLng(Command(5))
    InitializeOptions
    FblintSemanticAuthoritative = -1
    FblintSemanticCompilerVersion = FBLINT_SEMANTIC_AST_CODES_VERSION
    FblintSemanticSchemaVersion = FBLINT_SEMANTIC_SCHEMA_V27
    If FblintValidateSchema27Metadata(ModelPath, Types(), Ids()) = 0 Then
        If Mode = "reject-model" Then Print "IF arm reject-model passed": End 0
        Print "IF arm model rejected: "; Schema27Failure: End 2
    End If
    If Mode = "reject-model" Then Print "IF arm malformed model accepted": End 1
    Schema27FieldCacheBudget = 0
    Dim As Integer Failure = (Mode <> "valid" AndAlso Mode <> "repeat")
    If Left(Mode, 8) = "missing-" Then
        Dim As String Prefix
        Select Case Mode
        Case "missing-mode": Prefix = "if-construct:"
        Case "missing-arm": Prefix = "if-arm:"
        Case "missing-close": Prefix = "if-arm-end:"
        Case "missing-end": Prefix = "if-end:"
        Case "missing-member", "missing-member-pair": Prefix = "if-arm-statement:"
        End Select
        If Len(Prefix) Then
            Dim As LongInt RowIndex = Schema27First("K")
            Do While RowIndex > 0
                If Left(Schema27Value(RowIndex, 3), Len(Prefix)) = Prefix Then Exit Do
                RowIndex = Schema27Rows(RowIndex).NextTag
            Loop
            If RowIndex = 0 Then End 1
            Dim As String Statement = Mid(Schema27Value(RowIndex, 3), Len(Prefix) + 1)
            Schema27Rows(RowIndex).LineLength = 0
            If Mode = "missing-member-pair" Then
                RowIndex = Schema27First("H")
                Do While RowIndex > 0
                    If Schema27Value(RowIndex, 5) = "if-arm-statement" AndAlso Schema27Value(RowIndex, 6) = Statement Then Exit Do
                    RowIndex = Schema27Rows(RowIndex).NextTag
                Loop
                If RowIndex = 0 Then End 1
                Schema27Rows(RowIndex).LineLength = 0
            End If
        ElseIf Mode = "missing-location" Then
            Dim As LongInt RowIndex = Schema27First("LOC")
            Do While RowIndex > 0
                If Schema27Value(RowIndex, 1) = "construct" AndAlso Schema27Value(RowIndex, 3) = "if-arm:1" Then Exit Do
                RowIndex = Schema27Rows(RowIndex).NextTag
            Loop
            If RowIndex = 0 Then End 1
            Schema27Rows(RowIndex).LineLength = 0
        Else
            End 1
        End If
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
    Dim As IfArmInput Inputs()
    Dim As LongInt Count, Items, Modes, RowIndex = Schema27First("K")
    Do While RowIndex > 0
        If Left(Schema27Value(RowIndex, 3), 13) = "if-construct:" Then Modes += 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As Integer Accepted
    If Mode = "budget" Then Accepted = IndexIfArmInputs(Inputs(), Count, 0) Else Accepted = IndexIfArmInputs(Inputs(), Count)
    If Failure Then
        If Accepted Then Print "IF arm incomplete index accepted: "; Mode: End 1
    Else
        If Accepted = 0 OrElse Count <> ExpectedArms OrElse Modes <> ExpectedModes Then
            Print "IF arm unexpected count: "; Count; " modes="; Modes: End 1
        End If
        For Slot As LongInt = 1 To Count
            Items += Inputs(Slot).ItemCount
        Next Slot
        If Items <> ExpectedItems Then Print "IF arm unexpected items: "; Items: End 1
        If Mode = "repeat" Then
            If IndexIfArmInputs(Inputs(), Count) = 0 OrElse Count <> ExpectedArms Then End 1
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
    Print "IF arm "; Mode; " passed"
    End 0
End Sub
' end of test_if_arm_reader.bas
