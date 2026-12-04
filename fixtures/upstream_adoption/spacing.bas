' Project: fb-linter declaration spacing qualification
' File: spacing.bas
' Purpose: Measure native routine, aggregate and namespace boundaries.
' Responsibilities: Body endings, comments, continuations and explicit access.
' This file intentionally does NOT execute the advisory examples.
#Lang "fb"
Declare Sub forward_routine()
Type Sample
    value As Integer
    Declare Sub first_method()
    Declare Sub second_method()
End Type
Sub Sample.first_method()
End Sub
Sub Sample.second_method()
End Sub
Sub forward_routine()
End Sub
Type Other
    value As Integer
End Type
Dim As Integer module_value
Namespace Inner
    Sub local_routine()
    End Sub
    Type InnerType
        value As Integer
    End Type
End Namespace
Sub continued( _
    ByVal incoming As Integer)
    Print incoming
End Sub
' end of spacing.bas
