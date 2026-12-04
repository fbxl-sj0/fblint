' Project: fb-linter
' File: fb_linter_semantic_schema27_macros.bi
' Purpose: Validate observed macro definitions and replacement output.
' Responsibilities: Formal slots, ordered substitutions and exact arguments.
' This file intentionally does NOT run macros or callbacks a second time.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_SCHEMA27_MACROS_BI
#Define FB_LINTER_SEMANTIC_SCHEMA27_MACROS_BI

Function Schema27Stringify(ByRef ValueText As String, ByRef UnitKind As String) As String
    Dim As String QuoteText, PrefixText, UnitText, Result
    Dim As Integer UnitWidth
    If UnitKind = "bytes" Then
        UnitWidth = 1
        QuoteText = Chr(34)
        PrefixText = "$" + QuoteText
    Else
        UnitWidth = 8
        QuoteText = "00000022"
        PrefixText = "00000024" + QuoteText
    End If
    If Len(ValueText) = 0 Then Return QuoteText + QuoteText
    Result = PrefixText
    For Position As Integer = 1 To Len(ValueText) Step UnitWidth
        UnitText = Mid(ValueText, Position, UnitWidth)
        Result += UnitText
        If UnitText = QuoteText Then Result += UnitText
    Next Position
    Return Result + QuoteText
End Function

