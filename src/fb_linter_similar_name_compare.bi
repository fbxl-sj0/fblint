' Project: fb-linter optional local naming policy
' File: fb_linter_similar_name_compare.bi
' Purpose: Apply Clippy's specific name-comparison policy to native ASCII identities.
' Responsibilities: Exact exemptions, visual first characters and single-edit rules.
' This file intentionally does NOT discover bindings, choose scopes or rename identifiers.
#Ifndef FB_LINTER_SIMILAR_NAME_COMPARE_BI
#Define FB_LINTER_SIMILAR_NAME_COMPARE_BI

' Inputs are lowercase native identifier identities, not arbitrary Unicode
' text. FreeBASIC resolves ASCII names insensitively; uppercase spelling is
' therefore not a reason to omit a real local binding from this policy.
Private Function SimilarNameGroupText(ByVal GroupId As Integer) As String
    Select Case GroupId
    Case 1: Return "parsed|parser"
    Case 2: Return "lhs|rhs"
    Case 3: Return "tx|rx"
    Case 4: Return "set|get"
    Case 5: Return "args|arms"
    Case 6: Return "qpath|path"
    Case 7: Return "lit|lint"
    Case 8: Return "wparam|lparam"
    Case 9: Return "iter|item"
    End Select
    Return ""
End Function

Private Function SimilarNameInGroup(ByRef IdentifierText As String, ByVal GroupId As Integer) As Integer
    Dim As String GroupText = SimilarNameGroupText(GroupId)
    Dim As Integer Position = 1
    Do While Position <= Len(GroupText)
        Dim As Integer Last = InStr(Position, GroupText, "|")
        If Last = 0 Then Last = Len(GroupText) + 1
        Dim As String WordText = Mid(GroupText, Position, Last - Position)
        If Left(IdentifierText, Len(WordText)) = WordText OrElse Right(IdentifierText, Len(WordText)) = WordText Then Return -1
        Position = Last + 1
    Loop
    Return 0
End Function

Private Function SimilarNameAllowedGroup(ByRef Existing As String) As Integer
    For GroupId As Integer = 1 To 9
        If SimilarNameInGroup(Existing, GroupId) Then Return GroupId
    Next GroupId
    Return 0
End Function

Private Function SimilarNameNumericEqual(ByVal LeftCode As Integer, ByVal RightCode As Integer) As Integer
    Return LeftCode = RightCode OrElse _
        (LeftCode >= Asc("0") AndAlso LeftCode <= Asc("9") AndAlso RightCode >= Asc("0") AndAlso RightCode <= Asc("9"))
End Function

Private Function SimilarNameFirstEqual(ByVal LeftCode As Integer, ByVal RightCode As Integer) As Integer
    If LeftCode = RightCode Then Return -1
    If (LeftCode = Asc("l") OrElse LeftCode = Asc("i") OrElse LeftCode = Asc("1")) AndAlso _
       (RightCode = Asc("l") OrElse RightCode = Asc("i") OrElse RightCode = Asc("1")) Then Return -1
    Return (LeftCode = Asc("u") AndAlso RightCode = Asc("v")) OrElse (LeftCode = Asc("v") AndAlso RightCode = Asc("u"))
End Function

Private Function SimilarNameInsertion(ByRef Shorter As String, ByRef Longer As String) As Integer
    For Position As Integer = 1 To Len(Shorter)
        If Mid(Shorter, Position, 1) <> Mid(Longer, Position, 1) Then
            Return Mid(Shorter, Position) = Mid(Longer, Position + 1)
        End If
    Next Position
    Return 0 ' Merely appending a character is not the upstream similarity.
End Function

Function SimilarNamePair(ByRef Current As String, ByRef Existing As String) As Integer
    Dim As Integer CurrentLength = Len(Current), ExistingLength = Len(Existing)
    If CurrentLength < 3 OrElse ExistingLength < 3 OrElse Left(Current, 1) = "_" OrElse Left(Existing, 1) = "_" Then Return 0
    Dim As Integer GroupId = SimilarNameAllowedGroup(Existing)
    If GroupId > 0 AndAlso SimilarNameInGroup(Current, GroupId) Then Return 0
    If SimilarNameFirstEqual(Asc(Current, 1), Asc(Existing, 1)) = 0 Then Return 0
    If CurrentLength = 3 AndAlso ExistingLength = 3 Then Return 0
    If CurrentLength <> ExistingLength Then
        If CurrentLength = ExistingLength + 1 Then Return SimilarNameInsertion(Existing, Current)
        If ExistingLength = CurrentLength + 1 Then Return SimilarNameInsertion(Current, Existing)
        Return 0
    End If
    Dim As Integer First = 2, Last = CurrentLength - 1
    If SimilarNameNumericEqual(Asc(Current, 1), Asc(Existing, 1)) Then
        If SimilarNameNumericEqual(Asc(Current, CurrentLength), Asc(Existing, ExistingLength)) Then
            Dim As Integer Differences
            For Position As Integer = First To Last
                If SimilarNameNumericEqual(Asc(Current, Position), Asc(Existing, Position)) = 0 Then Differences += 1
            Next Position
            Return Differences = 1
        End If
        If Asc(Current, Last) = Asc("_") OrElse SimilarNameNumericEqual(Asc(Current, Last), Asc(Existing, Last)) = 0 Then Return 0
        Last -= 1
    Else
        If Asc(Current, First) = Asc("_") OrElse SimilarNameNumericEqual(Asc(Current, First), Asc(Existing, First)) = 0 Then Return 0
        First += 1: Last = CurrentLength
    End If
    For Position As Integer = First To Last
        If SimilarNameNumericEqual(Asc(Current, Position), Asc(Existing, Position)) = 0 Then Return 0
    Next Position
    Return -1
End Function

#EndIf
' end of fb_linter_similar_name_compare.bi
