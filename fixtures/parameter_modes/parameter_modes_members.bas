' Project: fb-linter parameter-mode fixtures
' File: parameter_modes_members.bas
' Purpose: Exercise actual FreeBASIC member formal defaults and hidden receivers.
' Responsibilities: Constructors, property accessors and override body occurrences.
' This file intentionally does NOT import VBA setter or event-framework semantics.
#Lang "fb"
Type ModeObject Extends Object
    Declare Constructor(inputValue As Long = 0)
    Declare Virtual Sub Adjust(oldValue As Long)
    Declare Property Quantity(indexValue As Long) As Long
    Declare Property Quantity(indexValue As Long, setValue As Long)
End Type
Constructor ModeObject(inputValue As Long = 0) ' EXPECT-MODE:inputValue
    Print inputValue
End Constructor
Sub ModeObject.Adjust(oldValue As Long) ' EXPECT-MODE:oldValue
    Print oldValue
End Sub
Property ModeObject.Quantity(indexValue As Long) As Long ' EXPECT-MODE:indexValue
    Return indexValue
End Property
Property ModeObject.Quantity(indexValue As Long, setValue As Long) ' EXPECT-MODE:indexValue EXPECT-MODE:setValue
    Print indexValue, setValue
End Property
Type DerivedMode Extends ModeObject
    Declare Constructor()
    Declare Sub Adjust(overrideValue As Long) Override
End Type
Constructor DerivedMode()
    Base(0)
End Constructor
Sub DerivedMode.Adjust(overrideValue As Long) ' EXPECT-MODE:overrideValue
    Print overrideValue
End Sub
Print "member controls preserved"
' end of parameter_modes_members.bas
