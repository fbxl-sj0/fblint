' Project: fb-linter compiler-backed arithmetic checks
' File: fb_linter_arithmetic_rules.bi
' Purpose: Diagnose numeric source operations using compiler values and types.
' Responsibilities: Division/remainder restriction policies and numeric For steps.
' This file intentionally does NOT evaluate expressions or prove timing safety.
'
' O records establish built-in operator identity even after constant folding.
' E/C records establish each operand's type and value. B/Y records establish
' numeric counter/lvalue identity and the compiler-selected storage widths.
' Source text supplies boundaries only, never an approximation of arithmetic.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.

#Ifndef FB_LINTER_ARITHMETIC_RULES_BI
#Define FB_LINTER_ARITHMETIC_RULES_BI

' -------------------------------------------------------------------------
' Exact physical operand queries and compiler value predicates
' -------------------------------------------------------------------------

Function ArithmeticTypeAt(ByVal SourceIndex As Integer, ByRef CodeText As String, _
    ByVal FirstPosition As LongInt, ByVal EndPosition As LongInt, OriginLines() As LongInt, _
    OriginColumns() As LongInt, ByRef FactIndex As LongInt, ByVal AllowBinding As Integer = 0) As Integer
    FactIndex = ConstantRangeFact(SourceIndex, CodeText, FirstPosition, EndPosition, OriginLines(), OriginColumns(), 0)
    If FactIndex >= 0 Then Return ConstantNumericTypeIndex(ConstantExpressionFacts(FactIndex).DataTypeId)
    If AllowBinding = 0 Then Return -1
    ConstantTrimRange CodeText, FirstPosition, EndPosition
    If FirstPosition < 1 OrElse EndPosition > Len(CodeText) + 1 OrElse EndPosition <= FirstPosition Then Return -1
    Return ConstantNumericBindingTypeAt(SourceIndex, OriginLines(FirstPosition), OriginColumns(FirstPosition) - 1, _
        OriginLines(EndPosition - 1), OriginColumns(EndPosition - 1))
End Function

Function ArithmeticConstantZero(ByVal FactIndex As LongInt) As Integer
    If FactIndex < 0 Then Return 0
    With ConstantExpressionFacts(FactIndex)
        Select Case .ValueKind
        Case "signed", "unsigned": Return (.ValueText = "0")
        Case "float64-bits"
            Return (.ValueText = "0x0000000000000000" OrElse .ValueText = "0x8000000000000000")
        End Select
    End With
    Return 0
End Function

Function ArithmeticConstantOne(ByVal FactIndex As LongInt, ByVal AllowFloat As Integer = 0) As Integer
    If FactIndex < 0 Then Return 0
    With ConstantExpressionFacts(FactIndex)
        Select Case .ValueKind
        Case "signed", "unsigned": Return (.ValueText = "1")
        Case "float64-bits"
            If AllowFloat <> 0 Then Return (.ValueText = "0x3FF0000000000000")
        End Select
    End With
    Return 0
End Function

Sub ArithmeticReport(ByVal SourceIndex As Integer, ByVal OperatorPosition As LongInt, _
    OriginLines() As LongInt, OriginColumns() As LongInt, ByRef RuleId As String, ByRef MessageText As String)
    ConstantReportAt ConstantExpressionSources(SourceIndex).SourcePath, OriginLines(OperatorPosition), _
        OriginColumns(OperatorPosition), RuleId, MessageText, "num"
End Sub

