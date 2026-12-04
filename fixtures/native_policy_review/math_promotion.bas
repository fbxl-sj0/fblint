' Project: fb-linter CRT math promotion qualification
' File: math_promotion.bas
' Purpose: Exercise original Single arguments and exact heterogeneous C signatures.
' Responsibilities: Promotion sites, explicit intent and native identity controls.
' This file intentionally does NOT execute or link imported math functions.
#Include Once "crt/long.bi"
Extern "C"
    Declare Function MathCos Alias "cos" (ByVal Value As Double) As Double
    Declare Function MathPow Alias "pow" (ByVal First As Double, ByVal Last As Double) As Double
    Declare Function MathFma Alias "fma" (ByVal First As Double, ByVal Middle As Double, ByVal Last As Double) As Double
    Declare Function MathFrexp Alias "frexp" (ByVal Value As Double, ByVal Exponent As Long Ptr) As Double
    Declare Function MathRemquo Alias "remquo" (ByVal First As Double, ByVal Last As Double, ByVal Quotient As Long Ptr) As Double
    Declare Function MathLdexp Alias "ldexp" (ByVal Value As Double, ByVal Exponent As Long) As Double
    Declare Function MathScalbn Alias "scalbn" (ByVal Value As Double, ByVal Exponent As Long) As Double
    Declare Function MathScalbln Alias "scalbln" (ByVal Value As Double, ByVal Exponent As CLong) As Double
    Declare Function MathIlogb Alias "ilogb" (ByVal Value As Double) As Long
    Declare Function MathLrint Alias "lrint" (ByVal Value As Double) As CLong
    Declare Function MathLround Alias "lround" (ByVal Value As Double) As CLong
    Declare Function MathLlrint Alias "llrint" (ByVal Value As Double) As LongInt
    Declare Function MathLlround Alias "llround" (ByVal Value As Double) As LongInt
    Declare Function MathCosf Alias "cosf" (ByVal Value As Single) As Single
    Declare Function DefaultCos Alias "cos" (ByVal Value As Double = CSng(0.25)) As Double
    Declare Function WrongReturn Alias "cos" (ByVal Value As Double) As Single
    Declare Function WrongInput Alias "cos" (ByVal Value As Single) As Double
    Declare Function WrongOutput Alias "frexp" (ByVal Value As Double, ByVal Exponent As Double Ptr) As Double
    Declare Function DoubleOutput Alias "modf" (ByVal Value As Double, ByVal IntegralPart As Double Ptr) As Double
    Declare Function LongDoubleBoundary Alias "nexttoward" (ByVal Value As Double, ByVal Direction As Double) As Double
End Extern

Namespace LocalMath
    Function BodyCos CDecl Alias "cos" (ByVal Value As Double) As Double
        Return Value
    End Function
End Namespace

#Define PromotedCos(Value) MathCos(Value)
#Define NestedCos(Value) PromotedCos(Value)

Sub InspectMath(ByVal First As Single, ByVal Last As Single, ByVal Wide As Double)
    Dim As Double Result
    Dim As Long Exponent
    Dim As CLong LongResult
    Dim As LongInt WideResult
    Result = MathCos(First) ' MATH: MathCos
    Result = MathPow(First, Last) ' MATH: MathPow
    Result = MathFma(First, Last, First) ' MATH: MathFma
    Result = MathFrexp(First, @Exponent) ' MATH: MathFrexp
    Result = MathRemquo(First, Last, @Exponent) ' MATH: MathRemquo
    Result = MathLdexp(First, 2) ' MATH: MathLdexp
    Result = MathScalbn(First, 2) ' MATH: MathScalbn
    Result = MathScalbln(First, 2) ' MATH: MathScalbln
    Exponent = MathIlogb(First) ' MATH: MathIlogb
    LongResult = MathLrint(First) ' MATH: MathLrint
    LongResult = MathLround(First) ' MATH: MathLround
    WideResult = MathLlrint(First) ' MATH: MathLlrint
    WideResult = MathLlround(First) ' MATH: MathLlround
    Result = MathCos(0.25f) ' MATH: MathCos
    Result = MathCos(CSng(Wide)) ' MATH: MathCos
    Result = MathCos((First)) ' MATH: MathCos
    Result = PromotedCos(First) ' MATH: PromotedCos
    Result = NestedCos(First) ' MATH: NestedCos
    MathCos(First) ' MATH: MathCos
    Result = DefaultCos()
    Result = MathCos(Wide)
    Result = MathCos(CDbl(First))
    Result = MathCos(1)
    Result = MathCos(0.25)
    Result = MathPow(First, Wide)
    Result = MathPow(Wide, Last)
    Result = MathFma(First, Last, Wide)
    Result = MathCosf(First)
    Result = Sin(First)
    Result = Cos(First)
    Result = LocalMath.BodyCos(First)
    Result = WrongReturn(First)
    Result = WrongInput(First)
    Dim As Double DoubleExponent
    Result = WrongOutput(First, @DoubleExponent)
    Result = DoubleOutput(First, @DoubleExponent)
    Result = LongDoubleBoundary(First, Wide)
    Dim As Function(ByVal As Double) As Double Indirect = @MathCos
    Result = Indirect(First)
End Sub

' end of math_promotion.bas
