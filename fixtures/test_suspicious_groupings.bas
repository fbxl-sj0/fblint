' Project: fb-linter regression fixtures
' File: test_suspicious_groupings.bas
' Purpose: Exercise related native operation and canonical operand patterns.
' Responsibilities: Component pairs, nested members, indices and quiet controls.
' This file intentionally does NOT execute the arithmetic or repair intent.
#Lang "fb"

Type GroupPoint
    x As Double
    y As Double
    z As Double
    w As Double
End Type
Type GroupNested
    a As GroupPoint
    b As GroupPoint
    c As GroupPoint
End Type

Declare Function GroupCall(ByVal value As Double) As Double

Sub Components(ByRef s1 As GroupPoint, ByRef s2 As GroupPoint, ByRef n1 As GroupNested, ByRef n2 As GroupNested)
    Dim As Double productValue
    Dim As Boolean comparisonValue
    comparisonValue = s1.x = s2.y AndAlso s1.y = s2.y AndAlso s1.z = s2.z ' EXPECT: FBL-NUM-050
    comparisonValue = s1.x < s2.x AndAlso s1.x < s2.y ' EXPECT: FBL-NUM-050
    productValue = s1.x * s2.x + s1.y * s2.y + s1.z * s2.y + s1.w * s2.w ' EXPECT: FBL-NUM-050
    productValue = s1.x * s2.x + s1.y * s2.z + s1.z * s2.z ' EXPECT: FBL-NUM-050
    productValue = s1.x * s2.x + s2.y * s2.y + s1.z * s2.z ' EXPECT: FBL-NUM-050
    productValue = s1.x * s2.x + s1.y * s1.y + s1.z * s2.z ' EXPECT: FBL-NUM-050
    productValue = s1.x * s1.x + s1.y * s2.y + s1.z * s2.z ' EXPECT: FBL-NUM-050
    productValue = s1.x * s2.x + s1.y * s2.y + s1.z * s1.z ' EXPECT: FBL-NUM-050
    productValue = ((s1.x * s2.x) + ((s1.y * s2.y) + (s1.z * s2.y) + (s1.w * s2.w))) ' EXPECT: FBL-NUM-050
    productValue = ((s1.x * s2.x + s1.y * s2.y) + (s1.z * s2.y + s1.w * s2.w)) ' EXPECT: FBL-NUM-050
    productValue = GroupCall((s1.x * s2.x + s1.y * s1.y) / 2) ' EXPECT: FBL-NUM-050
    comparisonValue = s1.x > 0 AndAlso s1.z = s2.z AndAlso s1.y > 0 AndAlso s1.w = s2.z ' EXPECT: FBL-NUM-050
    comparisonValue = n1.a.x = n2.a.x AndAlso n1.b.x = n2.b.x AndAlso n1.c.x = n2.b.x ' EXPECT: FBL-NUM-050
    productValue = -(-(-s1.x * -s2.x) + (-(-s1.y * -s2.y) + -(-s1.z * -s2.y) + -(-s1.w * -s2.w))) ' EXPECT: FBL-NUM-050
    If s1.x < s2.x AndAlso s1.x < s2.y Then ' EXPECT: FBL-NUM-050
        productValue = 0
    End If
    productValue = (s1.x * s2.x + s1.y * s1.y) ' EXPECT: FBL-NUM-050
    productValue = (s1.x * s2.x + s1.y * s2.y + s1.z * s2.y + s1.w * s2.w) ' EXPECT: FBL-NUM-050
    productValue = (s1.x * s2.x) + (s1.y * s2.y) + (s1.z * s2.y) + (s1.w * s2.w) ' EXPECT: FBL-NUM-050
    productValue = ((s1.x * s2.x) + (s1.y * s2.y) + (s1.z * s2.y) + (s1.w * s2.w)) ' EXPECT: FBL-NUM-050
    productValue = (((s1.x * s2.x) + (s1.y * s2.y) + (s1.z * s2.y)) + (s1.w * s2.w)) ' EXPECT: FBL-NUM-050
    productValue = (s1.x * s2.x + s2.y * s2.y) / 2 ' EXPECT: FBL-NUM-050
    comparisonValue = s1.x > 0 AndAlso s1.y > 0 AndAlso s1.w = s2.z AndAlso s1.w = s2.w ' EXPECT: FBL-NUM-050
    If productValue > 0 Then
        comparisonValue = s1.x < s2.x AndAlso s1.y < s2.y
    Else
        comparisonValue = s1.x <= s2.x AndAlso s1.x <= s2.y ' EXPECT: FBL-NUM-050
    End If
    productValue = -IIf(-s1.x < -s2.x AndAlso -s1.x < -s2.y, s1.z, s2.x) ' EXPECT: FBL-NUM-050
    ' Corrected upstream controls preserve the intended component pairs.
    comparisonValue = s1.x = s2.x AndAlso s1.y = s2.y AndAlso s1.z = s2.z
    productValue = s1.x * s2.x + s1.y * s2.y + s1.z * s2.z + s1.w * s2.w
    productValue = s1.y * s2.z - s1.z * s2.y
    comparisonValue = s1.x = s2.y
    comparisonValue = s1.x = s1.x AndAlso s1.y = s2.y AndAlso s1.z = s2.z
    productValue = s1.x * s2.y + s1.z * s2.w
    productValue = s1.x * GroupCall(s2.x) + s1.y * s2.y
    productValue = (s1.x + 1) * (s2.x + 2) + (s1.y + 1) * (s1.y + 2)
    comparisonValue = n1.a.x = n2.a.x AndAlso n1.b.x = n2.b.x AndAlso n1.c.x = n2.c.x
End Sub

Sub Indices(leftValues() As Double, rightValues() As Double, ByVal i As Integer, ByVal j As Integer, ByVal k As Integer)
    Dim As Double productValue
    productValue = leftValues(i) * rightValues(i) + leftValues(j) * rightValues(k) ' EXPECT: FBL-NUM-050
    productValue = leftValues(i) * rightValues(i) + leftValues(j) * leftValues(j) ' EXPECT: FBL-NUM-050
    productValue = leftValues(i) * rightValues(i) + leftValues(j) * rightValues(j)
    productValue = leftValues(i) * rightValues(j) + leftValues(j) * rightValues(i)
End Sub

Sub PlainValues(ByVal a As Integer, ByVal b As Integer, ByVal c As Integer)
    Dim As Integer productValue
    productValue = a * a + b * c + c * c ' EXPECT: FBL-NUM-050 x2
    productValue = a * b + a * a ' EXPECT: FBL-NUM-050
    productValue = a * b + b * a
End Sub

' end of test_suspicious_groupings.bas