Sub ArithmeticCheckClaim(ByVal SourceIndex As Integer, ByVal OperatorPosition As LongInt, _
    ByRef OperatorText As String, ByVal LeftType As Integer, ByVal RightType As Integer, _
    ByVal ResultType As Integer, ByVal LeftFact As LongInt, ByVal RightFact As LongInt, _
    OriginLines() As LongInt, OriginColumns() As LongInt)
    Dim As Integer IsIntegerDivision = (Left(OperatorText, 14) = "integer-divide")
    Dim As Integer IsModulo = (Left(OperatorText, 6) = "modulo")
    Dim As Integer IntegerOperands = (ConstantNumericTypeClasses(LeftType) = "integer" AndAlso _
        ConstantNumericTypeClasses(RightType) = "integer")
    If IsIntegerDivision <> 0 Then
        If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-NUM-027", "num") Then _
            ArithmeticReport SourceIndex, OperatorPosition, OriginLines(), OriginColumns(), "FBL-NUM-027", _
                "built-in integer division discards fractional results; use `/` only when floating division is intended."
        If IntegerOperands = 0 AndAlso RuleIsEnabled("FBL-NUM-017", "num") Then _
            ArithmeticReport SourceIndex, OperatorPosition, OriginLines(), OriginColumns(), "FBL-NUM-017", _
                "built-in integer division converts a floating operand to integer before dividing; use `/` if fractional arithmetic is intended."
    End If
    If (IsIntegerDivision <> 0 OrElse IsModulo <> 0) AndAlso IntegerOperands <> 0 AndAlso _
       SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-NUM-039", "num") Then _
        ArithmeticReport SourceIndex, OperatorPosition, OriginLines(), OriginColumns(), "FBL-NUM-039", _
            "selected policy forbids built-in integer division and remainder; audit constant-time requirements separately, since this is not proof of a timing leak."
    If OperatorText = "divide" AndAlso SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-NUM-032", "num") AndAlso _
       ArithmeticConstantZero(LeftFact) AndAlso ArithmeticConstantZero(RightFact) Then _
        ArithmeticReport SourceIndex, OperatorPosition, OriginLines(), OriginColumns(), "FBL-NUM-032", _
            "floating division of compiler-valued zero by zero produces NaN; make intentional NaN construction explicit."
End Sub

' -------------------------------------------------------------------------
' Built-in binary expressions, including folds and helper-call lowering
' -------------------------------------------------------------------------

Sub ArithmeticCheckExpression(ByVal SourceIndex As Integer, ByVal EntryIndex As LongInt, _
    ByRef CodeText As String, OriginLines() As LongInt, OriginColumns() As LongInt, ByVal OptionEscapeActive As Integer)
    Dim As LongInt FirstPosition
    Dim As LongInt EndPosition
    Dim As LongInt Position
    Dim As LongInt WordEnd
    Dim As LongInt OperatorEnd
    Dim As LongInt Depth
    Dim As LongInt LeftFact
    Dim As LongInt RightFact
    Dim As Integer LeftType
    Dim As Integer RightType
    Dim As Integer ResultType
    Dim As Integer LiteralEnd
    Dim As String OperatorText
    With ConstantExpressionFacts(EntryIndex)
        Select Case .NodeClass
        Case FBLINT_SEMANTIC_NODE_CLASS_CONST
            If Len(.ValueKind) = 0 Then Exit Sub
        Case FBLINT_SEMANTIC_NODE_CLASS_BOP
            If .OperatorKind <> "builtin" Then Exit Sub
            Select Case .ConceptOperator
            Case "integer-divide", "modulo", "divide"
            Case Else: Exit Sub
            End Select
        Case FBLINT_SEMANTIC_NODE_CLASS_CALL
            ' Win32 LongInt division/remainder can become RTL helper calls
            ' with no E concept. The exact built-in O site below still owns
            ' operator identity. Ordinary calls have no such source site.
            If .OperatorKind = "overloaded" Then Exit Sub
            If Len(.ConceptOperator) > 0 AndAlso .ConceptOperator <> "integer-divide" AndAlso _
               .ConceptOperator <> "modulo" AndAlso .ConceptOperator <> "divide" Then Exit Sub
        Case Else: Exit Sub
        End Select
        ResultType = ConstantNumericTypeIndex(.DataTypeId)
        If ResultType < 0 Then Exit Sub
        FirstPosition = ConstantPointPosition(.StartLine, .StartColumn + 1, Len(CodeText), OriginLines(), OriginColumns())
        EndPosition = ConstantPointPosition(.EndLine, .EndColumn, Len(CodeText), OriginLines(), OriginColumns()) + 1
    End With
    If FirstPosition = 0 OrElse EndPosition <= 1 Then Exit Sub
    If ConstantRangeFact(SourceIndex, CodeText, FirstPosition, EndPosition, OriginLines(), OriginColumns(), 0) < 0 Then Exit Sub
    ConstantStripParens CodeText, FirstPosition, EndPosition, OptionEscapeActive
    Position = FirstPosition
    Do While Position < EndPosition
        LiteralEnd = StringLiteralEndPosition(CodeText, CInt(Position), OptionEscapeActive)
        If LiteralEnd < 0 Then Exit Sub
        If LiteralEnd > 0 Then
            Position = LiteralEnd + 1
            Continue Do
        End If
        OperatorText = ""
        OperatorEnd = Position + 1
        Select Case Mid(CodeText, Position, 1)
        Case "(", "[": Depth += 1
        Case ")", "]": Depth -= 1
        Case "\": If Depth = 0 Then OperatorText = "integer-divide"
        Case "/": If Depth = 0 Then OperatorText = "divide"
        Case Else
            If ParserIsIdentStart(Mid(CodeText, Position, 1)) Then
                WordEnd = Position + 1
                Do While WordEnd < EndPosition
                    If ParserIsIdentChar(Mid(CodeText, WordEnd, 1)) = 0 Then Exit Do
                    WordEnd += 1
                Loop
                If Depth = 0 AndAlso UCase(Mid(CodeText, Position, WordEnd - Position)) = "MOD" Then OperatorText = "modulo"
                OperatorEnd = WordEnd
            End If
        End Select
        If Depth < 0 Then Exit Sub
        If Len(OperatorText) > 0 AndAlso ConstantOperationAt(SourceIndex, OriginLines(Position), OriginColumns(Position) - 1, _
            OriginLines(OperatorEnd - 1), OriginColumns(OperatorEnd - 1), OperatorText) Then
            LeftType = ArithmeticTypeAt(SourceIndex, CodeText, FirstPosition, Position, OriginLines(), OriginColumns(), LeftFact)
            RightType = ArithmeticTypeAt(SourceIndex, CodeText, OperatorEnd, EndPosition, OriginLines(), OriginColumns(), RightFact)
            If LeftType >= 0 AndAlso RightType >= 0 Then
                ' x Mod 1 can fold to zero even when x is not a constant.
                ' The built-in O site and exact typed operands establish the
                ' arithmetic claim; only value-specific checks require C.
                ArithmeticCheckClaim SourceIndex, Position, OperatorText, LeftType, RightType, ResultType, _
                    LeftFact, RightFact, OriginLines(), OriginColumns()
            End If
        End If
        Position = OperatorEnd
    Loop
