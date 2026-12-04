' Project: fb-linter return documentation
' File: fb_linter_return_doc_text.bi
' Purpose: Read structured return descriptions from accepted comment text.
' Responsibilities: Field/section grammar, continuations and example exclusions.
' This file intentionally does NOT discover comments or infer procedure kinds.
#Ifndef FB_LINTER_RETURN_DOC_TEXT_BI
#Define FB_LINTER_RETURN_DOC_TEXT_BI

Type ReturnDocTextState
    AllowPropertySummary As Integer
    SeenContent As Integer
    HasDescription As Integer
    HasReturnField As Integer
    HasTypeField As Integer
    FileScope As Integer
    FenceKind As Integer
    PendingField As Integer
    FieldIndent As Integer
    SectionKind As Integer
    SectionIndent As Integer
    AwaitUnderline As Integer
    HasSectionType As Integer
    TypeIndent As Integer
End Type

Private Function ReturnDocTypeLabel(ByRef TextValue As String) As Integer
    ' Section titles take precedence over the optional property type label.
    Select Case LCase(TextValue)
    Case "return", "returns", "arg", "args", "arguments", "parameters", "raises", "exceptions", _
         "yield", "yields", "example", "examples", "notes", "attributes", "methods", "warnings", "warns", "see also", "references"
        Return 0
    End Select
    Dim As Integer HasName
    For Index As Integer = 1 To Len(TextValue)
        Dim As String Ch = LCase(Mid(TextValue, Index, 1))
        If (Ch >= "a" AndAlso Ch <= "z") OrElse Ch = "_" Then
            HasName = -1
        ElseIf (Ch < "0" OrElse Ch > "9") AndAlso InStr(" .*[](),|?", Ch) = 0 Then
            Return 0
        End If
    Next Index
    Return HasName
End Function

Private Function ReturnDocContent(ByRef TextValue As String, ByRef Indent As Integer) As String
    Dim As Integer Position = 1
    Do
        Indent = 0
        Do While Position <= Len(TextValue)
            Dim As String Ch = Mid(TextValue, Position, 1)
            If Ch = " " Then
                Indent += 1
            ElseIf Ch = Chr(9) Then
                ' Documentation sections follow CommonMark's four-column tabs.
                Indent += 4 - (Indent Mod 4)
            ElseIf Ch <> Chr(12) Then
                Exit Do
            End If
            Position += 1
        Loop
        Dim As String Ch = Mid(TextValue, Position, 1)
        If Ch <> "'" AndAlso Ch <> "*" AndAlso Ch <> "!" Then Exit Do
        Position += 1
    Loop
    Return RTrim(Mid(TextValue, Position))
End Function

Private Function ReturnDocCommand(ByRef TextValue As String, ByRef Ending As Integer) As String
    Ending = 1
    Dim As String MarkerText = Left(TextValue, 1)
    If MarkerText <> "@" AndAlso MarkerText <> "\" AndAlso MarkerText <> ":" Then Return ""
    Ending = 2
    Do While Ending <= Len(TextValue)
        Dim As String Ch = LCase(Mid(TextValue, Ending, 1))
        If Ch < "a" OrElse Ch > "z" Then Exit Do
        Ending += 1
    Loop
    Dim As String ResultText = LCase(Mid(TextValue, 2, Ending - 2))
    If MarkerText = ":" Then
        If Mid(TextValue, Ending, 1) <> ":" Then Return ""
    ElseIf Ending <= Len(TextValue) Then
        Dim As String Ch = Mid(TextValue, Ending, 1)
        If Ch <> ":" AndAlso Ch <> " " AndAlso Ch <> Chr(9) AndAlso Ch <> "{" Then Return ""
    End If
    If Mid(TextValue, Ending, 1) = ":" Then Ending += 1
    Return ResultText
End Function

Private Function ReturnDocUnderline(ByRef TextValue As String) As Integer
    If Len(TextValue) = 0 Then Return 0
    For Index As Integer = 1 To Len(TextValue)
        Dim As String Ch = Mid(TextValue, Index, 1)
        If Ch <> "-" AndAlso Ch <> "=" Then Return 0
    Next Index
    Return -1
End Function

