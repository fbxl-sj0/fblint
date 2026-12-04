' Project: fb-linter procedure declaration regression
' File: test_procedure_types.bas
' Purpose: Exercise accepted module headers and member exclusions.
' Responsibilities: Continuations, macro definitions, exports and namespaces.
' This file intentionally does NOT execute the advisory examples.
#Lang "fb"
#Include "test_procedure_types.bi"
Sub ContinuedHeader( _ ' EXPECT: FBL-DECL-019@Sub
    ByVal value As Long)
    Print value
End Sub
Sub InlineHeader(): End Sub ' EXPECT: FBL-DECL-019@Sub
Private Sub ExplicitPrivate()
End Sub
Public Sub ExplicitPublic()
End Sub
Sub ExportedHeader() Export
End Sub
#Macro MakeProcedure(proc_name)
Sub proc_name(): End Sub
#EndMacro
MakeProcedure(MacroHeader) ' EXPECT: FBL-DECL-019@MakeProcedure
#Define MakeFunction(proc_name) Function proc_name() As Long
MakeFunction(MacroFunction) ' EXPECT: FBL-DECL-019@MakeFunction
    Return 4
End Function
#If 1
Sub ActiveHeader() ' EXPECT: FBL-DECL-019@Sub
End Sub
#EndIf
#If 0
Function InactiveHeader()
End Function
#EndIf
Namespace HeaderNamespace
    Declare Sub QualifiedHeader()
End Namespace
Sub HeaderNamespace.QualifiedHeader() ' EXPECT: FBL-DECL-019@Sub
End Sub
Type HeaderOwner
    StoredValue As Long
    Declare Constructor()
    Declare Destructor()
    Declare Function MemberValue() As Long
    Declare Static Sub StaticMember()
    Declare Property NumberValue() As Long
End Type
Constructor HeaderOwner()
End Constructor
Destructor HeaderOwner()
End Destructor
Function HeaderOwner.MemberValue() As Long
    Return 3
End Function
Sub HeaderOwner.StaticMember()
End Sub
Property HeaderOwner.NumberValue() As Long
    Return 6
End Property
' end of test_procedure_types.bas