Function Schema27ValidateMacros() As Integer
    Dim As LongInt RowIndex, DefinitionIndex, InvocationIndex, ResultIndex, TokenIndex, ArgumentIndex
    Dim As LongInt Ordinal, ParameterOrdinal, StartUnit, UnitCount, OutputCount, UnitWidth
    Dim As String IdentityText, DefinitionText, KindText, ValueText, OutputText, UnitKind, ExpectedText
    RowIndex = Schema27First("MT")
    Do While RowIndex > 0
        DefinitionIndex = Schema27Find("MD", Schema27Value(RowIndex, 1))
        Ordinal = Schema27Number(RowIndex, 2)
        KindText = Schema27Value(RowIndex, 3)
        If KindText = "parameter" Then
            If Ordinal <> Schema27Rows(DefinitionIndex).WorkCount Then Return 0
            Schema27Rows(DefinitionIndex).WorkCount += 1
        Else
            If Ordinal <> Schema27Rows(DefinitionIndex).WorkValue Then Return 0
            Schema27Rows(DefinitionIndex).WorkValue += 1
            If Right(Schema27Value(DefinitionIndex, 6), 8) = "callback" Then Return 0
            If KindText = "parameter-reference" OrElse KindText = "stringify-reference" Then
                If Schema27Number(RowIndex, 4) >= Schema27Number(DefinitionIndex, 7) Then Return 0
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("MD")
    Do While RowIndex > 0
        If Schema27Rows(RowIndex).WorkCount <> Schema27Number(RowIndex, 7) Then Return 0
        If Schema27Value(RowIndex, 6) = "text" Then
            TokenIndex = Schema27Find("MT", Schema27Value(RowIndex, 1), "body", "0")
            KindText = Schema27Value(TokenIndex, 3)
            If Schema27Rows(RowIndex).WorkValue <> 1 OrElse _
               Schema20Choice(KindText, "|text|wide-text|") = 0 Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("MA")
    Do While RowIndex > 0
        InvocationIndex = Schema27Find("MI", Schema27Value(RowIndex, 1))
        DefinitionIndex = Schema27Find("MD", Schema27Value(InvocationIndex, 3))
        If Schema27Number(RowIndex, 2) >= Schema27Number(DefinitionIndex, 7) Then Return 0
        Schema27Rows(InvocationIndex).WorkCount += 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("MS")
    Do While RowIndex > 0
        IdentityText = Schema27Value(RowIndex, 1)
        InvocationIndex = Schema27Find("MI", IdentityText)
        ResultIndex = Schema27Find("ME", IdentityText)
        DefinitionText = Schema27Value(InvocationIndex, 3)
        DefinitionIndex = Schema27Find("MD", DefinitionText)
        If ResultIndex = 0 OrElse Schema27Number(RowIndex, 2) <> Schema27Rows(InvocationIndex).WorkOrdinal Then Return 0
        Schema27Rows(InvocationIndex).WorkOrdinal += 1
        StartUnit = Schema27Number(RowIndex, 6)
        UnitCount = Schema27Number(RowIndex, 7)
        OutputCount = Schema27Number(ResultIndex, 4)
        If StartUnit <> Schema27Rows(InvocationIndex).WorkValue OrElse StartUnit > OutputCount OrElse _
           UnitCount > OutputCount - StartUnit Then Return 0
        Schema27Rows(InvocationIndex).WorkValue += UnitCount
        Ordinal = Schema27Number(RowIndex, 3)
        ParameterOrdinal = Schema27Number(RowIndex, 4)
        KindText = Schema27Value(RowIndex, 5)
        Select Case KindText
        Case "parameter", "stringify"
            ArgumentIndex = Schema27Find("MA", IdentityText, LTrim(Str(ParameterOrdinal)))
            TokenIndex = Schema27Find("MT", DefinitionText, "body", LTrim(Str(Ordinal)))
            If ParameterOrdinal < 0 OrElse Ordinal < 0 OrElse ArgumentIndex = 0 OrElse TokenIndex = 0 OrElse _
               Schema27Number(TokenIndex, 4) <> ParameterOrdinal OrElse _
               Schema27Value(TokenIndex, 3) <> IIf(KindText = "parameter", "parameter-reference", "stringify-reference") Then Return 0
            UnitKind = Schema27Value(ResultIndex, 3)
            If UnitKind <> Schema27Value(ArgumentIndex, 3) Then Return 0
            ExpectedText = Schema27Value(ArgumentIndex, 4)
            If KindText = "stringify" Then ExpectedText = Schema27Stringify(ExpectedText, UnitKind)
            OutputText = Schema27Value(ResultIndex, 5)
            UnitWidth = IIf(UnitKind = "bytes", 1, 8)
            If Mid(OutputText, StartUnit * UnitWidth + 1, UnitCount * UnitWidth) <> ExpectedText Then Return 0
        Case Else
            If ParameterOrdinal <> -1 Then Return 0
            Select Case KindText
            Case "restored-delimiter"
                If Ordinal <> -1 OrElse UnitCount <> 1 Then Return 0
            Case "definition-text"
                If Ordinal <> -1 OrElse Schema27Value(DefinitionIndex, 6) <> "text" Then Return 0
            Case "callback"
                If Ordinal <> -1 OrElse Schema27Find("MC", IdentityText) = 0 Then Return 0
            Case "text"
                TokenIndex = Schema27Find("MT", DefinitionText, "body", LTrim(Str(Ordinal)))
                ValueText = Schema27Value(TokenIndex, 3)
                If Ordinal < 0 OrElse TokenIndex = 0 OrElse Schema20Choice(ValueText, "|text|wide-text|") = 0 Then Return 0
            Case Else: Return 0
            End Select
        End Select
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("MI")
    Do While RowIndex > 0
        IdentityText = Schema27Value(RowIndex, 1)
        ResultIndex = Schema27Find("ME", IdentityText)
        DefinitionIndex = Schema27Find("MD", Schema27Value(RowIndex, 3))
        If ResultIndex = 0 Then Return 0
        If Schema27Value(ResultIndex, 2) = "not-invoked" Then
            If Schema27Rows(RowIndex).WorkCount <> 0 OrElse Schema27Rows(RowIndex).WorkOrdinal <> 0 OrElse _
               Schema27Number(ResultIndex, 4) <> 0 OrElse Schema27Find("MC", IdentityText) > 0 Then Return 0
        Else
            If Schema27Rows(RowIndex).WorkCount <> Schema27Number(DefinitionIndex, 7) OrElse _
               Schema27Rows(RowIndex).WorkValue <> Schema27Number(ResultIndex, 4) Then Return 0
        End If
        If Schema27Find("MC", IdentityText) > 0 AndAlso Right(Schema27Value(DefinitionIndex, 6), 8) <> "callback" Then Return 0
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

#EndIf
' end of fb_linter_semantic_schema27_macros.bi
