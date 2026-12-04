' Project: fb-linter compiler integration
' File: fb_linter_semantic_macro_calls.bi
' Purpose: Validate exact macro-reference identities on selected source calls.
' Responsibilities: Call targets, original expansion ownership and module closure.
' This file intentionally does NOT infer calls from names or source positions.
#Ifndef FB_LINTER_SEMANTIC_MACRO_CALLS_BI
#Define FB_LINTER_SEMANTIC_MACRO_CALLS_BI

Private Function Schema27MacroCallNumber(ByRef Text As String, ByVal Minimum As LongInt, _
    ByRef Value As LongInt) As Integer
    If Schema20Decimal(Text, 0) = 0 OrElse FblintParseSemanticInteger(Text, Value) = 0 Then Return 0
    Return Value >= Minimum AndAlso Value <= 2147483647 AndAlso Text = LTrim(Str(Value))
End Function

Function Schema27ValidateMacroCalls() As Integer
    Const Feature As String = "source-call-macro-references"
    Const Prefix As String = "source-call-macro-"
    Const CountPrefix As String = "source-call-macro-count:"
    Const LinkKey As String = "source-call-macro-reference"
    Const ObservationLimit As LongInt = 1000000
    Dim As LongInt ModuleCount = Schema27Count("M")
    Dim As UByte Available()
    Dim As LongInt Closed(), Observed(), StaticTargets(), References()
    Dim As UByte Physical()
    ReDim Available(0 To ModuleCount), Closed(0 To ModuleCount), Observed(0 To ModuleCount)
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        Dim As String ModuleText = LTrim(Str(ModuleOrdinal))
        Available(ModuleOrdinal) = Abs(Schema27Value(Schema27Find("CAP", ModuleText, Feature), 3) = "available")
        Closed(ModuleOrdinal) = -1
    Next ModuleOrdinal
    Dim As Integer IndexReady
    Dim As LongInt WorkLeft = Schema27RowCount * 8 + 8000000
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        Dim As String KeyText = Schema27Value(RowIndex, 3)
        If Left(KeyText, Len(Prefix)) = Prefix Then
            Dim As LongInt ModuleOrdinal = Schema27Rows(RowIndex).ModuleOrdinal
            If ModuleOrdinal < 1 OrElse ModuleOrdinal > ModuleCount Then Return 0
            If Available(ModuleOrdinal) = 0 OrElse Schema27Rows(RowIndex).AliasIndex <> 0 Then Return 0
            Dim As String DomainText = Schema27Value(RowIndex, 1)
            Dim As String OwnerText = Schema27Value(RowIndex, 2)
            Dim As String Payload = Schema27Value(RowIndex, 4)
            Dim As LongInt Identity, OwnerRow
            If Schema27MacroCallNumber(OwnerText, 1, Identity) = 0 Then Return 0
            If Left(KeyText, Len(CountPrefix)) = CountPrefix Then
                Dim As String ModuleText = Mid(KeyText, Len(CountPrefix) + 1)
                Dim As LongInt CountValue
                OwnerRow = Schema27Find("S", OwnerText)
                If DomainText <> "symbol" OrElse OwnerRow = 0 Then Return 0
                If Schema27MacroCallNumber(ModuleText, 1, Identity) = 0 OrElse Identity <> ModuleOrdinal OrElse _
                   Schema27MacroCallNumber(Payload, 0, CountValue) = 0 OrElse CountValue > ObservationLimit OrElse _
                   Closed(ModuleOrdinal) >= 0 OrElse Schema27Number(OwnerRow, 3) <> 8 OrElse _
                   Schema27Value(OwnerRow, 11) <> "0" OrElse Schema27Rows(OwnerRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
                Closed(ModuleOrdinal) = CountValue
            ElseIf DomainText = "node" AndAlso KeyText = LinkKey Then
                OwnerRow = Schema27Find("N", OwnerText)
                If OwnerRow = 0 OrElse Schema27Rows(OwnerRow).ModuleOrdinal <> ModuleOrdinal OrElse _
                   Schema27Number(OwnerRow, 4) <> 9 OrElse Schema27MacroCallNumber(Payload, 1, Identity) = 0 Then Return 0
                ' Build row-backed call indexes only when a link is observed.
                ' Legacy and empty modules avoid arrays proportional to the model.
                If IndexReady = 0 Then
                    ReDim StaticTargets(0 To Schema27RowCount), Physical(0 To Schema27RowCount)
                    Dim As LongInt DetailRow = Schema27First("H")
                    Do While DetailRow > 0 AndAlso WorkLeft >= 0
                        WorkLeft -= 1
                        If Schema27Value(DetailRow, 1) = "node" Then
                            Dim As LongInt NodeRow = Schema27Find("N", Schema27Value(DetailRow, 2))
                            Dim As String Relation = Schema27Value(DetailRow, 5)
                            If NodeRow > 0 Then
                                If Relation = "source-binding" AndAlso Schema27Value(DetailRow, 3) = "binding" Then Physical(NodeRow) = 1
                                If Relation = "static-target" AndAlso Schema27Value(DetailRow, 3) = "symbol" Then
                                    If StaticTargets(NodeRow) <> 0 Then Return 0
                                    StaticTargets(NodeRow) = Schema27Find("S", Schema27Value(DetailRow, 4))
                                    If StaticTargets(NodeRow) = 0 Then Return 0
                                End If
                            End If
                        End If
                        DetailRow = Schema27Rows(DetailRow).NextTag
                    Loop
                    ' MR reference identities share one producer namespace across
                    ' symbols. Open addressing rejects ambiguity without a quadratic
                    ' scan or an allocation indexed by untrusted identity values.
                    Dim As LongInt Slots = Schema27Count("MR") * 2 + 1
                    ReDim References(0 To Slots - 1)
                    DetailRow = Schema27First("MR")
                    Do While DetailRow > 0 AndAlso WorkLeft >= 0
                        WorkLeft -= 1
                        Dim As String RoleText = Schema27Value(DetailRow, 4)
                        If Schema27Value(DetailRow, 1) = "symbol" AndAlso Left(RoleText, 10) = "reference-" Then
                            Dim As String ReferenceText = Mid(RoleText, 11)
                            Dim As LongInt ReferenceId
                            If Schema27MacroCallNumber(ReferenceText, 1, ReferenceId) = 0 Then Return 0
                            Dim As LongInt Slot = ReferenceId Mod Slots
                            Do While References(Slot) <> 0 AndAlso WorkLeft >= 0
                                WorkLeft -= 1
                                If References(Slot) = ReferenceId Then Return 0
                                Slot = (Slot + 1) Mod Slots
                            Loop
                            References(Slot) = ReferenceId
                        End If
                        DetailRow = Schema27Rows(DetailRow).NextTag
                    Loop
                    Erase References
                    IndexReady = -1
                End If
                If Physical(OwnerRow) Then Return 0
                Dim As String KindText = Schema27Value(Schema27Find("K", "node", OwnerText, "call-kind"), 4)
                Dim As LongInt TargetRow
                Select Case KindText
                    Case "direct", "runtime": TargetRow = Schema27Find("S", Schema27Value(OwnerRow, 9))
                    Case "virtual": TargetRow = StaticTargets(OwnerRow)
                    Case Else: Return 0
                End Select
                If TargetRow = 0 Then Return 0
                If Schema27Number(TargetRow, 3) <> 3 OrElse Schema27Rows(TargetRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
                Dim As String TargetText = Schema27Value(TargetRow, 1)
                ' ASSERT macros select runtime procedures through the ordinary
                ' source-call parser. Their exact MR link is still required;
                ' a generated runtime helper cannot acquire one by call kind.
                If KindText = "runtime" AndAlso _
                   Schema27Value(Schema27Find("T", TargetText), 18) <> "runtime" Then Return 0
                Dim As String RoleText = "reference-" + Payload
                Dim As LongInt ReferenceRow = Schema27Find("MR", "symbol", TargetText, RoleText)
                If ReferenceRow = 0 Then Return 0
                Dim As LongInt InvocationRow = Schema27Find("MI", Schema27Value(ReferenceRow, 3))
                If InvocationRow = 0 OrElse Schema27Rows(ReferenceRow).ModuleOrdinal <> ModuleOrdinal OrElse _
                   Schema27Rows(InvocationRow).ModuleOrdinal <> ModuleOrdinal Then Return 0
                Observed(ModuleOrdinal) += 1
                If Observed(ModuleOrdinal) > ObservationLimit Then Return 0
            Else
                Return 0
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    For ModuleOrdinal As LongInt = 1 To ModuleCount
        If Available(ModuleOrdinal) AndAlso Closed(ModuleOrdinal) <> Observed(ModuleOrdinal) Then Return 0
    Next ModuleOrdinal
    Return WorkLeft >= 0
End Function

#EndIf
' end of fb_linter_semantic_macro_calls.bi
