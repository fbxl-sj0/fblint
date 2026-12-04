' Project: fb-linter constructor documentation
' File: fb_linter_constructor_doc_text.bi
' Purpose: Collect explicit parameter entries from native-owned comment units.
' Responsibilities: Existing field grammar and Google/NumPy section entries.
' This file intentionally does NOT bind parameter names or inspect BASIC syntax.
#Ifndef FB_LINTER_CONSTRUCTOR_DOC_TEXT_BI
#Define FB_LINTER_CONSTRUCTOR_DOC_TEXT_BI

Type ConstructorDocTextState
    Coverage As ParameterDocCoverage
    FenceKind As Integer
    FileScope As Integer
    SectionKind As Integer
    SectionIndent As Integer
    EntryIndent As Integer
    HasEntry As Integer
    AwaitUnderline As Integer
    PendingNames As String
    PendingIndent As Integer
End Type

Private Function ConstructorDocNames(ByRef TextValue As String, ByRef Coverage As ParameterDocCoverage, _
    ByRef WorkLeft As LongInt, ByVal HasTypeEntry As Integer = 0) As Integer
    Dim As Integer Position = 1
    Do While Position <= Len(TextValue)
        Dim As Integer Ending = InStr(Position, TextValue, ",")
        If Ending = 0 Then Ending = Len(TextValue) + 1
        Dim As String NameText = Trim(Mid(TextValue, Position, Ending - Position))
        If Right(NameText, 2) = "()" OrElse Right(NameText, 2) = "[]" Then NameText = Left(NameText, Len(NameText) - 2)
        WorkLeft -= Len(NameText) + Len(Coverage.ParameterNames) + 1: If WorkLeft < 0 Then Return 0
        ' A section entry names an identifier, not arbitrary description text.
        ' Binding to an actual source formal occurs separately by native ordinal.
        Dim As Integer ValidName = (Len(NameText) > 0)
        For Index As Integer = 1 To Len(NameText)
            Dim As String Ch = LCase(Mid(NameText, Index, 1))
            If (Ch < "a" OrElse Ch > "z") AndAlso Ch <> "_" AndAlso _
               (Index = 1 OrElse Ch < "0" OrElse Ch > "9") Then ValidName = 0: Exit For
        Next Index
        NameText = UCase(NameText)
        If ValidName AndAlso InStr(Coverage.ParameterNames, Chr(0) + NameText + Chr(0)) = 0 Then _
            Coverage.ParameterNames += NameText + Chr(0)
        If ValidName AndAlso HasTypeEntry AndAlso InStr(Coverage.TypeNames, Chr(0) + NameText + Chr(0)) = 0 Then _
            Coverage.TypeNames += NameText + Chr(0)
        Position = Ending + 1
    Loop
    Return -1
End Function

Private Function ConstructorDocTextLine(ByRef TextValue As String, ByRef SourcePath As String, _
    ByVal LineNumber As Integer, ByVal ColumnStart As Integer, ByRef State As ConstructorDocTextState, _
    Scratch() As PrivateUseFinding, ByRef ScratchCount As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String) As Integer
    Dim As ParameterDocHeader UnboundHeader
    UnboundHeader.Names = Chr(0): UnboundHeader.HasAnonymous = -1
    Dim As Integer PreviousFence = State.FenceKind
    If ParameterDocLine(TextValue, SourcePath, LineNumber, ColumnStart, UnboundHeader, State.FenceKind, State.FileScope, _
        State.Coverage, Scratch(), ScratchCount, WorkLeft, FailureText) = 0 Then Return 0
    If PreviousFence OrElse State.FenceKind OrElse State.FileScope Then
        State.SectionKind = 0: State.AwaitUnderline = 0: State.PendingNames = "": Return -1
    End If
    Dim As Integer Indent, Ending
    Dim As String Content = ReturnDocContent(TextValue, Indent), LowerText = LCase(Content)
    If Len(Content) = 0 OrElse Left(LowerText, 7) = "fblint:" Then Return -1
    If Len(State.PendingNames) Then
        If Indent = State.PendingIndent AndAlso ReturnDocUnderline(Content) Then
            State.PendingNames = "": State.SectionKind = 0: Return -1
        End If
        If ConstructorDocNames(State.PendingNames, State.Coverage, WorkLeft) = 0 Then Return 0
        State.PendingNames = ""
    End If
    Dim As String CommandText = ReturnDocCommand(Content, Ending)
    If Len(CommandText) Then State.SectionKind = 0: State.AwaitUnderline = 0: Return -1
    If State.AwaitUnderline Then
        State.AwaitUnderline = 0
        If Indent = State.SectionIndent AndAlso ReturnDocUnderline(Content) Then
            State.SectionKind = 2: State.HasEntry = 0: Return -1
        End If
    End If
    Select Case LowerText
    Case "args:", "arguments:", "parameters:"
        State.SectionKind = 1: State.SectionIndent = Indent: State.HasEntry = 0: Return -1
    Case "args", "arguments", "parameters"
        State.SectionKind = 0: State.SectionIndent = Indent: State.AwaitUnderline = -1: Return -1
    End Select
    If State.SectionKind = 0 Then Return -1
    If Indent < State.SectionIndent OrElse (State.SectionKind = 1 AndAlso Indent = State.SectionIndent) Then State.SectionKind = 0: Return -1
    If State.HasEntry AndAlso Indent > State.EntryIndent Then Return -1
    Dim As Integer Separator = InStr(Content, ":")
    If State.SectionKind = 1 AndAlso Separator = 0 Then Return -1
    Dim As String LabelText = IIf(Separator > 0, Left(Content, Separator - 1), Content)
    Dim As Integer HasTypeEntry
    If State.SectionKind = 2 AndAlso Separator > 0 Then HasTypeEntry = (Len(Trim(Mid(Content, Separator + 1))) > 0)
    If State.SectionKind = 1 Then
        Dim As Integer TypeStart = InStr(LabelText, "(")
        If TypeStart > 0 Then
            ' Empty parentheses can mark a native array name before its type.
            If Mid(LabelText, TypeStart, 2) = "()" Then TypeStart = InStr(TypeStart + 2, LabelText, "(")
            If TypeStart > 0 Then
                Dim As Integer TypeEnd = InStr(TypeStart + 1, LabelText, ")")
                If TypeEnd > TypeStart Then HasTypeEntry = (Len(Trim(Mid(LabelText, TypeStart + 1, TypeEnd - TypeStart - 1))) > 0)
                LabelText = RTrim(Left(LabelText, TypeStart - 1))
            End If
        End If
    End If
    State.HasEntry = -1: State.EntryIndent = Indent
    If State.SectionKind = 2 AndAlso Separator = 0 Then
        ' Delay an untyped NumPy row until the next content line. An underline
        ' identifies a new section, which must not become a parameter name.
        State.PendingNames = LabelText: State.PendingIndent = Indent
    ElseIf ConstructorDocNames(LabelText, State.Coverage, WorkLeft, HasTypeEntry) = 0 Then
        Return 0
    End If
    Return -1
End Function

#EndIf
' end of fb_linter_constructor_doc_text.bi
