' Project: fb-linter regression fixtures
' File: test_indirect_call_include.bi
' Purpose: Provide indirect calls whose physical sites belong to an include.
' Responsibilities: Included null, Any and initialized procedure pointers.
' This file intentionally does NOT invoke the compile-only procedure.

#Ifndef TEST_INDIRECT_CALL_INCLUDE_BI
#Define TEST_INDIRECT_CALL_INCLUDE_BI

Type IncludedAction As Sub(ByVal Value As Integer)

Private Sub IncludedConsume(ByVal Value As Integer)
    If Value = -1 Then Print Value
End Sub

Private Sub ExerciseIncludedCalls()
    Dim NullAction As IncludedAction = 0
    Dim AnyAction As IncludedAction = Any
    Dim ValidAction As IncludedAction = @IncludedConsume

    NullAction(1) ' EXPECT: FBL-PTR-040 null
    AnyAction(2) ' EXPECT: FBL-PTR-040 uninitialized
    ValidAction(3)
End Sub

#EndIf
' end of test_indirect_call_include.bi