Private Function ReturnDocTextLine(ByRef TextValue As String, ByRef State As ReturnDocTextState, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    WorkLeft -= Len(TextValue) + 1: If WorkLeft < 0 Then Return 0
    Dim As Integer Indent, Ending
    Dim As String Content = ReturnDocContent(TextValue, Indent), LowerText = LCase(Content)
    Dim As String CommandText = ReturnDocCommand(Content, Ending)
    Dim As String FenceText = Left(Content, 1)
    If Left(Content, 3) = "```" OrElse Left(Content, 3) = "~~~" Then
        Dim As Integer FenceBase = IIf(FenceText = "`", 1000, 2000), FenceLength
        Do While FenceLength < Len(Content)
            If Mid(Content, FenceLength + 1, 1) <> FenceText Then Exit Do
            FenceLength += 1
        Loop
        If FenceLength > 999 Then FailureText = "return documentation fence is too long": Return 0
        If State.FenceKind = 0 Then
            State.FenceKind = FenceBase + FenceLength
        ElseIf State.FenceKind >= FenceBase AndAlso State.FenceKind < FenceBase + 1000 Then
            If FenceLength >= State.FenceKind - FenceBase AndAlso Len(Trim(Mid(Content, FenceLength + 1))) = 0 Then State.FenceKind = 0
        End If
        State.PendingField = 0: State.SectionKind = 0: Return -1
    End If
    If State.FenceKind Then
        If (State.FenceKind = 2 AndAlso CommandText = "endcode") OrElse _
           (State.FenceKind = 3 AndAlso CommandText = "endverbatim") OrElse _
           (State.FenceKind = 4 AndAlso CommandText = "enduml") Then State.FenceKind = 0
        Return -1
    End If
    Select Case CommandText
    Case "code": State.FenceKind = 2
    Case "verbatim": State.FenceKind = 3
    Case "startuml": State.FenceKind = 4
    Case "file": State.FileScope = -1
    End Select
    If State.FenceKind OrElse State.FileScope Then State.PendingField = 0: State.SectionKind = 0: Return -1
    If Left(LowerText, 7) = "fblint:" Then Return -1
    If Len(Content) AndAlso State.SeenContent = 0 Then
        State.SeenContent = -1
        ' Google-style property summaries put the result type before a colon
        ' on the first content line. Only a compiler-selected getter enables
        ' this convention; the same prose on a Function is not a return field.
        If State.AllowPropertySummary AndAlso Len(CommandText) = 0 Then
            Dim As Integer Separator = InStr(Content, ":")
            If Separator > 1 Then
                Dim As String TypeLabel = Trim(Left(Content, Separator - 1))
                If ReturnDocTypeLabel(TypeLabel) Then
                    State.HasReturnField = -1: State.HasTypeField = -1
                    If Len(Trim(Mid(Content, Separator + 1))) Then
                        State.HasDescription = -1
                    Else
                        State.PendingField = -1: State.FieldIndent = Indent
                    End If
                    Return -1
                End If
            End If
        End If
    End If
    If Len(CommandText) Then
        State.PendingField = 0: State.SectionKind = 0: State.AwaitUnderline = 0
        Select Case CommandText
        Case "return", "returns", "retval"
            State.HasReturnField = -1
            If Len(Trim(Mid(Content, Ending))) Then
                State.HasDescription = -1
            Else
                State.PendingField = -1: State.FieldIndent = Indent
            End If
        Case "rtype", "returntype"
            State.HasTypeField = -1
        End Select
        Return -1
    End If
    ' Blank paragraphs do not close a structured field; its next content line
    ' still has to be indented beneath the field marker.
    If Len(Content) = 0 Then Return -1
    If State.AwaitUnderline Then
        State.AwaitUnderline = 0
        If Indent = State.SectionIndent AndAlso ReturnDocUnderline(Content) Then
            State.SectionKind = 2: State.HasReturnField = -1: State.HasSectionType = 0: Return -1
        End If
    End If
    If LowerText = "returns:" OrElse LowerText = "return:" Then
        State.SectionKind = 1: State.SectionIndent = Indent: State.HasSectionType = 0
        State.HasReturnField = -1: State.PendingField = 0: Return -1
    ElseIf LowerText = "returns" Then
        State.SectionKind = 0: State.SectionIndent = Indent: State.AwaitUnderline = -1
        State.PendingField = 0: Return -1
    End If
    If State.PendingField Then
        If Indent > State.FieldIndent Then State.HasDescription = -1: Return -1
        State.PendingField = 0
    End If
    If State.SectionKind = 1 Then
        If Indent <= State.SectionIndent Then State.SectionKind = 0: Return -1
        If State.HasSectionType AndAlso Indent > State.TypeIndent Then State.HasDescription = -1: Return -1
        Dim As Integer Separator = InStr(Content, ":")
        If Separator = 0 Then State.HasDescription = -1: Return -1
        State.HasSectionType = -1: State.TypeIndent = Indent: State.HasTypeField = -1
        If Separator > 0 AndAlso Len(Trim(Mid(Content, Separator + 1))) Then State.HasDescription = -1
    ElseIf State.SectionKind = 2 Then
        If Indent < State.SectionIndent Then State.SectionKind = 0: Return -1
        If State.HasSectionType AndAlso Indent > State.TypeIndent Then
            State.HasDescription = -1
        Else
            ' Numpy's first unindented row names the result/type; its description
            ' is indented beneath it. An adjacent section title ends the section.
            If State.HasSectionType AndAlso Indent = State.SectionIndent AndAlso _
               InStr(Content, ":") = 0 Then State.SectionKind = 0: Return -1
            State.HasSectionType = -1: State.TypeIndent = Indent: State.HasTypeField = -1
        End If
    End If
    Return -1
End Function

#EndIf
' end of fb_linter_return_doc_text.bi