End Sub

' -------------------------------------------------------------------------
' Compound assignments: compiler operator sites plus exact typed operands
' -------------------------------------------------------------------------

Sub ArithmeticAssignmentBounds(ByRef CodeText As String, ByVal OperatorStart As LongInt, ByVal OperatorEnd As LongInt, _
    ByVal OptionEscapeActive As Integer, ByRef FirstPosition As LongInt, ByRef EndPosition As LongInt)
    Dim As LongInt Position = 1
    Dim As LongInt Depth
    Dim As LongInt WordEnd
    Dim As Integer LiteralEnd
    Dim As String WordText
    FirstPosition = 1
    EndPosition = Len(CodeText) + 1
    Do While Position <= Len(CodeText)
        LiteralEnd = StringLiteralEndPosition(CodeText, CInt(Position), OptionEscapeActive)
        If LiteralEnd < 0 Then
            EndPosition = 0
            Exit Sub
        End If
        If LiteralEnd > 0 Then
            Position = LiteralEnd + 1
            Continue Do
        End If
        WordEnd = Position + 1
        Select Case Mid(CodeText, Position, 1)
        Case "(", "[": Depth += 1
        Case ")", "]": Depth -= 1
        Case ":"
            If Depth = 0 Then
                If Position < OperatorStart Then FirstPosition = Position + 1
                If Position >= OperatorEnd Then
                    EndPosition = Position
                    Exit Sub
                End If
            End If
        Case Else
            If ParserIsIdentStart(Mid(CodeText, Position, 1)) Then
                Do While WordEnd <= Len(CodeText)
                    If ParserIsIdentChar(Mid(CodeText, WordEnd, 1)) = 0 Then Exit Do
                    WordEnd += 1
                Loop
                WordText = UCase(Mid(CodeText, Position, WordEnd - Position))
                If Depth = 0 AndAlso (WordText = "THEN" OrElse WordText = "ELSE") Then
                    If Position < OperatorStart Then FirstPosition = WordEnd
                    If Position >= OperatorEnd Then
                        EndPosition = Position
                        Exit Sub
                    End If
                End If
            End If
        End Select
        If Depth < 0 Then
            EndPosition = 0
            Exit Sub
        End If
        Position = WordEnd
    Loop
End Sub

