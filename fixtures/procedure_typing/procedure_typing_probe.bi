' Project: fb-linter result type regression fixtures
' File: procedure_typing_probe.bi
' Purpose: Supply included original result declarations.
' Responsibilities: Implicit prototypes, continuations and explicit controls.
' This file intentionally does NOT define function bodies.
Declare Function HeaderImplicit(ByVal value As Long) ' RESULT:Declare
Declare Function HeaderContinued( _ ' RESULT:Declare
    ByVal value As Long)
Declare Function HeaderExplicit(ByVal value As Long) As Double
Declare Function DefaultImplicit(ByVal value As Long = 7) ' RESULT:Declare
Declare Sub NoResult(ByVal value As Long)
' end of procedure_typing_probe.bi
