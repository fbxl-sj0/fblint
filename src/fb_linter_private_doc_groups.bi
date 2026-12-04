' Project: fb-linter private documentation
' File: fb_linter_private_doc_groups.bi
' Purpose: Associate native declaration comments without treating bodies as headers.
' Responsibilities: Qualified ordering, independent markup units and container scope.
' This file intentionally does NOT parse source declarations or infer visibility.
#Ifndef FB_LINTER_PRIVATE_DOC_GROUPS_BI
#Define FB_LINTER_PRIVATE_DOC_GROUPS_BI

Private Function PrivateDocGroups(Regions() As ParameterDocRegion, ByVal Count As Integer, _
    Groups() As ParameterDocGroup, ByRef GroupCount As Integer, SourceBytes() As String, Metadata() As PrivateDocHeader, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As Integer Order()
    If ParameterDocOrder(Regions(), Order(), Count, WorkLeft) = 0 Then Return 0
    ReDim Groups(0 To Count)
    Dim As LongInt SourceRow
    Dim As Integer LastHeader, LastComment, PendingGroup
    For Slot As Integer = 1 To Count
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As Integer RegionId = Order(Slot)
        With Regions(RegionId)
            If SourceRow <> .Cursor.SourceRow Then
                SourceRow = .Cursor.SourceRow: LastHeader = 0: LastComment = 0: PendingGroup = 0
            End If
            If .HeaderSlot Then
                If PendingGroup Then
                    Dim As Integer FinalComment = Groups(PendingGroup).LastRegion
                    If ParameterDocWhitespace(Regions(RegionId), Regions(FinalComment).LastByte, .FirstByte, _
                        SourceBytes(), WorkLeft, FailureText) Then
                        Dim As Integer GroupId = PendingGroup
                        Do While GroupId > 0
                            WorkLeft -= 1: If WorkLeft < 0 Then Return 0
                            Dim As Integer FirstComment = Groups(GroupId).FirstRegion
                            If Groups(GroupId).OwnerHeader <> 0 OrElse Regions(FirstComment).OwnLine = 0 Then Exit Do
                            Groups(GroupId).OwnerHeader = .HeaderSlot
                            GroupId = Groups(GroupId).PreviousGroup
                        Loop
                    End If
                End If
                LastHeader = RegionId: LastComment = 0: PendingGroup = 0
                Continue For
            End If
            If LastComment Then
                If Regions(LastComment).FirstByte = .FirstByte AndAlso Regions(LastComment).LastByte = .LastByte Then Continue For
                If Regions(LastComment).LastByte > .FirstByte Then
                    FailureText = "parameter documentation comment regions overlap": Return 0
                End If
            End If
            Dim As Integer JoinGroup, AdjacentGroup
            If LastComment AndAlso .OwnLine AndAlso Regions(LastComment).OwnLine Then
                AdjacentGroup = ParameterDocWhitespace(Regions(RegionId), Regions(LastComment).LastByte, .FirstByte, _
                    SourceBytes(), WorkLeft, FailureText)
                JoinGroup = AdjacentGroup AndAlso .IsBlock = 0 AndAlso Regions(LastComment).IsBlock = 0 AndAlso _
                    .Cursor.LineNumber = Regions(LastComment).LastLine + 1
            End If
            If JoinGroup Then
                .GroupId = Regions(LastComment).GroupId
                Regions(Groups(.GroupId).LastRegion).NextComment = RegionId
                Groups(.GroupId).LastRegion = RegionId
            Else
                GroupCount += 1: .GroupId = GroupCount
                Groups(GroupCount).FirstRegion = RegionId: Groups(GroupCount).LastRegion = RegionId
                ' A native block comment is its own markup unit. Adjacent
                ' units can document the same header, without carrying file
                ' directives or unterminated example fences into each other.
                If AdjacentGroup Then Groups(GroupCount).PreviousGroup = Regions(LastComment).GroupId
            End If
            Dim As Integer OwnerHeader
            If LastHeader Then
                If .FirstByte >= Regions(LastHeader).FirstByte AndAlso .LastByte <= Regions(LastHeader).LastByte Then
                    Dim As Integer Candidate = Regions(LastHeader).HeaderSlot
                    ' Enum/aggregate statement ranges include the entire body.
                    ' Standalone body comments belong to the next item, not its
                    ' containing declaration. A trailing comment on the native
                    ' declaration-name line can document the container itself.
                    If Metadata(Candidate).IsContainer = 0 OrElse _
                       (.OwnLine = 0 AndAlso .Cursor.LineNumber = Metadata(Candidate).DeclarationLine) Then OwnerHeader = Candidate
                ElseIf .Cursor.LineNumber = Regions(LastHeader).LastLine AndAlso .FirstByte >= Regions(LastHeader).LastByte Then
                    If ParameterDocWhitespace(Regions(RegionId), Regions(LastHeader).LastByte, .FirstByte, _
                        SourceBytes(), WorkLeft, FailureText) Then OwnerHeader = Regions(LastHeader).HeaderSlot
                End If
            End If
            If OwnerHeader Then
                If Groups(.GroupId).OwnerHeader <> 0 AndAlso Groups(.GroupId).OwnerHeader <> OwnerHeader Then
                    FailureText = "parameter documentation group has conflicting headers": Return 0
                End If
                Groups(.GroupId).OwnerHeader = OwnerHeader
            End If
            LastComment = RegionId: PendingGroup = .GroupId
        End With
        If Len(FailureText) Then Return 0
    Next Slot
    Return -1
End Function

#EndIf
' end of fb_linter_private_doc_groups.bi
