' Project: fb-linter temporary aggregate assignment
' File: fb_linter_temporary_assignment_inputs.bi
' Purpose: Identify the compiler-owned aggregate behind an original field place.
' Responsibilities: Direct storage paths, canonical fields and value categories.
' This file intentionally does NOT infer temporary ownership from variable names.
#Ifndef FB_LINTER_TEMPORARY_ASSIGNMENT_INPUTS_BI
#Define FB_LINTER_TEMPORARY_ASSIGNMENT_INPUTS_BI

Const TEMP_ASSIGNMENT_WORK_LIMIT As LongInt = 64000000
Const TEMP_ASSIGNMENT_MEMORY_LIMIT As LongInt = 256 * 1024 * 1024
Const TEMP_ASSIGNMENT_FINDING_LIMIT As LongInt = 100000

Private Function TempAssignmentPayload(ByRef Storage As AssignmentStorage, ByVal NodeId As LongInt, NodeRows() As Long, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As String
    WorkLeft -= 1
    If WorkLeft < 0 OrElse NodeId < 1 OrElse NodeId > Storage.NodeCount Then
        FailureText = "temporary assignment storage path exceeds its bounds": Return ""
    End If
    Dim As String Payload = Schema27Value(NodeRows(Storage.NodeBase + NodeId), 4)
    WorkLeft -= Len(Payload)
    If Len(Payload) = 0 Then FailureText = "temporary assignment storage observation is missing"
    Return Payload
End Function

' FIELD's parser lowering is a dereference of @receiver plus a field/index
' byte offset. Follow only that address construction. Reading a pointer field,
' dereferencing a returned reference, or calling a getter is a different place.
' TYPEINI and CALLCTOR remain opaque about their children, but their typed
' root classes still establish a fresh aggregate value. No purity or deletion
' claim is made about its initialization, selected constructor or destructor.
Private Function TempAssignmentReceiver(ByRef Storage As AssignmentStorage, ByVal NodeId As LongInt, _
    NodeRows() As Long, ByVal AddressMode As Integer, ByRef WorkLeft As LongInt, ByRef FailureText As String, _
    ByVal Depth As Integer = 0) As LongInt
    If Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    Dim As String Payload = TempAssignmentPayload(Storage, NodeId, NodeRows(), WorkLeft, FailureText)
    If Len(Payload) = 0 OrElse WorkLeft < 0 Then Return 0
    Dim As LongInt ClassId = ValLng(FblintTsvField(Payload, 0)), Dtype = ValLng(FblintTsvField(Payload, 1))
    Dim As LongInt LeftId = ValLng(FblintTsvField(Payload, 13)), RightId = ValLng(FblintTsvField(Payload, 14))
    If AddressMode = 0 AndAlso (ClassId = 36 OrElse ClassId = 10) Then
        ' FBC AST_NODECLASS_TYPEINI / AST_NODECLASS_CALLCTOR. Arbitrary
        ' value-returning calls use CALL/LINK, not these aggregate builders.
        If (Dtype And &H1FF) <> 20 Then Return 0
        Dim As LongInt TypeId = EnumCanonicalSymbolId(ValLng(FblintTsvField(Payload, 2)))
        If TypeId < 1 OrElse ContractSymbols(TypeId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT Then
            FailureText = "temporary assignment aggregate type is unavailable": Return 0
        End If
        Return TypeId
    End If
    If FblintTsvField(Payload, 15) <> "complete" Then Return 0
    If ClassId = 5 Then
        Dim As String Child = TempAssignmentPayload(Storage, LeftId, NodeRows(), WorkLeft, FailureText)
        If Len(Child) = 0 Then Return 0
        Dim As LongInt ModuleOrdinal = Schema27Rows(Storage.PropertyRow).ModuleOrdinal
        If SelfAssignmentType(Dtype, ValLng(FblintTsvField(Payload, 2)), ModuleOrdinal) <> _
           SelfAssignmentType(ValLng(FblintTsvField(Child, 1)), ValLng(FblintTsvField(Child, 2)), ModuleOrdinal) Then Return 0
        For Flag As Integer = 8 To 10
            If FblintTsvField(Payload, Flag) <> "0" Then Return 0
        Next Flag
        Return TempAssignmentReceiver(Storage, LeftId, NodeRows(), AddressMode, WorkLeft, FailureText, Depth + 1)
    End If
    If AddressMode Then
        Select Case ClassId
        Case 6
            Return TempAssignmentReceiver(Storage, LeftId, NodeRows(), 0, WorkLeft, FailureText, Depth + 1)
        Case 3
            If FblintTsvField(Payload, 4) <> "add" OrElse (Dtype And &H1E0) = 0 Then Return 0
            Dim As String LeftPayload = TempAssignmentPayload(Storage, LeftId, NodeRows(), WorkLeft, FailureText)
            Dim As String RightPayload = TempAssignmentPayload(Storage, RightId, NodeRows(), WorkLeft, FailureText)
            If Len(LeftPayload) = 0 OrElse Len(RightPayload) = 0 Then Return 0
            Dim As LongInt LeftType = ValLng(FblintTsvField(LeftPayload, 1)), RightType = ValLng(FblintTsvField(RightPayload, 1))
            If (LeftType And &H1E0) AndAlso (RightType And &H1E0) = 0 Then _
                Return TempAssignmentReceiver(Storage, LeftId, NodeRows(), -1, WorkLeft, FailureText, Depth + 1)
            If (RightType And &H1E0) AndAlso (LeftType And &H1E0) = 0 Then _
                Return TempAssignmentReceiver(Storage, RightId, NodeRows(), -1, WorkLeft, FailureText, Depth + 1)
        End Select
        Return 0
    End If
    Select Case ClassId
    Case 19
        Dim As LongInt FieldId = EnumCanonicalSymbolId(ValLng(FblintTsvField(Payload, 3)))
        If FieldId < 1 OrElse ContractSymbols(FieldId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_FIELD Then
            FailureText = "temporary assignment selected field is unavailable": Return 0
        End If
        If ContractSymbols(FieldId).Attributes And FBLINT_SEMANTIC_SYMBOL_ATTRIB_REF Then Return 0
        Return TempAssignmentReceiver(Storage, LeftId, NodeRows(), 0, WorkLeft, FailureText, Depth + 1)
    Case 20
        Return TempAssignmentReceiver(Storage, LeftId, NodeRows(), -1, WorkLeft, FailureText, Depth + 1)
    End Select
    Return 0
End Function

#EndIf
' end of fb_linter_temporary_assignment_inputs.bi
