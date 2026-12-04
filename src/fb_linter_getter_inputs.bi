' Project: fb-linter getter evidence
' File: fb_linter_getter_inputs.bi
' Purpose: Retain exact source member occurrences and original expression shape using exact receiver groups.
' Responsibilities: Validated receiver groups, native member visibility and bounded traversal.
' This file intentionally does NOT infer receivers from field ownership or text.
#Ifndef FB_LINTER_GETTER_INPUTS_BI
#Define FB_LINTER_GETTER_INPUTS_BI
#Include Once "fb_linter_member_receiver_inputs.bi"

' H is provenance, not equality. Follow only same-typed parser snapshots and
' grouping, stopping at any actual operator/IIf/cast. This preserves the source
' distinction between `field` and `field + 0` even if lowering shares a node.
Private Function GetterSourceField(ByVal ExpressionId As LongInt, Inputs() As MemberReceiverInput, ByVal InputCount As LongInt, _
    ByRef FieldId As LongInt, ByRef ReceiverId As LongInt, ByRef WorkLeft As LongInt, _
    ByRef FailureText As String, ByVal AllowAddress As Integer = -1, ByVal Depth As Integer = 0) As Integer
    FieldId = 0: ReceiverId = 0
    Dim As SemanticExpressionFact Current
    If Depth > 128 OrElse SemanticExpressionRead(ExpressionId, Current) = 0 Then
        FailureText = "getter original expression is unavailable": Return 0
    End If
    For StepIndex As Integer = Depth To 128
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As String IdentityText = LTrim(Str(Current.Identity))
        If Schema27Value(Current.RowIndex, 11) = "overloaded" OrElse _
           Schema27Find("K", "expression", IdentityText, "original-iif-inputs") > 0 Then Return -1
        Dim As SemanticExpressionFact Previous
        If Current.OperatorRow > 0 Then
            If Schema27Value(Current.OperatorRow, 2) <> "group" Then Return -1
            If SemanticExpressionRead(Schema27Number(Current.OperatorRow, 4), Previous) = 0 Then
                FailureText = "getter grouping operand is unavailable": Return 0
            End If
        Else
            Dim As LongInt AddressRow = Schema27Find("K", "expression", IdentityText, "pointer-address-kind")
            If Current.ClassId = 6 AndAlso Schema27Value(Current.RowIndex, 10) = "address-of" AndAlso AddressRow > 0 Then
                Dim As String KindText = Schema27Value(AddressRow, 4)
                If AllowAddress = 0 OrElse (KindText <> "address-of" AndAlso KindText <> "varptr") Then Return -1
                Dim As LongInt Operand = Schema27Find("K", "expression", IdentityText, "pointer-address-operand")
                Return GetterSourceField(Schema27Number(Operand, 4), Inputs(), InputCount, FieldId, ReceiverId, _
                    WorkLeft, FailureText, 0, StepIndex + 1)
            End If
            If Current.ClassId = 19 AndAlso Schema27Value(Current.RowIndex, 10) = "member-access" Then
                If Current.SymbolId < 1 OrElse Current.SymbolId > UBound(ContractSymbols) OrElse _
                   ContractSymbols(Current.SymbolId).HasFieldArrayRank = 0 Then
                    FailureText = "getter field descriptor rank is unavailable": Return 0
                End If
                ' An indexed array element can remain FIELD after lowering.
                ' Native declaration rank distinguishes it without inspecting
                ' brackets or treating an element as the array-valued field.
                If ContractSymbols(Current.SymbolId).FieldArrayRank <> 0 Then Return -1
            End If
            Dim As LongInt ReceiverSlot = MemberReceiverAt(Current.Identity, Inputs(), InputCount)
            If ReceiverSlot >= 0 Then
                ' A member's predecessor can denote its receiver. Stop at the
                ' exact selected occurrence rather than walking into that owner.
                With Inputs(ReceiverSlot)
                    If Current.ClassId <> 19 OrElse .FieldId <> Current.SymbolId OrElse .ModuleOrdinal <> Current.ModuleOrdinal Then
                        FailureText = "getter member occurrence disagrees with receiver facts": Return 0
                    End If
                    FieldId = .FieldId: ReceiverId = .ReceiverId
                End With
                Return -1
            End If
            Dim As Integer HasPrevious = SemanticExpressionPredecessor(Current, Previous)
            If HasPrevious = 0 Then
                If Current.ClassId = 19 AndAlso Schema27Value(Current.RowIndex, 10) = "member-access" Then
                    FailureText = "getter source field lacks an exact expression receiver": Return 0
                ElseIf Current.ClassId = 6 AndAlso Schema27Value(Current.RowIndex, 10) = "address-of" Then
                    FailureText = "getter source address operand is unavailable": Return 0
                End If
                Return -1
            End If
        End If
        If Previous.Identity >= Current.Identity OrElse Previous.ModuleOrdinal <> Current.ModuleOrdinal Then
            FailureText = "getter original expression ancestry is inconsistent": Return 0
        End If
        If SemanticExpressionSameType(Current, Previous) = 0 Then Return -1
        Current = Previous
    Next StepIndex
    FailureText = "getter original expression depth exceeded": Return 0
