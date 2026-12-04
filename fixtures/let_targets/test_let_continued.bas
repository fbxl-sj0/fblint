' Project: fb-linter LET source-coordinate regressions
' File: test_let_continued.bas
' Purpose: Check continued and colon-separated destinations at physical sites.
' Responsibilities: Comments, omitted slots, conditional code and exact columns.
' This file intentionally does NOT exercise pointer or array alias inference.

#Lang "fb"

Type LetTriple
    FirstValue As Integer
    SecondValue As Integer
    ThirdValue As Integer
End Type

Private Sub CheckPhysicalSites()
    Dim As LetTriple SourceValue = (41, 43, 47)
    Dim As Integer Destination, OtherDestination
    Let(Destination, _
        Destination, _
        Destination) = SourceValue
    Print Destination
    Let(Destination, OtherDestination) = SourceValue: Let(OtherDestination, OtherDestination) = SourceValue
    Print OtherDestination
    /' A nested /' LET(Destination, Destination) '/ comment. '/
    Let(Destination, /' comment '/ Destination) = SourceValue
    Print Destination
    #If 0
        Let(Destination, Destination) = SourceValue
    #EndIf
    Print "LET(Destination, Destination)"
End Sub

CheckPhysicalSites

' end of test_let_continued.bas
