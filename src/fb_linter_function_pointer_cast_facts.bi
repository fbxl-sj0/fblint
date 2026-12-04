' Project: fb-linter procedure-pointer conversion policies
' File: fb_linter_function_pointer_cast_facts.bi
' Purpose: Classify integer casts from original native procedure-pointer values.
' Responsibilities: Exact operand types, independent policy flags and bounded queries.
' This file intentionally does NOT infer pointer provenance or rewrite calls/casts.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_FUNCTION_POINTER_CAST_FACTS_BI
#Define FB_LINTER_FUNCTION_POINTER_CAST_FACTS_BI
#Include Once "fb_linter_semantic_value_context.bi"

Const FUNCTION_POINTER_CAST_INTEGER As Integer = 1
Const FUNCTION_POINTER_CAST_NONNATIVE As Integer = 2

Function FunctionPointerCastFacts(ByVal RowIndex As LongInt, ByVal NativeEpoch As ULongInt, _
    ByRef PolicyFlags As Integer, ByRef Result As SemanticExpressionFact, _
    ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As SemanticExpressionFact EmptyFact
    PolicyFlags = 0: Result = EmptyFact: FailureText = ""
    If SemanticValueSpendWork(WorkLeft, "procedure-pointer cast query budget exceeded", FailureText) = 0 Then Return 0
    If Schema27FactsComplete = 0 OrElse NativeEpoch = 0 OrElse NativeEpoch <> Schema27Epoch Then
        FailureText = "procedure-pointer cast epoch is stale": Return 0
    End If
    If RowIndex < 1 OrElse RowIndex > Schema27RowCount OrElse Schema27Value(RowIndex, 0) <> "EX" Then
        FailureText = "procedure-pointer cast operation handle is invalid": Return 0
    End If
    If Schema27Value(RowIndex, 2) <> "cast" OrElse Schema27Value(RowIndex, 3) <> "cast" Then Return -1
    Dim As SemanticExpressionFact Parent, Child
    If SemanticExpressionRead(Schema27Number(RowIndex, 1), Parent) = 0 OrElse _
       SemanticExpressionRead(Schema27Number(RowIndex, 4), Child) = 0 OrElse _
       Child.Identity >= Parent.Identity OrElse Child.ModuleOrdinal <> Parent.ModuleOrdinal Then
        FailureText = "procedure-pointer cast original operand is unavailable": Return 0
    End If
    ' One indirection over the native FUNCTION base is a procedure address.
    ' A pointer to a callback slot has another level; an Any Ptr has erased
    ' the procedure type. Neither is a procedure-pointer VALUE for this policy.
    If Child.Primitive <> "function" OrElse Child.PointerDepth <> 1 OrElse Child.ClassId = 25 Then Return -1
    If Child.SubtypeId < 1 OrElse Schema27Value(Schema27Find("T", LTrim(Str(Child.SubtypeId))), 3) <> "procedure" Then
        FailureText = "procedure-pointer cast lacks its native signature identity": Return 0
    End If
    If Parent.PointerDepth <> 0 OrElse Parent.Primitive = "boolean" Then Return -1
    If SemanticExpressionIsInteger(Parent) = 0 AndAlso Parent.Primitive <> "enum" Then Return -1
    If Parent.HasStorageBytes = 0 OrElse Child.HasStorageBytes = 0 OrElse _
       Parent.StorageBytes < 1 OrElse Child.StorageBytes < 1 Then
        FailureText = "procedure-pointer cast storage width is unavailable": Return 0
    End If
    ' The audit covers every integer representation. The independent style
    ' policy exempts the resolved native unsigned type, including aliases.
    ' Equal-width fixed types do not acquire target-native portability. Narrow
    ' casts belong to the compiler's width error, not this style proposition.
    PolicyFlags = FUNCTION_POINTER_CAST_INTEGER
    If Parent.StorageBytes >= Child.StorageBytes AndAlso _
       (Parent.Primitive <> "uinteger" OrElse Parent.StorageBytes <> Child.StorageBytes) Then
        PolicyFlags Or= FUNCTION_POINTER_CAST_NONNATIVE
    End If
    Result = Parent
    Return -1
End Function

#EndIf
' end of fb_linter_function_pointer_cast_facts.bi