End Function

Private Function GetterIndexMembers(Heads() As LongInt, NextRows() As LongInt, _
    ByRef WorkLeft As LongInt) As Integer
    ReDim Heads(0 To UBound(ContractSymbols)): ReDim NextRows(0 To Schema27RowCount)
    Dim As LongInt RowIndex = Schema27First("S")
    Do While RowIndex > 0
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt SymbolId = Schema27Number(RowIndex, 1), OwnerId = Schema27Number(RowIndex, 11)
        If ContractSymbols(SymbolId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD Then OwnerId = ContractSymbols(SymbolId).OwnerId
        If OwnerId > 0 AndAlso OwnerId <= UBound(Heads) AndAlso ContractSymbols(OwnerId).ClassId = FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT Then
            NextRows(RowIndex) = Heads(OwnerId): Heads(OwnerId) = RowIndex
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Return -1
End Function

Private Function GetterLookupMember(ByVal ReceiverId As LongInt, ByRef MemberName As String, _
    Heads() As LongInt, NextRows() As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As LongInt
    Dim As LongInt Depth
    Do While ReceiverId > 0
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > UBound(ContractSymbols) OrElse ReceiverId > UBound(Heads) Then
            FailureText = "getter receiver ancestry exceeded its bound": Return 0
        End If
        If ContractSymbols(ReceiverId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT Then FailureText = "getter receiver is not an aggregate": Return 0
        Dim As LongInt RowIndex = Heads(ReceiverId), Visits
        Do While RowIndex > 0
            WorkLeft -= 1: Visits += 1
            If WorkLeft < 0 OrElse Visits > Schema27RowCount Then FailureText = "getter member traversal exceeded its bound": Return 0
            Dim As LongInt SymbolId = Schema27Number(RowIndex, 1)
            If ContractSymbols(SymbolId).NameText = MemberName Then Return SymbolId
            RowIndex = NextRows(RowIndex)
        Loop
        ReceiverId = ContractSymbols(ReceiverId).BaseTypeId
    Loop
    Return 0
End Function

Private Function GetterAlternative(ByVal FieldId As LongInt, ByVal ReceiverId As LongInt, ByRef GetterName As String, _
    Heads() As LongInt, NextRows() As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As LongInt
    If FieldId < 1 OrElse FieldId > UBound(ContractSymbols) Then Return 0
    With ContractSymbols(FieldId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD OrElse .OriginText <> "source" OrElse .NameText = GetterName Then Return 0
        If GetterLookupMember(ReceiverId, .NameText, Heads(), NextRows(), WorkLeft, FailureText) <> FieldId Then
            If Len(FailureText) = 0 Then FailureText = "getter selected field is not visible in its actual receiver"
            Return 0
        End If
        Dim As LongInt AlternativeId = GetterLookupMember(ReceiverId, GetterName, Heads(), NextRows(), WorkLeft, FailureText)
        If AlternativeId < 1 Then Return 0
        With ContractSymbols(AlternativeId)
            ' Native lookup stops at the first matching member, including a
            ' hiding method/constant. Do not suggest a hidden base field instead.
            If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD OrElse .OriginText <> "source" Then Return 0
            If .HasFieldArrayRank = 0 OrElse ContractSymbols(FieldId).HasFieldArrayRank = 0 Then FailureText = "getter alternative field rank is unavailable": Return 0
            If .FieldArrayRank <> 0 OrElse ContractSymbols(FieldId).FieldArrayRank <> 0 Then Return 0
            If .DataTypeId <> ContractSymbols(FieldId).DataTypeId OrElse .SubTypeId <> ContractSymbols(FieldId).SubTypeId OrElse _
               .ElementBytes <> ContractSymbols(FieldId).ElementBytes Then Return 0
        End With
        Return AlternativeId
    End With
End Function

#EndIf
' end of fb_linter_getter_inputs.bi
