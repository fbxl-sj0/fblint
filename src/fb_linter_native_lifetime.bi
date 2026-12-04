' Project: fb-linter native type infrastructure
' File: fb_linter_native_lifetime.bi
' Purpose: Classify compiler-selected copy and lifetime behavior.
' Responsibilities: Exact member signatures, bounded value-field traversal and memoization.
' This file intentionally does NOT infer alias safety, rewrite copies or apply size cutoffs.

#Ifndef FB_LINTER_NATIVE_LIFETIME_BI
#Define FB_LINTER_NATIVE_LIFETIME_BI

' Legacy consumers still use the older producer's ordinals. Their migration
' must be qualified separately; the copy classifier below uses Y facts.
Const NATIVE_LIFETIME_STRUCT_TYPE As LongInt = 20
Const NATIVE_LIFETIME_STRING_TYPE As LongInt = 17
Const NATIVE_LIFETIME_USTRING_TYPE As LongInt = 26
' Pointer and base bits are retained when comparing exact source value types.
Const NATIVE_LIFETIME_TYPE_AND_POINTER_MASK As LongInt = &H1FF
' FBC FB_SYMBSTATS_HASRTTI; virtual objects are not trivial value copies.
Const NATIVE_LIFETIME_HAS_RTTI As LongInt = &H00400000

' Resolve each value in its originating module. Datatype ordinals are
' producer-specific and can change when the compiler adds primitive types.
Private Function NativeLifetimeTypeName(ByVal SymbolId As LongInt, _
    ByRef FailureText As String) As String
    Dim As LongInt SymbolRow = Schema27Find("T", LTrim(Str(SymbolId)))
    If SymbolRow = 0 Then FailureText = "native lifetime symbol type is unavailable": Return ""
    Dim As LongInt DataTypeId = ContractSymbols(SymbolId).DataTypeId And NATIVE_LIFETIME_TYPE_AND_POINTER_MASK
    If (DataTypeId And FBLINT_SEMANTIC_FBC_DATATYPE_POINTER_MASK) <> 0 Then Return "pointer"
    Dim As LongInt TypeRow = Schema27Find("Y", LTrim(Str(Schema27Rows(SymbolRow).ModuleOrdinal)), LTrim(Str(DataTypeId)))
    If TypeRow = 0 Then FailureText = "native lifetime primitive type is unavailable": Return ""
    Return Schema27Value(TypeRow, 2)
End Function

' Both mutable and Const copy members participate. A user default constructor
' alone does not establish nontrivial copying. Each caller owns one state
' array for its accepted root, not a fresh traversal for every candidate.
Private Function NativeLifetimeIdentity(ByVal RawId As LongInt, ByRef FailureText As String) As LongInt
    If RawId < 1 OrElse RawId > UBound(ContractSymbols) Then
        FailureText = "native lifetime symbol identity is unavailable": Return 0
    End If
    Dim As LongInt Identity = ContractSymbols(RawId).CanonicalId
    If Identity < 1 OrElse Identity > UBound(ContractSymbols) Then
        FailureText = "native lifetime canonical identity is unavailable": Return 0
    End If
    Return Identity
End Function