Sub ArithmeticCheckAssignments(ByVal SourceIndex As Integer, ByRef CodeText As String, _
    OriginLines() As LongInt, OriginColumns() As LongInt, ByVal OptionEscapeActive As Integer)
    Dim As LongInt EntryIndex
    Dim As LongInt OperatorStart
    Dim As LongInt OperatorEnd
    Dim As LongInt FirstPosition
    Dim As LongInt EndPosition
    Dim As LongInt LeftFact
    Dim As LongInt RightFact
    Dim As Integer LeftType
    Dim As Integer RightType
    For LineNumber As LongInt = OriginLines(1) To OriginLines(Len(CodeText))
        EntryIndex = ConstantOperationLineHeads(ConstantExpressionLineHash(SourceIndex, LineNumber)) - 1
        Do While EntryIndex >= 0
            If EntryIndex >= ConstantOperationFactCount Then Exit Do
            With ConstantOperationFacts(EntryIndex)
                If .SourceIndex = SourceIndex AndAlso .StartLine = LineNumber AndAlso _
                   (.OperatorText = "integer-divide-assign" OrElse .OperatorText = "modulo-assign") Then
                    OperatorStart = ConstantPointPosition(.StartLine, .StartColumn + 1, Len(CodeText), OriginLines(), OriginColumns())
                    OperatorEnd = ConstantPointPosition(.EndLine, .EndColumn, Len(CodeText), OriginLines(), OriginColumns()) + 1
                    If OperatorStart > 0 AndAlso OperatorEnd > 1 AndAlso _
                       ConstantOperationAt(SourceIndex, .StartLine, .StartColumn, .EndLine, .EndColumn, .OperatorText) Then
                        ArithmeticAssignmentBounds CodeText, OperatorStart, OperatorEnd, OptionEscapeActive, FirstPosition, EndPosition
                        LeftType = ArithmeticTypeAt(SourceIndex, CodeText, FirstPosition, OperatorStart, OriginLines(), OriginColumns(), LeftFact, -1)
                        RightType = ArithmeticTypeAt(SourceIndex, CodeText, OperatorEnd, EndPosition, OriginLines(), OriginColumns(), RightFact)
                        If LeftType >= 0 AndAlso RightType >= 0 Then _
                            ArithmeticCheckClaim SourceIndex, OperatorStart, .OperatorText, LeftType, RightType, -1, _
                                LeftFact, RightFact, OriginLines(), OriginColumns()
                    End If
                End If
                EntryIndex = .LineNext - 1
            End With
        Loop
    Next LineNumber
End Sub

' -------------------------------------------------------------------------
' Numeric For counters: compiler identity and complete physical bound slots
' -------------------------------------------------------------------------

