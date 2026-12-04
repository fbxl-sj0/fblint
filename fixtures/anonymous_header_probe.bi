' Project: fb-linter namespace policy tests
' File: anonymous_header_probe.bi
' Purpose: Exercise actual anonymous and deliberately named namespace openings.
' Responsibilities: Macro, continuation, nesting, alias and inactive controls.
' This file intentionally does NOT expose executable APIs or require linkage.
#Pragma Once

Namespace ' ANON-HEADER: Namespace
End Namespace

Namespace NamedScope
End Namespace
Namespace NamedScope
End Namespace
Namespace OuterScope.InnerScope
End Namespace
Namespace AliasedScope Alias "DifferentAlias"
End Namespace

#Define NamePiece MacroNamedScope
Namespace NamePiece
End Namespace
#Define EmptyName
Namespace EmptyName ' ANON-HEADER: Namespace
End Namespace
#Define IgnoreName(value)
Namespace IgnoreName(NotANamespace) ' ANON-HEADER: Namespace
End Namespace

#Macro OpenNamed?()
Namespace WholeNamedScope
#EndMacro
OpenNamed()
End Namespace
#Macro OpenNestedName?()
Namespace NamePiece
#EndMacro
OpenNestedName()
End Namespace
#Macro OpenAnonymous?()
Namespace
#EndMacro
OpenAnonymous() ' ANON-HEADER: OpenAnonymous
End Namespace

Namespace ParentScope
    Namespace ' ANON-HEADER: Namespace
    End Namespace
End Namespace
Namespace : End Namespace : Namespace ColonNamed : End Namespace ' ANON-HEADER: Namespace
Namespace _
ContinuedNamed
End Namespace
Namespace _ ' ANON-HEADER: Namespace
' no written name
End Namespace

#If 0
Namespace
End Namespace
#EndIf
' end of anonymous_header_probe.bi
