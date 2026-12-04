' Project: fb-linter parent delegation acceptance
' File: parent_delegation.bas
' Purpose: Mark equivalent inherited forwarding methods independently.
' Responsibilities: Value/reference/sub contracts and meaningful wrappers.
' This file intentionally does NOT remove method symbols or change ABI.

Type Root
    Value As Long
    Declare Function ReadValue(ByVal Amount As Long) As Long
    Declare Sub Touch(ByRef Amount As Long)
    Declare Function WithDefault(ByVal Amount As Long = 7) As Long
    Declare Function ReadRef() ByRef As Long
    Declare Sub ArrayTouch(Values() As Long)
    Declare Function TextLength(ByRef Text As Const String = "hello") As Long
End Type
Function Root.ReadValue(ByVal Amount As Long) As Long
    Return Value + Amount
End Function
Sub Root.Touch(ByRef Amount As Long)
    Amount += Value
End Sub
Function Root.WithDefault(ByVal Amount As Long) As Long
    Return Amount
End Function
Function Root.ReadRef() ByRef As Long
    Return Value
End Function
Sub Root.ArrayTouch(Values() As Long)
    Values(0) += 1
End Sub
Function Root.TextLength(ByRef Text As Const String) As Long
    Return Len(Text)
End Function

Type Child Extends Root
    Declare Function ReadValue(ByVal Amount As Long) As Long
    Declare Sub Touch(ByRef Amount As Long)
    Declare Function WithDefault(ByVal Amount As Long = 7) As Long
    Declare Function ReadRef() ByRef As Long
    Declare Sub ArrayTouch(Values() As Long)
    Declare Function TextLength(ByRef Text As Const String = "hello") As Long
End Type
Function Child.ReadValue(ByVal Amount As Long) As Long ' DELEGATE: ReadValue
    Return Base.ReadValue(Amount)
End Function
Sub Child.Touch(ByRef Amount As Long) ' DELEGATE: Touch
    Base.Touch(Amount)
End Sub
Function Child.WithDefault(ByVal Amount As Long) As Long ' DELEGATE: WithDefault
    Return Base.WithDefault(Amount)
End Function
Function Child.ReadRef() ByRef As Long ' DELEGATE: ReadRef
    Return Base.ReadRef()
End Function
Sub Child.ArrayTouch(Values() As Long) ' DELEGATE: ArrayTouch
    Base.ArrayTouch(Values())
End Sub
Function Child.TextLength(ByRef Text As Const String) As Long ' DELEGATE: TextLength
    Function = Base.TextLength(Text)
End Function

Type Changed Extends Root
    Declare Function ReadValue(ByVal Amount As Long) As Long
    Declare Function WithDefault(ByVal Amount As Long = 8) As Long
End Type
Function Changed.ReadValue(ByVal Amount As Long) As Long
    Return Base.ReadValue(Amount + 0)
End Function
Function Changed.WithDefault(ByVal Amount As Long) As Long
    Return Base.WithDefault(Amount)
End Function

' end of parent_delegation.bas
