' Project: fb-linter parameter documentation
' File: fb_linter_parameter_doc_groups.bi
' Purpose: Associate native comment groups with their adjacent procedure headers.
' Responsibilities: Stable ordering, whitespace-only gaps and explicit ownership.
' This file intentionally does NOT recognize BASIC syntax or documentation tags.
#Ifndef FB_LINTER_PARAMETER_DOC_GROUPS_BI
#Define FB_LINTER_PARAMETER_DOC_GROUPS_BI

Type ParameterDocGroup
    FirstRegion As Integer
    LastRegion As Integer
    OwnerHeader As Integer
    PreviousGroup As Integer
End Type

Private Function ParameterDocBefore(ByRef First As ParameterDocRegion, ByRef Second As ParameterDocRegion) As Integer
    If First.Cursor.SourceRow <> Second.Cursor.SourceRow Then Return First.Cursor.SourceRow < Second.Cursor.SourceRow
    If First.FirstByte <> Second.FirstByte Then Return First.FirstByte < Second.FirstByte
    Return First.HeaderSlot > Second.HeaderSlot
End Function

Private Function ParameterDocOrder(Regions() As ParameterDocRegion, Order() As Integer, _
    ByVal Count As Integer, ByRef WorkLeft As LongInt) As Integer
    Dim As Integer Scratch()
    ReDim Order(0 To Count), Scratch(0 To Count)
    For Slot As Integer = 1 To Count: Order(Slot) = Slot: Next Slot
    ' Bottom-up merge sort bounds work and stack use even for generated files
    ' with many comments at the same physical position.
    Dim As Integer MergeWidth = 1
    Do While MergeWidth < Count
        For First As Integer = 1 To Count Step MergeWidth * 2
            Dim As Integer Middle = First + MergeWidth, Ending = First + MergeWidth * 2
            If Middle > Count + 1 Then Middle = Count + 1
            If Ending > Count + 1 Then Ending = Count + 1
            Dim As Integer LeftSlot = First, RightSlot = Middle
            For Slot As Integer = First To Ending - 1
                WorkLeft -= 1: If WorkLeft < 0 Then Return 0
                Dim As Integer ChooseLeft
                If LeftSlot >= Middle Then
                    ChooseLeft = 0
                ElseIf RightSlot >= Ending Then
                    ChooseLeft = -1
                Else
                    ChooseLeft = ParameterDocBefore(Regions(Order(LeftSlot)), Regions(Order(RightSlot)))
                End If
                If ChooseLeft Then
                    Scratch(Slot) = Order(LeftSlot): LeftSlot += 1
                Else
                    Scratch(Slot) = Order(RightSlot): RightSlot += 1
                End If
            Next Slot
        Next First
        For Slot As Integer = 1 To Count: Order(Slot) = Scratch(Slot): Next Slot
        MergeWidth *= 2
    Loop
    Return -1
End Function

Private Function ParameterDocWhitespace(ByRef Region As ParameterDocRegion, ByVal FirstByte As LongInt, _
    ByVal LastByte As LongInt, SourceBytes() As String, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    If FirstByte > LastByte Then Return 0
    Dim As KeywordContinuationCursor Cursor = Region.Cursor
    Cursor.Offset = FirstByte: Cursor.Limit = LastByte
    Do While Cursor.Offset < Cursor.Limit
        Dim As UInteger CodePoint
        Dim As Integer ByteLength
        If KeywordContinuationScalar(SourceBytes(Cursor.FileSlot), Cursor, CodePoint, ByteLength, WorkLeft, FailureText) = 0 Then Return 0
        If CodePoint <> 32 AndAlso CodePoint <> 9 AndAlso CodePoint <> 10 AndAlso CodePoint <> 13 AndAlso _
           CodePoint <> 11 AndAlso CodePoint <> 12 Then Return 0
        Cursor.Offset += ByteLength
    Loop
    Return -1
End Function

Private Function ParameterDocGroups(Regions() As ParameterDocRegion, ByVal Count As Integer, _
    Groups() As ParameterDocGroup, ByRef GroupCount As Integer, SourceBytes() As String, _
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
                    OwnerHeader = Regions(LastHeader).HeaderSlot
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
' end of fb_linter_parameter_doc_groups.bi