Private Function NativeLifetimeSelectedProcedure(ByVal TypeId As LongInt, ByVal ProcedureId As LongInt, _
    ByRef RoleText As String, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    ProcedureId = NativeLifetimeIdentity(ProcedureId, FailureText)
    If ProcedureId = 0 Then Return 0
    Dim As Integer IsCopy = (RoleText <> "destructor")
    Dim As String ExpectedKind = "destructor"
    If RoleText = "copy-constructor" Then ExpectedKind = "constructor"
    If RoleText = "copy-assignment" Then ExpectedKind = "operator"
    With ContractSymbols(ProcedureId)
        If .ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_PROC OrElse .OwnerId <> TypeId OrElse _
           .ProcedureKind <> ExpectedKind OrElse .ExplicitCount <> IIf(IsCopy, 1, 0) OrElse _
           (RoleText = "copy-assignment" AndAlso .OperatorText <> "assign") Then
            FailureText = "native lifetime selection contradicts its owning type": Return 0
        End If
        If IsCopy Then
            ' A constructor for another argument type is not copy evidence.
            ' The hidden receiver has its own exact G identity and is excluded.
            Dim As LongInt Slot = .FirstParameter, Matches = 0
            Do While Slot > 0
                WorkLeft -= 1
                If WorkLeft < 0 OrElse Slot > ContractParameterCount Then
                    FailureText = "native lifetime copy parameter budget exceeded": Return 0
                End If
                With ContractParameters(Slot - 1)
                    Dim As LongInt ParameterId = .SymbolId
                    If ParameterId <> ContractSymbols(ProcedureId).ReceiverParameterId Then
                        If ParameterId < 1 OrElse ParameterId > UBound(ContractSymbols) Then
                            FailureText = "native lifetime copy parameter is unavailable": Return 0
                        End If
                        If .ModeText = "byref" AndAlso ContractSymbols(ParameterId).SubTypeId = TypeId Then
                            If NativeLifetimeTypeName(ParameterId, FailureText) = "type" Then Matches += 1
                            If Len(FailureText) Then Return 0
                        End If
                    End If
                    Slot = .NextParameter
                End With
            Loop
            If Matches <> 1 Then FailureText = "native lifetime copy selection lacks its self parameter": Return 0
        End If
    End With
    Return -1
End Function

Private Function NativeLifetimeNontrivialType(ByVal TypeId As LongInt, States() As UByte, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String, ByVal Depth As Integer = 0) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 OrElse Depth > MEMORY_SEMANTIC_DEPTH_LIMIT Then
        FailureText = "native lifetime type traversal budget exceeded": Return 0
    End If
    If TypeId < 1 OrElse TypeId > UBound(States) OrElse _
       ContractSymbols(TypeId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT OrElse _
       Schema27Find("U", LTrim(Str(TypeId))) = 0 Then
        FailureText = "native lifetime type observation is missing": Return 0
    End If
    ' States: unvisited, active, proved trivial, proved nontrivial. Pointer
    ' fields never enter this value-type walk; a value cycle is invalid data.
    Select Case States(TypeId)
    Case 1: FailureText = "native lifetime value type graph is cyclic": Return 0
    Case 2: Return 0
    Case 3: Return -1
    End Select
    States(TypeId) = 1
    Dim As Integer Nontrivial = 0
    With ContractSymbols(TypeId)
        Dim As LongInt Procedures(0 To 4) = {.CopyConstructorId, .ConstCopyConstructorId, .DestructorId, .CopyAssignmentId, .ConstCopyAssignmentId}
        For Slot As Integer = 0 To UBound(Procedures)
            If Procedures(Slot) = 0 Then Continue For
            Dim As String RoleText = "copy-constructor"
            If Slot = 2 Then RoleText = "destructor"
            If Slot > 2 Then RoleText = "copy-assignment"
            If NativeLifetimeSelectedProcedure(TypeId, Procedures(Slot), RoleText, WorkLeft, FailureText) = 0 Then Return 0
            ' Synthesized LET for plain storage is a trivial copy. User LET
            ' and nontrivial value fields establish the relevant distinction.
            If Slot <= 2 OrElse ContractSymbols(Procedures(Slot)).OriginText = "source" Then Nontrivial = -1
        Next Slot
        If (.StatusFlags And NATIVE_LIFETIME_HAS_RTTI) <> 0 Then Nontrivial = -1
        If Nontrivial = 0 Then
            If .HasDeclaredFieldCount = 0 Then FailureText = "native lifetime field coverage is unavailable": Return 0
            Dim As LongInt FieldId = .FirstField
            Do While FieldId > 0
                WorkLeft -= 1
                If WorkLeft < 0 OrElse FieldId > UBound(ContractSymbols) Then
                    FailureText = "native lifetime field traversal budget exceeded": Return 0
                End If
                With ContractSymbols(FieldId)
                    Dim As String FieldTypeName = NativeLifetimeTypeName(FieldId, FailureText)
                    If Len(FailureText) Then Return 0
                    If FieldTypeName = "type" Then
                        If NativeLifetimeNontrivialType(.SubTypeId, States(), WorkLeft, FailureText, Depth + 1) Then Nontrivial = -1
                        If Len(FailureText) Then Return 0
                    ElseIf FieldTypeName = "string" OrElse FieldTypeName = "ustring" Then
                        Nontrivial = -1
                    End If
                    FieldId = .NextField
                End With
            Loop
            If .BaseTypeId > 0 Then
                If NativeLifetimeNontrivialType(.BaseTypeId, States(), WorkLeft, FailureText, Depth + 1) Then Nontrivial = -1
                If Len(FailureText) Then Return 0
            End If
        End If
    End With
    States(TypeId) = IIf(Nontrivial, 3, 2)
    Return Nontrivial
End Function

Private Function NativeCopyTypeCost(ByVal SymbolId As LongInt, States() As UByte, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    WorkLeft -= 1
    If WorkLeft < 0 Then FailureText = "copy type classification budget exceeded": Return 0
    If SymbolId < 1 OrElse SymbolId > UBound(ContractSymbols) Then
        FailureText = "copy type symbol is unavailable": Return 0
    End If
    Dim As String TypeName = NativeLifetimeTypeName(SymbolId, FailureText)
    If Len(FailureText) Then Return 0
    Select Case TypeName
    Case "string", "ustring"
        Return -1
    Case "type"
        Return NativeLifetimeNontrivialType(ContractSymbols(SymbolId).SubTypeId, States(), WorkLeft, FailureText)
    End Select
    Return 0
End Function

#EndIf
' end of fb_linter_native_lifetime.bi
