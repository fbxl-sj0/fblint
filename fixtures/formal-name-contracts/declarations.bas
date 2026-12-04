' Project: fb-linter formal name regressions
' File: declarations.bas
' Purpose: Exercise independent original declaration naming policies.
' Responsibilities: Named, omitted, keyword, array, callback and overload slots.
' This file intentionally does NOT contain inherited contracts or automatic fixes.
#Lang "fb"
Declare Sub Dimensions(ByVal WidthValue As Long, ByVal HeightValue As Long) ' EXPECT: FBL-API-012@WidthValue FBL-API-012@HeightValue
Sub Dimensions(ByVal ActualWidth As Long, ByVal ActualHeight As Long)
End Sub
Declare Sub PrefixNames(ByVal CountTotal As Long) ' STRICT: FBL-API-012@CountTotal
Sub PrefixNames(ByVal Total As Long)
End Sub
Declare Sub CaseNames(ByVal FirstValue As Long)
Sub CaseNames(ByVal firstvalue As Long)
End Sub
Declare Sub OmittedNames(ByVal As Long)
Sub OmittedNames(ByVal ActualValue As Long)
End Sub
Declare Sub KeywordNames(ByVal Name As Long)
Sub KeywordNames(ByVal CurrentName As Long)
End Sub
Declare Sub ArrayNames(OriginalItems() As Long) ' EXPECT: FBL-API-012@OriginalItems
Sub ArrayNames(CurrentItems() As Long)
End Sub
Declare Function OverloadNames Overload(ByVal InputNumber As Long) As Long ' EXPECT: FBL-API-012@InputNumber
Declare Function OverloadNames Overload(ByRef InputText As String) As Long
Function OverloadNames(ByVal BodyNumber As Long) As Long
    Return BodyNumber
End Function
Function OverloadNames(ByRef InputText As String) As Long
    Return Len(InputText)
End Function
Declare Sub CallbackNames(ByVal CallbackValue As Sub(ByVal OriginalNested As Long))
Sub CallbackNames(ByVal CallbackValue As Sub(ByVal DifferentNested As Long))
End Sub
Declare Sub ContinuedNames( _
    ByVal FirstValue As Long, _ ' EXPECT: FBL-API-012@FirstValue
    ByVal SecondValue As Long) ' EXPECT: FBL-API-012@SecondValue
Sub ContinuedNames(ByVal ActualFirst As Long, ByVal ActualSecond As Long)
End Sub
' end of declarations.bas
