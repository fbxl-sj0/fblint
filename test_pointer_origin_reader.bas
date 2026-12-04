' Project: fb-linter regression tests
' File: test_pointer_origin_reader.bas
' Purpose: Exercise the production reader's original pointer input closure.
' Responsibilities: Independent model acceptance and malformed group rejection.
' This file intentionally does NOT parse pointer roles from source text.
Dim As String OriginTypes(), OriginModel = Command(1), OriginMode = Command(2)
Dim As LongInt OriginIds()
Dim As Integer OriginAccepted = FblintValidateSchema27Metadata(OriginModel, OriginTypes(), OriginIds())
If (OriginMode = "reject") <> (OriginAccepted = 0) Then
    Print "Pointer origin unexpected reader result: "; OriginMode; " "; Schema27Failure
    End 1
End If
If OriginMode = "reject" Then
    Print "Pointer origin reject passed"
    End 0
End If

' Consumers can validate the same accepted model more than once. Their
' coverage index must not take over another pass's row or alias scratch.
Schema27FieldCacheBudget = 0
Dim As LongInt OriginRow
Dim As Integer OriginExpected = -1
Select Case OriginMode
Case "accept"
Case "remove-origin", "remove-group", "remove-owner"
    OriginRow = Schema27First("H")
    Do While OriginRow > 0
        If Schema27Value(OriginRow, 5) = "pointer-dereference-input" Then Exit Do
        OriginRow = Schema27Rows(OriginRow).NextTag
    Loop
    If OriginRow = 0 Then End 1
    If OriginMode = "remove-origin" Then
        Schema27Rows(OriginRow).LineLength = 0
    ElseIf OriginMode = "remove-group" Then
        OriginRow = Schema27Find("K", "expression", Schema27Value(OriginRow, 2), "pointer-dereference-operand")
        If OriginRow = 0 Then End 1
        Schema27Rows(OriginRow).KeyText = "fixture-missing-pointer-group"
    Else
        OriginRow = Schema27Find("OWN", "expression", Schema27Value(OriginRow, 4))
        If OriginRow = 0 Then End 1
        Schema27Rows(OriginRow).KeyText = "fixture-missing-pointer-owner"
    End If
    OriginExpected = 0
Case Else
    End 1
End Select
Dim As Schema27Record OriginRows()
Dim As Schema27AliasRecord OriginAliases()
ReDim OriginRows(0 To Schema27RowCount): ReDim OriginAliases(0 To Schema27AliasCount)
For OriginRow = 1 To Schema27RowCount
    Schema27Rows(OriginRow).WorkCount = OriginRow Mod 17
    Schema27Rows(OriginRow).WorkValue = OriginRow Mod 19
    Schema27Rows(OriginRow).WorkOrdinal = OriginRow Mod 23
    OriginRows(OriginRow) = Schema27Rows(OriginRow)
Next OriginRow
For OriginRow = 1 To Schema27AliasCount
    OriginAliases(OriginRow) = Schema27Aliases(OriginRow)
Next OriginRow
Dim As String OriginPool = Schema27LinePool
For Attempt As Integer = 1 To 2
    If Schema27ValidatePointerOrigins() <> OriginExpected Then End 1
Next Attempt
If OriginPool <> Schema27LinePool Then End 1
For OriginRow = 1 To Schema27RowCount
    With Schema27Rows(OriginRow)
        If .LineOffset <> OriginRows(OriginRow).LineOffset OrElse .LineLength <> OriginRows(OriginRow).LineLength OrElse _
           .KeyText <> OriginRows(OriginRow).KeyText OrElse .NextTag <> OriginRows(OriginRow).NextTag OrElse _
           .NextHash <> OriginRows(OriginRow).NextHash OrElse .AliasIndex <> OriginRows(OriginRow).AliasIndex OrElse _
           .ModuleOrdinal <> OriginRows(OriginRow).ModuleOrdinal OrElse .WorkCount <> OriginRows(OriginRow).WorkCount OrElse _
           .WorkValue <> OriginRows(OriginRow).WorkValue OrElse .WorkOrdinal <> OriginRows(OriginRow).WorkOrdinal Then End 1
    End With
Next OriginRow
For OriginRow = 1 To Schema27AliasCount
    With Schema27Aliases(OriginRow)
        If .KeyText <> OriginAliases(OriginRow).KeyText OrElse .RowIndex <> OriginAliases(OriginRow).RowIndex OrElse _
           .NextHash <> OriginAliases(OriginRow).NextHash Then End 1
    End With
Next OriginRow
Print "Pointer origin "; OriginMode; " passed"
End 0
' end of test_pointer_origin_reader.bas
