' Project: fb-linter static construction qualification
' File: static_construction_inferred.bi
' Purpose: Exercise native inferred declaration storage and construction.
' Responsibilities: Global and local VAR objects, references and macro origins.
' This file intentionally does NOT define types or run test procedures.

Var Shared InferredShared = ActiveRecord(8)
Static Var InferredStatic = ActiveRecord(9)
Var InferredAutomatic = ActiveRecord(10)
Var Shared ByRef InferredReference = GlobalDefault

Namespace InferredSpace
    Var InferredNamespaced = ActiveRecord(11)
End Namespace

Sub InferredRoutine()
    Static Var InferredProcedure = ActiveRecord(12)
    Var InferredLocal = ActiveRecord(13)
End Sub

Scope
    Static Var InferredBlock = ActiveRecord(14)
End Scope

Var Shared InferredNumeric = 7, InferredPointer = Cptr(ActiveRecord Ptr, 0)
#define InferredObjectMacro Var Shared MacroInferred = ActiveRecord(15)
InferredObjectMacro
#macro InferredListMacro()
    Var Shared MacroListA = ActiveRecord(16), MacroListB = ActiveRecord(17)
#endmacro
InferredListMacro()
Var Shared InferredPlain = Type<PlainRecord>(3)
Public Var InferredPublic = ActiveRecord(18)
Private Var InferredPrivate = ActiveRecord(19)
Var InferredText = "value"
Var InferredWide = Wstr("value")

' end of static_construction_inferred.bi
