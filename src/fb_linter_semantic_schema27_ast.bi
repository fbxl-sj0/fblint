' Project: fb-linter
' File: fb_linter_semantic_schema27_ast.bi
' Purpose: Validate observed typed AST actions and procedure transfers.
' Responsibilities: Stable payload kinds, auxiliary ownership and phase closure.
' This file intentionally does NOT invent targets for indirect or assembly flow.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SEMANTIC_SCHEMA27_AST_BI
#Define FB_LINTER_SEMANTIC_SCHEMA27_AST_BI

' N records are emitted in parent-before-child order. An ARG's right edge
' continues the ABI argument list; its left subtree is the operand and may
' contain another CALL. Propagate the owning CALL along right edges once,
' counting hidden receivers and default arguments exactly as fbc does.
' Scratch rows are reset before the subsequent procedure-flow validation.
Function Schema27ValidateCallArgumentCounts() As Integer
    Dim As LongInt RowIndex = Schema27First("N"), ParentIndex, CallIndex
    Do While RowIndex > 0
        Dim As LongInt ClassId = Schema27Number(RowIndex, 4)
        ParentIndex = Schema27Find("N", Schema27Value(RowIndex, 2))
        Dim As LongInt ParentClass = Schema27Number(ParentIndex, 4)
        Dim As Integer ChainEdge = (Schema27Value(RowIndex, 3) = "right" AndAlso _
            (ParentClass = 9 OrElse ParentClass = 22))
        If ChainEdge Then
            If ClassId <> 22 OrElse ParentIndex = 0 OrElse _
               Schema27Number(ParentIndex, 1) >= Schema27Number(RowIndex, 1) Then Return 0
            CallIndex = ParentIndex
            If ParentClass = 22 Then CallIndex = Schema27Rows(ParentIndex).WorkValue
            If CallIndex < 1 OrElse CallIndex > Schema27RowCount OrElse _
               Schema27Number(CallIndex, 4) <> 9 Then Return 0
            Schema27Rows(RowIndex).WorkValue = CallIndex
            Schema27Rows(CallIndex).WorkCount += 1
        ElseIf ClassId = 22 Then
            Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("N")
    Do While RowIndex > 0
        If Schema27Number(RowIndex, 4) = 9 Then
            Dim As LongInt CountRow = Schema27Find("K", "node", Schema27Value(RowIndex, 1), "argument-count")
            If CountRow = 0 OrElse Schema27Number(CountRow, 4) <> Schema27Rows(RowIndex).WorkCount Then Return 0
        End If
        Schema27Rows(RowIndex).WorkCount = 0
        Schema27Rows(RowIndex).WorkValue = 0
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Function Schema27ValidateNodes() As Integer
    Dim As LongInt RowIndex, NodeIndex, ParentIndex, RelatedIndex, NumberValue
    Dim As String IdentityText, KindText, PropertyText, RequiredText, ValueText, EdgeText
    Dim As String Fields(0 To 18)
    Dim As Integer Position, NextPosition
    ' N/E datatype fields carry an unsigned 32-bit compiler value. Their
    ' invalid-type sentinel is still representable; larger values must not
    ' be reduced to a different primitive by the consumer's datatype mask.
    For TypeTag As Integer = 0 To 1
        Dim As String TagText = "N"
        Dim As Integer TypeColumn = 8
        If TypeTag Then TagText = "E": TypeColumn = 12
        RowIndex = Schema27First(TagText)
        Do While RowIndex > 0
            NumberValue = Schema27Number(RowIndex, TypeColumn)
            If NumberValue < 0 OrElse NumberValue > FBLINT_SEMANTIC_MAX_INTEGER Then Return 0
            RowIndex = Schema27Rows(RowIndex).NextTag
        Loop
    Next TypeTag
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        If Schema27Value(RowIndex, 5) = "copyback-temporary" Then
            If Schema27Value(RowIndex, 1) <> "node" OrElse Schema27Value(RowIndex, 3) <> "symbol" OrElse _
               Schema27AddAlias(RowIndex, Schema27Key("copyback-temporary", Schema27Value(RowIndex, 2))) = 0 Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("K")
    Do While RowIndex > 0
        If Schema27Value(RowIndex, 1) = "node" Then
            PropertyText = Schema27Value(RowIndex, 3)
            ValueText = Schema27Value(RowIndex, 4)
            If Schema20Choice(PropertyText, "|literal-suffix|result-load|initialization|conversion|float-narrowing|const-conversion|left-pointer-arithmetic|right-pointer-arithmetic|inverse-branch|array-initializer|default-argument|") <> 0 Then
                If Schema20Flag(ValueText) = 0 Then Return 0
            ElseIf Schema20Choice(PropertyText, "|operator-options|argument-count|copyback-count|bytes|fill-byte|element-count|jump-bias|jump-span|assembly-token-count|auxiliary-ordinal|vector-width|") <> 0 Then
                If Schema20Decimal(ValueText, 0) = 0 Then Return 0
            ElseIf Schema20Choice(PropertyText, "|byte-offset|index-scale|") <> 0 Then
                If Schema20Decimal(ValueText, -1) = 0 Then Return 0
            End If
            If PropertyText = "operator-options" Then
                If FblintParseSemanticInteger(ValueText, NumberValue) = 0 OrElse NumberValue > 255 Then Return 0
            End If
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("ASM")
    Do While RowIndex > 0
        IdentityText = Schema27Value(RowIndex, 1)
        NodeIndex = Schema27Find("N", IdentityText)
        If NodeIndex = 0 OrElse Schema27Property(IdentityText, "kind") <> "assembly" OrElse _
           Schema27Number(RowIndex, 2) <> Schema27Rows(NodeIndex).WorkOrdinal Then Return 0
        Schema27Rows(NodeIndex).WorkOrdinal += 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("N")
    Do While RowIndex > 0
        IdentityText = Schema27Value(RowIndex, 1)
        KindText = Schema27Property(IdentityText, "kind")
        If Len(KindText) = 0 OrElse KindText <> Schema27NodeKind(Schema27Number(RowIndex, 4)) Then Return 0
        RequiredText = Schema27RequiredProperties(KindText) + "|"
        Position = 1
        Do While Position < Len(RequiredText)
            NextPosition = InStr(Position, RequiredText, "|")
            PropertyText = Mid(RequiredText, Position, NextPosition - Position)
            If Schema27Find("K", "node", IdentityText, PropertyText) = 0 Then Return 0
            Position = NextPosition + 1
        Loop
        Select Case KindText
        Case "constant"
            If Schema27Find("C", "node", IdentityText) = 0 Then Return 0
        Case "call"
            ValueText = Schema27Property(IdentityText, "call-kind")
            If Schema20Choice(ValueText, "|direct|runtime|indirect|virtual|") = 0 Then Return 0
        Case "argument"
            ValueText = Schema27Property(IdentityText, "passing-mode")
            If Schema20Choice(ValueText, "|default|byval|byref|bydesc|") = 0 Then Return 0
        Case "assembly"
            ValueText = Schema27Property(IdentityText, "assembly-token-count")
            If FblintParseSemanticInteger(ValueText, NumberValue) = 0 OrElse _
               NumberValue <> Schema27Rows(RowIndex).WorkOrdinal OrElse _
               Schema27Property(IdentityText, "assembly-effects") <> "unknown-memory-registers-control" Then Return 0
        End Select
        EdgeText = Schema27Value(RowIndex, 3)
        If Schema20Choice(EdgeText, "|copyback|profile-begin|profile-end|") <> 0 Then
            ParentIndex = Schema27Find("N", Schema27Value(RowIndex, 2))
            ValueText = Schema27Property(IdentityText, "auxiliary-ordinal")
            If ParentIndex = 0 OrElse Schema27Property(Schema27Value(ParentIndex, 1), "kind") <> "call" OrElse _
               FblintParseSemanticInteger(ValueText, NumberValue) = 0 Then Return 0
            Select Case EdgeText
            Case "copyback"
                RelatedIndex = Schema27Alias(Schema27Key("copyback-temporary", IdentityText))
                If RelatedIndex = 0 OrElse Schema27Number(RelatedIndex, 6) <> NumberValue OrElse _
                   NumberValue >= Schema27Number(Schema27Find("K", "node", Schema27Value(ParentIndex, 1), "copyback-count"), 4) OrElse _
                   Schema27AddAlias(RowIndex, Schema27Key("copyback-ordinal", Schema27Value(ParentIndex, 1), LTrim(Str(NumberValue)))) = 0 Then Return 0
                ' Linked copyback observations may arrive in reverse ordinal
                ' order. Require a complete unique set, not serializer order.
                Schema27Rows(ParentIndex).WorkCount += 1
            Case "profile-begin"
                If NumberValue <> 0 Then Return 0
                Schema27Rows(ParentIndex).WorkValue += 1
            Case "profile-end"
                If NumberValue <> 0 Then Return 0
                Schema27Rows(ParentIndex).WorkOrdinal += 1
            End Select
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("N")
    Do While RowIndex > 0
        IdentityText = Schema27Value(RowIndex, 1)
        If Schema27Property(IdentityText, "kind") = "call" Then
            ValueText = Schema27Property(IdentityText, "copyback-count")
            If FblintParseSemanticInteger(ValueText, NumberValue) = 0 OrElse _
               NumberValue <> Schema27Rows(RowIndex).WorkCount OrElse _
               Schema27Rows(RowIndex).WorkValue > 1 OrElse Schema27Rows(RowIndex).WorkOrdinal > 1 Then Return 0
        End If
        Schema27Rows(RowIndex).WorkCount = 0
        Schema27Rows(RowIndex).WorkValue = 0
        Schema27Rows(RowIndex).WorkOrdinal = 0
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Schema27ValidateCallArgumentCounts() = 0 Then Return 0
    Return -1