Sub ArithmeticCheckForHeaders(ByVal SourceIndex As Integer, ByRef CodeText As String, _
    OriginLines() As LongInt, OriginColumns() As LongInt, ByVal OptionEscapeActive As Integer)
    Dim As LongInt Position = 1
    Dim As LongInt WordEnd
    Dim As LongInt ForPosition
    Dim As LongInt CounterStart
    Dim As LongInt CounterEnd
    Dim As LongInt InitialStart
    Dim As LongInt FinalStart
    Dim As LongInt StepPosition
    Dim As LongInt StepStart
    Dim As LongInt HeaderEnd
    Dim As LongInt Depth
    Dim As LongInt FactIndex
    Dim As Integer CounterType
    Dim As Integer LiteralEnd
    Dim As String WordText
    Dim As String SourcePath = ConstantExpressionSources(SourceIndex).SourcePath
    Do While Position <= Len(CodeText)
        LiteralEnd = StringLiteralEndPosition(CodeText, CInt(Position), OptionEscapeActive)
        If LiteralEnd < 0 Then Exit Sub
        If LiteralEnd > 0 Then
            Position = LiteralEnd + 1
            Continue Do
        End If
        If ParserIsIdentStart(Mid(CodeText, Position, 1)) = 0 Then
            Position += 1
            Continue Do
        End If
        WordEnd = Position + 1
        Do While WordEnd <= Len(CodeText)
            If ParserIsIdentChar(Mid(CodeText, WordEnd, 1)) = 0 Then Exit Do
            WordEnd += 1
        Loop
        If UCase(Mid(CodeText, Position, WordEnd - Position)) <> "FOR" Then
            Position = WordEnd
            Continue Do
        End If
        ForPosition = Position
        CounterStart = WordEnd
        HeaderEnd = Len(CodeText) + 1
        ConstantTrimRange CodeText, CounterStart, HeaderEnd
        If ParserIsIdentStart(Mid(CodeText, CounterStart, 1)) = 0 Then
            Position = WordEnd
            Continue Do
        End If
        CounterEnd = CounterStart + 1
        Do While CounterEnd < HeaderEnd
            If ParserIsIdentChar(Mid(CodeText, CounterEnd, 1)) = 0 Then Exit Do
            CounterEnd += 1
        Loop
        If InStr("%&!#$", Mid(CodeText, CounterEnd, 1)) > 0 Then CounterEnd += 1
        CounterType = ConstantNumericBindingTypeAt(SourceIndex, OriginLines(CounterStart), OriginColumns(CounterStart) - 1, _
            OriginLines(CounterEnd - 1), OriginColumns(CounterEnd - 1))
        If CounterType < 0 Then
            Position = CounterEnd
            Continue Do
        End If
        Position = CounterEnd
        InitialStart = 0
        FinalStart = 0
        StepPosition = 0
        StepStart = 0
        Depth = 0
        Dim As LongInt ToPosition = 0
        Do While Position < HeaderEnd
            LiteralEnd = StringLiteralEndPosition(CodeText, CInt(Position), OptionEscapeActive)
            If LiteralEnd < 0 Then Exit Sub
            If LiteralEnd > 0 Then
                Position = LiteralEnd + 1
                Continue Do
            End If
            WordEnd = Position + 1
            Select Case Mid(CodeText, Position, 1)
            Case "(", "[": Depth += 1
            Case ")", "]": Depth -= 1
            Case ":"
                If Depth = 0 Then
                    HeaderEnd = Position
                    Exit Do
                End If
            Case "="
                If Depth = 0 AndAlso InitialStart = 0 Then
                    InitialStart = Position + 1
                    If Mid(CodeText, InitialStart, 1) = ">" Then InitialStart += 1
                End If
            Case Else
                If ParserIsIdentStart(Mid(CodeText, Position, 1)) Then
                    Do While WordEnd < HeaderEnd
                        If ParserIsIdentChar(Mid(CodeText, WordEnd, 1)) = 0 Then Exit Do
                        WordEnd += 1
                    Loop
                    WordText = UCase(Mid(CodeText, Position, WordEnd - Position))
                    If Depth = 0 AndAlso WordText = "TO" AndAlso InitialStart > 0 Then
                        ToPosition = Position
                        FinalStart = WordEnd
                    ElseIf Depth = 0 AndAlso WordText = "STEP" AndAlso FinalStart > 0 Then
                        StepPosition = Position
                        StepStart = WordEnd
                    End If
                End If
            End Select
            If Depth < 0 Then Exit Do
            Position = WordEnd
        Loop
        If InitialStart = 0 OrElse FinalStart = 0 OrElse Depth <> 0 Then Continue Do
        Dim As LongInt FinalEnd = HeaderEnd
        If StepPosition > 0 Then FinalEnd = StepPosition
        ' A physical counter alone cannot prove that a macro-expanded bound
        ' did not inject a Step clause. Require both complete bound expressions.
        If ArithmeticTypeAt(SourceIndex, CodeText, InitialStart, ToPosition, OriginLines(), OriginColumns(), FactIndex) < 0 OrElse _
           ArithmeticTypeAt(SourceIndex, CodeText, FinalStart, FinalEnd, OriginLines(), OriginColumns(), FactIndex) < 0 Then Continue Do
        If StepPosition = 0 Then
            If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-LOOP-015", "loop-step-style") Then _
                ConstantReportAt SourcePath, OriginLines(ForPosition), OriginColumns(ForPosition), "FBL-LOOP-015", _
                    "numeric For counter omits an explicit Step clause; add one only when explicit-step style is preferred.", "loop"
            Continue Do
        End If
        FactIndex = ConstantRangeFact(SourceIndex, CodeText, StepStart, HeaderEnd, OriginLines(), OriginColumns())
        If FactIndex < 0 Then Continue Do
        If ArithmeticConstantZero(FactIndex) AndAlso RuleIsEnabled("FBL-LOOP-002", "loop") Then _
            ConstantReportAt SourcePath, OriginLines(StepPosition), OriginColumns(StepPosition), "FBL-LOOP-002", _
                "compiler-valued Step is zero on a built-in numeric For counter and cannot advance it; review deliberate early exits separately.", "loop"
        If (Options.Profile = "style" OrElse SelectedRuleCount > 0) AndAlso RuleIsEnabled("FBL-LOOP-014", "loop") AndAlso _
           (SelectedRuleCount = 0 OrElse RuleIsEnabled("FBL-LOOP-015", "loop-step-style") = 0) AndAlso _
           ArithmeticConstantOne(FactIndex, -1) Then _
            ConstantReportAt SourcePath, OriginLines(StepPosition), OriginColumns(StepPosition), "FBL-LOOP-014", _
                "compiler-valued Step is one, the default for this built-in numeric For counter; remove it only when redundant-step style is preferred.", "loop"
    Loop
End Sub

#EndIf
' end of fb_linter_arithmetic_rules.bi
