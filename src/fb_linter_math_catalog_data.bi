' Project: fb-linter mathematical constant policies
' File: fb_linter_math_catalog_data.bi
' Purpose: Supply reviewed binary64 constants from pinned Rust definitions.
' Responsibilities: Names, native value bits, exact decimal data and precision thresholds.
' This file intentionally does NOT perform symbol lookup or parse user source.
#Ifndef FB_LINTER_MATH_CATALOG_DATA_BI
#Define FB_LINTER_MATH_CATALOG_DATA_BI
Const MATH_CATALOG_COUNT As Integer = 21
Private Sub MathCatalogEntry(ByVal Position As Integer, ByRef MacroName As String, ByRef Bits As ULongInt, _
    ByRef Shortest As String, ByRef Exact As String, ByRef MinimumDigits As Integer)
    Select Case Position
    Case 0
        MacroName = "M_E": Bits = &H4005BF0A8B145769ULL
        Shortest = "2.718281828459045"
        Exact = "2.718281828459045090795598298427648842334747314453125"
        MinimumDigits = 4
    Case 1
        MacroName = "M_1_PI": Bits = &H3FD45F306DC9C883ULL
        Shortest = "0.3183098861837907"
        Exact = "0.318309886183790691216444201927515678107738494873046875"
        MinimumDigits = 4
    Case 2
        MacroName = "M_SQRT1_2": Bits = &H3FE6A09E667F3BCDULL
        Shortest = "0.7071067811865476"
        Exact = "0.70710678118654757273731092936941422522068023681640625"
        MinimumDigits = 5
    Case 3
        MacroName = "M_2_PI": Bits = &H3FE45F306DC9C883ULL
        Shortest = "0.6366197723675814"
        Exact = "0.63661977236758138243288840385503135621547698974609375"
        MinimumDigits = 5
    Case 4
        MacroName = "M_2_SQRTPI": Bits = &H3FF20DD750429B6DULL
        Shortest = "1.1283791670955126"
        Exact = "1.1283791670955125585606992899556644260883331298828125"
        MinimumDigits = 5
    Case 5
        MacroName = "M_PI_2": Bits = &H3FF921FB54442D18ULL
        Shortest = "1.5707963267948966"
        Exact = "1.5707963267948965579989817342720925807952880859375"
        MinimumDigits = 5
    Case 6
        MacroName = "M_PI_3": Bits = &H3FF0C152382D7366ULL
        Shortest = "1.0471975511965979"
        Exact = "1.047197551196597853362391106202267110347747802734375"
        MinimumDigits = 5
    Case 7
        MacroName = "M_PI_4": Bits = &H3FE921FB54442D18ULL
        Shortest = "0.7853981633974483"
        Exact = "0.78539816339744827899949086713604629039764404296875"
        MinimumDigits = 5
    Case 8
        MacroName = "M_PI_6": Bits = &H3FE0C152382D7366ULL
        Shortest = "0.5235987755982989"
        Exact = "0.5235987755982989266811955531011335551738739013671875"
        MinimumDigits = 5
    Case 9
        MacroName = "M_PI_8": Bits = &H3FD921FB54442D18ULL
        Shortest = "0.39269908169872414"
        Exact = "0.392699081698724139499745433568023145198822021484375"
        MinimumDigits = 5
    Case 10
        MacroName = "M_LN2": Bits = &H3FE62E42FEFA39EFULL
        Shortest = "0.6931471805599453"
        Exact = "0.69314718055994528622676398299518041312694549560546875"
        MinimumDigits = 5
    Case 11
        MacroName = "M_LN10": Bits = &H40026BB1BBB55516ULL
        Shortest = "2.302585092994046"
        Exact = "2.30258509299404590109361379290930926799774169921875"
        MinimumDigits = 5
    Case 12
        MacroName = "M_LOG2_10": Bits = &H400A934F0979A371ULL
        Shortest = "3.321928094887362"
        Exact = "3.321928094887362181708567732130177319049835205078125"
        MinimumDigits = 5
    Case 13
        MacroName = "M_LOG2E": Bits = &H3FF71547652B82FEULL
        Shortest = "1.4426950408889634"
        Exact = "1.442695040888963387004650940070860087871551513671875"
        MinimumDigits = 5
    Case 14
        MacroName = "M_LOG10_2": Bits = &H3FD34413509F79FFULL
        Shortest = "0.3010299956639812"
        Exact = "0.301029995663981198017467022509663365781307220458984375"
        MinimumDigits = 5
    Case 15
        MacroName = "M_LOG10E": Bits = &H3FDBCB7B1526E50EULL
        Shortest = "0.4342944819032518"
        Exact = "0.43429448190325181666793241674895398318767547607421875"
        MinimumDigits = 5
    Case 16
        MacroName = "M_PI": Bits = &H400921FB54442D18ULL
        Shortest = "3.141592653589793"
        Exact = "3.141592653589793115997963468544185161590576171875"
        MinimumDigits = 3
    Case 17
        MacroName = "M_SQRT2": Bits = &H3FF6A09E667F3BCDULL
        Shortest = "1.4142135623730951"
        Exact = "1.4142135623730951454746218587388284504413604736328125"
        MinimumDigits = 5
    Case 18
        MacroName = "M_TAU": Bits = &H401921FB54442D18ULL
        Shortest = "6.283185307179586"
        Exact = "6.28318530717958623199592693708837032318115234375"
        MinimumDigits = 3
    Case 19
        MacroName = "M_EULER_GAMMA": Bits = &H3FE2788CFC6FB619ULL
        Shortest = "0.5772156649015329"
        Exact = "0.57721566490153286554942724251304753124713897705078125"
        MinimumDigits = 5
    Case 20
        MacroName = "M_PHI": Bits = &H3FF9E3779B97F4A8ULL
        Shortest = "1.618033988749895"
        Exact = "1.6180339887498949025257388711906969547271728515625"
        MinimumDigits = 5
    End Select
End Sub
#EndIf
' end of fb_linter_math_catalog_data.bi