End Function

Function Schema27ValidateFlow() As Integer
    Dim As LongInt RowIndex, NodeIndex, ParentIndex, PhaseIndex, BlockIndex, TargetIndex
    Dim As LongInt NumberValue, PhaseId, RootId
    Dim As String Fields(0 To 18), IdentityText, PhaseText, KindText, KeyText
    ' Index secondary block ordinals and initializer roots separately. This
    ' keeps closure checks linear instead of repeatedly scanning whole phases.
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        If Schema27Value(RowIndex, 1) = "symbol" AndAlso Schema27Value(RowIndex, 3) = "node" AndAlso _
           Schema20Choice(Schema27Value(RowIndex, 5), "|initializer|default-initializer|") <> 0 Then
            If Schema27AddAlias(RowIndex, Schema27Key("initializer-root", Schema27Value(RowIndex, 4)), -1) = 0 Then Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("PH")
    Do While RowIndex > 0
        If Schema27Fields(RowIndex, Fields()) = 0 Then Return 0
        If Schema20Decimal(Fields(1), 0) = 0 OrElse Fields(1) = "0" OrElse _
           Schema27Find("F", Fields(2)) = 0 OrElse Fields(3) <> "pre-load" OrElse Schema20Flag(Fields(4)) = 0 Then Return 0
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("NP")
    Do While RowIndex > 0
        If Schema27Find("N", Schema27Value(RowIndex, 1)) = 0 OrElse _
           Schema27Find("PH", Schema27Value(RowIndex, 2)) = 0 Then Return 0
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("N")
    Do While RowIndex > 0
        IdentityText = Schema27Value(RowIndex, 1)
        ParentIndex = Schema27Find("N", Schema27Value(RowIndex, 2))
        If Schema27Value(RowIndex, 3) = "root" Then
            Schema27Rows(RowIndex).WorkValue = Schema27Number(RowIndex, 1)
        Else
            If ParentIndex = 0 OrElse Schema27Number(ParentIndex, 1) >= Schema27Number(RowIndex, 1) OrElse _
               Schema27Rows(ParentIndex).WorkValue < 1 Then Return 0
            Schema27Rows(RowIndex).WorkValue = Schema27Rows(ParentIndex).WorkValue
        End If
        PhaseText = Schema27Value(Schema27Find("NP", IdentityText), 2)
        If Len(PhaseText) = 0 Then
            Dim As String RootText = LTrim(Str(Schema27Rows(RowIndex).WorkValue))
            If Schema27Alias(Schema27Key("initializer-root", RootText)) = 0 AndAlso _
               Schema27Alias(Schema27Key("array-storage-root", RootText)) = 0 Then Return 0
        ElseIf Schema27Value(RowIndex, 3) = "root" Then
            PhaseIndex = Schema27Find("PH", PhaseText)
            If Schema27Value(PhaseIndex, 2) <> Schema27Value(RowIndex, 2) Then Return 0
        ElseIf PhaseText <> Schema27Value(Schema27Find("NP", Schema27Value(RowIndex, 2)), 2) Then
            Return 0
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("EV")
    Do While RowIndex > 0
        If Schema27Fields(RowIndex, Fields()) = 0 Then Return 0
        PhaseText = Schema27Value(Schema27Find("NP", Fields(1)), 2)
        If Fields(1) = Fields(2) OrElse Len(PhaseText) = 0 OrElse _
           PhaseText <> Schema27Value(Schema27Find("NP", Fields(2)), 2) OrElse Schema20Decimal(Fields(3), 0) = 0 OrElse _
           Schema20Choice(Fields(4), "|always|argument|profile-begin|call-target|profile-end|copyback|condition|true|false|result|") = 0 Then Return 0
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("CB")
    Do While RowIndex > 0
        If Schema27Fields(RowIndex, Fields()) = 0 Then Return 0
        PhaseIndex = Schema27Find("PH", Fields(2))
        If Schema20Decimal(Fields(1), 0) = 0 OrElse Fields(1) = "0" OrElse PhaseIndex = 0 OrElse _
           Schema20Decimal(Fields(3), 0) = 0 OrElse _
           Schema27AddAlias(RowIndex, Schema27Key("block-ordinal", Fields(2), Fields(3))) = 0 Then Return 0
        Schema27Rows(PhaseIndex).WorkCount += 1
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("CB")
    Do While RowIndex > 0
        PhaseIndex = Schema27Find("PH", Schema27Value(RowIndex, 2))
        If Schema27Number(RowIndex, 3) >= Schema27Rows(PhaseIndex).WorkCount Then Return 0
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("CN")
    Do While RowIndex > 0
        BlockIndex = Schema27Find("CB", Schema27Value(RowIndex, 1))
        NodeIndex = Schema27Find("N", Schema27Value(RowIndex, 2))
        If BlockIndex = 0 OrElse NodeIndex = 0 OrElse Schema27Value(RowIndex, 3) <> "0" OrElse _
           Schema27Value(NodeIndex, 3) <> "root" OrElse _
           Schema27Value(Schema27Find("NP", Schema27Value(RowIndex, 2)), 2) <> Schema27Value(BlockIndex, 2) Then Return 0
        Schema27Rows(NodeIndex).WorkCount += 1
        If Schema27Rows(NodeIndex).WorkCount > 1 Then Return 0
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Schema27Count("CB") <> Schema27Count("CN") Then Return 0
    RowIndex = Schema27First("N")
    Do While RowIndex > 0
        If Schema27Value(RowIndex, 3) = "root" AndAlso Schema27Find("NP", Schema27Value(RowIndex, 1)) > 0 AndAlso _
           Schema27Rows(RowIndex).WorkCount <> 1 Then Return 0
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("CL")
    Do While RowIndex > 0
        If Schema27Fields(RowIndex, Fields()) = 0 Then Return 0
        BlockIndex = Schema27Find("CB", Fields(3))
        NodeIndex = Schema27Find("N", Schema27Value(Schema27Find("CN", Fields(3)), 2))
        If BlockIndex = 0 OrElse NodeIndex = 0 OrElse Schema27Value(BlockIndex, 2) <> Fields(1) OrElse _
           Schema27Subject("symbol", Fields(2)) = 0 OrElse Schema27Property(Schema27Value(NodeIndex, 1), "kind") <> "label" OrElse _
           Schema27Value(NodeIndex, 9) <> Fields(2) Then Return 0
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("CE")
    Do While RowIndex > 0
        If Schema27Fields(RowIndex, Fields()) = 0 Then Return 0
        BlockIndex = Schema27Find("CB", Fields(2))
        If BlockIndex = 0 OrElse Schema27Value(BlockIndex, 2) <> Fields(1) OrElse _
           Schema20Decimal(Fields(3), 0) = 0 OrElse Schema27Subject("symbol", Fields(5), -1) = 0 Then Return 0
        Select Case Fields(4)
        Case "fallthrough"
            TargetIndex = Schema27Find("CB", Fields(3))
            If TargetIndex = 0 OrElse Schema27Value(TargetIndex, 2) <> Fields(1) OrElse Fields(5) <> "0" OrElse _
               Schema27Number(TargetIndex, 3) <> Schema27Number(BlockIndex, 3) + 1 Then Return 0
        Case "label", "conditional-label", "case-label", "default-label", "subroutine-call"
            If Fields(3) <> "0" OrElse (Fields(5) = "0" AndAlso Fields(4) <> "subroutine-call") Then Return 0
        Case "unknown-indirect", "subroutine-return", "unknown-assembly", "procedure-exit"
            If Fields(3) <> "0" OrElse Fields(5) <> "0" Then Return 0
        Case Else: Return 0
        End Select
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

#EndIf
' end of fb_linter_semantic_schema27_ast.bi
