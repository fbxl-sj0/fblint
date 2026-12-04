' Project: fb-linter
' File: fb_linter_numeric_semantics.bi
' Purpose: Review numeric operations and assignments using compiler identities.
' Responsibilities: Operand types, exact values, destination receipts and sites.
' This file intentionally does NOT infer types or values from source spelling.
'
' The common AST conversion constructor snapshots actual numeric inputs before
' folding or lowering. EX retains operation patterns and assignment receipts
' retain assignment-only advice. Neither source spelling nor a lowered runtime
' helper establishes the original numeric destination.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_NUMERIC_SEMANTICS_BI
#Define FB_LINTER_NUMERIC_SEMANTICS_BI
#Include Once "fb_linter_conversion_policy.bi"

' A compact full model can contain several million relationships for one
' million compiler identities. Allow bounded linear passes over those rows.
Const NUMERIC_SEMANTIC_WORK_LIMIT As LongInt = 8 * SCHEMA27_ROW_LIMIT
Const NUMERIC_SEMANTIC_DEPTH_LIMIT As Integer = 128

' -------------------------------------------------------------------------
' Policy selection and target-selected numeric types
' -------------------------------------------------------------------------

Function NumericSemanticDestinationsEnabled() As Integer
    Return (RuleIsEnabled("FBL-NUM-002", "num") OrElse RuleIsEnabled("FBL-NUM-003", "num") OrElse _
        RuleIsEnabled("FBL-NUM-018", "num") OrElse RuleIsEnabled("FBL420", "type-safety"))
End Function

Function NumericSemanticRulesEnabled() As Integer
    Return (RuleIsEnabled("FBL-NUM-001", "num") OrElse RuleIsEnabled("FBL-NUM-002", "num") OrElse _
        RuleIsEnabled("FBL-NUM-003", "num") OrElse RuleIsEnabled("FBL-NUM-005", "num") OrElse _
        RuleIsEnabled("FBL-NUM-013", "num") OrElse RuleIsEnabled("FBL-NUM-014", "num") OrElse _
        RuleIsEnabled("FBL-NUM-018", "num") OrElse RuleIsEnabled("FBL420", "type-safety") OrElse _
        RuleIsEnabled("FBL431", "numeric") OrElse RuleIsEnabled("FBL404", "numeric") OrElse _
        RuleIsEnabled("FBL405", "numeric") OrElse RuleIsEnabled("FBL406", "numeric") OrElse _
        RuleIsEnabled("FBL407", "numeric") OrElse RuleIsEnabled("FBL408", "numeric"))
End Function

' Y holds target-selected storage widths. INTEGER can be 16, 32 or 64 bits;
' its spelling is never a width guarantee. Enums and Boolean are separate
' domains, and user-defined conversions do not establish scalar arithmetic.
' Conversion callers opt into Boolean and wide types; arithmetic callers keep
' their existing bounded domains and cannot accidentally shift by a wide count.
Function NumericSemanticType(ByVal DataTypeId As LongInt, ByVal SubTypeId As LongInt, _
    ByRef NumericType As ConversionNumericType, ByVal ModuleOrdinal As LongInt, _
    ByVal AllowWideInteger As Integer = 0, _
    ByVal AllowBoolean As Integer = 0) As Integer
    NumericType.IsFloating = 0: NumericType.IsSigned = 0
    NumericType.IsBoolean = 0: NumericType.BitWidth = 0
    If DataTypeId < 0 OrElse (DataTypeId And &h1e0) <> 0 OrElse SubTypeId <> 0 Then Return 0
    ' Primitive slots can move between compiler ABIs. The module's accepted
    ' type table identifies scalar domains without treating strings or enums
    ' as integers merely because their storage class is numeric.
    Dim As String TypeName = LCase(Schema27PrimitiveName(DataTypeId And 31, ModuleOrdinal))
    Select Case TypeName
    Case "boolean": If AllowBoolean = 0 Then Return 0
    Case "byte", "ubyte", "short", "ushort", "integer", "uinteger", _
         "long", "ulong", "longint", "ulongint", "single", "double"
    Case "integer128", "uinteger128": If AllowWideInteger = 0 Then Return 0
    Case Else: Return 0
    End Select
    Dim As LongInt TypeRow = Schema27Find("Y", LTrim(Str(ModuleOrdinal)), LTrim(Str(DataTypeId And 31)))
    If TypeRow = 0 Then Return 0
    Select Case Schema27Value(TypeRow, 3)
    Case "integer"
    Case "float": NumericType.IsFloating = -1
    Case Else: Return 0
    End Select
    Dim As LongInt ByteWidth = Schema27Number(TypeRow, 4)
    If ByteWidth < 1 OrElse (ByteWidth > 8 AndAlso (ByteWidth <> 16 OrElse AllowWideInteger = 0)) Then Return 0
    NumericType.BitWidth = CInt(ByteWidth * 8)
    NumericType.IsSigned = (Schema27Number(TypeRow, 6) <> 0)
    NumericType.IsBoolean = (TypeName = "boolean")
    Return ConversionTypeValid(NumericType, AllowWideInteger)
End Function

' Destination width does not require evaluating a value in that domain.
' Keep 128-bit destinations separate from the intentionally 64-bit magnitude
' evaluators. The latter must never shift a ULongInt by 127 or truncate a value.
Function NumericSemanticIntegerWidth(ByVal DataTypeId As LongInt, ByVal SubTypeId As LongInt, _
    ByVal ModuleOrdinal As LongInt) As Integer
    Dim As ConversionNumericType NumericType
    If NumericSemanticType(DataTypeId, SubTypeId, NumericType, ModuleOrdinal, -1) = 0 Then Return 0
    If NumericType.IsFloating Then Return 0
    Return NumericType.BitWidth
End Function

Function NumericSemanticExpressionType(ByVal ExpressionRow As LongInt, _
    ByRef NumericType As ConversionNumericType, ByVal AllowWideInteger As Integer = 0, _
    ByVal AllowBoolean As Integer = 0) As Integer
    If ExpressionRow = 0 Then Return 0
    Return NumericSemanticType(Schema27Number(ExpressionRow, 12), Schema27Number(ExpressionRow, 14), _
        NumericType, Schema27Rows(ExpressionRow).ModuleOrdinal, AllowWideInteger, AllowBoolean)
End Function

' -------------------------------------------------------------------------
' Compiler values and bounded arithmetic
' -------------------------------------------------------------------------

Function NumericSemanticValue(ByVal ExpressionRow As LongInt) As LongInt
    Return Schema27Find("C", "expression", Schema27Value(ExpressionRow, 1))
End Function

Function NumericSemanticInteger(ByVal ExpressionRow As LongInt, ByRef Magnitude As ULongInt, _
    ByRef NegativeValue As Integer) As Integer
    Dim As LongInt ValueRow = NumericSemanticValue(ExpressionRow)
    Select Case Schema27Value(ValueRow, 3)
    Case "signed", "unsigned"
        Return ConversionIntegerMagnitude(Schema27Value(ValueRow, 4), Magnitude, NegativeValue)
    End Select
    Return 0
End Function

Function NumericSemanticNegative(ByVal ExpressionRow As LongInt) As Integer
    Dim As LongInt ValueRow = NumericSemanticValue(ExpressionRow)
    Dim As ULongInt Magnitude
    Dim As Integer NegativeValue
    If NumericSemanticInteger(ExpressionRow, Magnitude, NegativeValue) Then Return NegativeValue
    If Schema27Value(ValueRow, 3) <> "float64-bits" Then Return 0
    Dim As ConversionFloat64 FloatingValue
    If ConversionFloatBits(Schema27Value(ValueRow, 4), FloatingValue.Bits) = 0 Then Return 0
    Return (FloatingValue.Value < 0)
End Function

Sub NumericSemanticReport(ByRef RootPath As String, ByVal ExpressionRow As LongInt, _
    ByVal AtOperator As Integer, ByRef RuleId As String, ByRef MessageText As String, _
    ByRef CategoryText As String = "num")
    If RuleIsEnabled(RuleId, CategoryText) = 0 Then Exit Sub
    Dim As String SitePath
    Dim As Integer SiteLine, SiteColumn
    BooleanExpressionSite RootPath, ExpressionRow, AtOperator, SitePath, SiteLine, SiteColumn
    If SiteLine < 1 Then Exit Sub
    ConstantReportAt SitePath, SiteLine, SiteColumn, RuleId, MessageText, CategoryText
End Sub

' Compute mathematical magnitudes without overflowing the linter itself.
' Each known operand must fit the selected operation type. This deliberately
' excludes mixed signed/unsigned reinterpretation and reports storage overflow,
' not a claim that every backend gives it the same runtime behavior.
Function NumericSemanticConstantOverflow(ByVal ExpressionRow As LongInt) As Integer
    Dim As ConversionNumericType ResultType
    If NumericSemanticExpressionType(ExpressionRow, ResultType) = 0 OrElse ResultType.IsFloating Then Return 0
    Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
    If Schema27Value(OperandRow, 2) <> "binary" Then Return 0
    Dim As String OperationText = Schema27Value(OperandRow, 3)
    If OperationText <> "add" AndAlso OperationText <> "subtract" AndAlso OperationText <> "multiply" Then Return 0
    Dim As LongInt LeftRow = Schema27Find("E", Schema27Value(OperandRow, 4))
    Dim As LongInt RightRow = Schema27Find("E", Schema27Value(OperandRow, 5))
    Dim As ULongInt LeftMagnitude, RightMagnitude, ResultMagnitude
    Dim As Integer LeftNegative, RightNegative, ResultNegative
    If NumericSemanticInteger(LeftRow, LeftMagnitude, LeftNegative) = 0 OrElse _
       NumericSemanticInteger(RightRow, RightMagnitude, RightNegative) = 0 Then Return 0
    If ConversionIntegerFits(LeftMagnitude, LeftNegative, ResultType) = 0 OrElse _
       ConversionIntegerFits(RightMagnitude, RightNegative, ResultType) = 0 Then Return 0
    If OperationText = "multiply" Then
        If RightMagnitude <> 0 AndAlso LeftMagnitude > &hffffffffffffffffull \ RightMagnitude Then Return -1
        ResultMagnitude = LeftMagnitude * RightMagnitude
        ResultNegative = (LeftNegative <> RightNegative)
    Else
        If OperationText = "subtract" AndAlso RightMagnitude <> 0 Then RightNegative = (RightNegative = 0)
        If (LeftNegative <> 0) = (RightNegative <> 0) Then
            If LeftMagnitude > &hffffffffffffffffull - RightMagnitude Then Return -1
            ResultMagnitude = LeftMagnitude + RightMagnitude
            ResultNegative = LeftNegative
        ElseIf LeftMagnitude >= RightMagnitude Then
            ResultMagnitude = LeftMagnitude - RightMagnitude: ResultNegative = LeftNegative
        Else
            ResultMagnitude = RightMagnitude - LeftMagnitude: ResultNegative = RightNegative
        End If
    End If
    If ResultMagnitude = 0 Then ResultNegative = 0
    Return (ConversionIntegerFits(ResultMagnitude, ResultNegative, ResultType) = 0)
End Function

' Each selected conversion owns its immediate input. Searching descendant
' products would attribute another operation to this boundary and revisit
' the same subtree at every enclosing binary operator. Original selected
' operands expose the actual inner conversion separately when one exists.
Function NumericSemanticNarrowProduct(ByVal ExpressionRow As LongInt, ByVal TargetWidth As Integer, _
    ByRef WorkLeft As LongInt) As LongInt
    For Depth As Integer = 0 To NUMERIC_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse ExpressionRow = 0 Then Return 0
        Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
        If Schema27Value(OperandRow, 2) = "group" Then
            ExpressionRow = Schema27Find("E", Schema27Value(OperandRow, 4))
        ElseIf OperandRow = 0 Then
            Dim As LongInt PreviousRow = Schema27Alias(Schema27Key("expression-predecessor", Schema27Value(ExpressionRow, 1)))
            If PreviousRow = 0 Then Return 0
            ExpressionRow = Schema27Find("E", Schema27Value(PreviousRow, 4))
        Else
            ' Explicit casts acknowledge this boundary. Misplaced widening
            ' remains a separate policy, including casts that happen too late.
            If Schema27Value(OperandRow, 2) <> "binary" OrElse Schema27Value(OperandRow, 3) <> "multiply" OrElse _
               Schema27Value(ExpressionRow, 11) = "overloaded" Then Return 0
            Dim As ConversionNumericType ResultType
            If NumericSemanticExpressionType(ExpressionRow, ResultType) = 0 OrElse ResultType.IsFloating OrElse _
               ResultType.BitWidth >= TargetWidth Then Return 0
            If NumericSemanticValue(ExpressionRow) = 0 OrElse NumericSemanticConstantOverflow(ExpressionRow) Then Return ExpressionRow
            Return 0
        End If
    Next Depth
    WorkLeft = -1
    Return 0
End Function

' -------------------------------------------------------------------------
' Rounding and local result-domain proofs
' -------------------------------------------------------------------------

Sub NumericSemanticRounding(ByRef RootPath As String, ByVal ExpressionRow As LongInt, _
    ByVal InputRow As LongInt, ByVal TargetDataType As LongInt, ByRef WorkLeft As LongInt)
    If RuleIsEnabled("FBL-NUM-018", "num") = 0 OrElse (TargetDataType And &H1E0) <> 0 Then Exit Sub
    ' Boolean normalizes truth to zero or minus one. That boundary does
    ' not perform the integer rounding described by this policy.
    If (TargetDataType And 31) = 1 Then Exit Sub
    Dim As LongInt TypeRow = Schema27Find("Y", LTrim(Str(Schema27Rows(ExpressionRow).ModuleOrdinal)), _
        LTrim(Str(TargetDataType And 31)))
    If Schema27Value(TypeRow, 3) <> "integer" Then Exit Sub
    ' Parentheses and floating wrappers preserve this rounding pattern. An
    ' integer cast owns its own report, so an outer boundary stops there.
    Dim As Integer Depth
    Do While InputRow > 0
        WorkLeft -= 1: Depth += 1
        If WorkLeft < 0 OrElse Depth > NUMERIC_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Exit Sub
        Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(InputRow, 1))
        If Schema27Value(OperandRow, 2) = "group" Then
            InputRow = Schema27Find("E", Schema27Value(OperandRow, 4))
        ElseIf Schema27Value(OperandRow, 2) = "cast" Then
            Dim As ConversionNumericType WrapperType
            If Schema27Value(InputRow, 11) = "overloaded" OrElse _
               NumericSemanticExpressionType(InputRow, WrapperType) = 0 OrElse WrapperType.IsFloating = 0 Then Exit Do
            ' Floating wrappers do not acknowledge an integer conversion.
            ' Integer wrappers stop here because their own EX cast owns it.
            InputRow = Schema27Find("E", Schema27Value(OperandRow, 4))
        ElseIf OperandRow = 0 Then
            Dim As LongInt PreviousRow = Schema27Alias(Schema27Key("expression-predecessor", Schema27Value(InputRow, 1)))
            If PreviousRow = 0 Then Exit Do
            InputRow = Schema27Find("E", Schema27Value(PreviousRow, 4))
        Else
            Exit Do
        End If
    Loop
    Dim As LongInt AddRow = Schema27Find("EX", Schema27Value(InputRow, 1))
    Dim As ConversionNumericType SumType
    If Schema27Value(AddRow, 3) <> "add" OrElse Schema27Value(InputRow, 11) = "overloaded" OrElse _
       NumericSemanticExpressionType(InputRow, SumType) = 0 OrElse SumType.IsFloating = 0 Then Exit Sub
    For ArgumentIndex As Integer = 4 To 5
        Dim As LongInt ArgumentRow = Schema27Find("E", Schema27Value(AddRow, ArgumentIndex))
        Dim As LongInt ValueRow = NumericSemanticValue(ArgumentRow)
        If Schema27Value(ValueRow, 3) = "float64-bits" AndAlso Schema27Value(ValueRow, 4) = "0x3FE0000000000000" Then
            ' A generated operand can invalidate the complete range while
            ' leaving the surrounding cast or addition operator physical.
            Dim As Integer AtOperator = (Schema27Number(ExpressionRow, 2) <> 1)
            NumericSemanticReport RootPath, ExpressionRow, AtOperator, "FBL-NUM-018", _
                "compiler-selected integer conversion adds 0.5 before round-to-even conversion; review the intended rounding rule."
            Exit For
        End If
    Next ArgumentIndex
End Sub

' A source identity can survive an implicit conversion. Only use its result
' domain when the fresh input keeps both its class and complete scalar type.
' Group receipts preserve the value; arbitrary provenance edges do not. This
' is a bounded local proof, not a search for constraints in surrounding code.
Function NumericSemanticResultFits(ByVal ExpressionRow As LongInt, ByVal ActualRow As LongInt, _
    ByRef TargetType As Const ConversionNumericType, ByRef WorkLeft As LongInt) As Integer
    Dim As ConversionNumericType SourceType
    If NumericSemanticExpressionType(ActualRow, SourceType) = 0 OrElse _
       SourceType.IsFloating OrElse SourceType.IsSigned = 0 Then Return 0
    For Depth As Integer = 0 To NUMERIC_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1
        If WorkLeft < 0 OrElse ExpressionRow = 0 Then Return 0
        If Schema27Number(ExpressionRow, 12) <> Schema27Number(ActualRow, 12) OrElse _
           Schema27Number(ExpressionRow, 14) <> Schema27Number(ActualRow, 14) OrElse _
           Schema27Number(ExpressionRow, 8) <> Schema27Number(ActualRow, 8) Then Return 0
        Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
        If Schema27Number(ExpressionRow, 8) = FBLINT_SEMANTIC_NODE_CLASS_IIF Then
            ' IIf and short-circuit results own a compiler temporary. Matching
            ' that binding prevents an old parser occurrence for another result
            ' from supplying a value proof to this fresh selected input.
            If Schema27Number(ActualRow, 13) <= 0 OrElse _
               Schema27Number(ExpressionRow, 13) <> Schema27Number(ActualRow, 13) Then Return 0
        End If
        If Schema27Value(OperandRow, 2) = "group" Then
            ExpressionRow = Schema27Find("E", Schema27Value(OperandRow, 4))
        ElseIf OperandRow = 0 AndAlso Schema27Number(ExpressionRow, 8) = FBLINT_SEMANTIC_NODE_CLASS_IIF AndAlso _
               Schema27Find("K", "expression", Schema27Value(ExpressionRow, 1), "original-iif-inputs") = 0 Then
            ' Parser unwinding can reobserve the same temporary without copying
            ' its IIf receipt. Follow only while class, type and binding match;
            ' an edge on its own never proves preservation of a numeric value.
            Dim As LongInt PreviousRow = Schema27Alias(Schema27Key("expression-predecessor", Schema27Value(ExpressionRow, 1)))
            If PreviousRow = 0 Then Exit For
            ExpressionRow = Schema27Find("E", Schema27Value(PreviousRow, 4))
        Else
            Exit For
        End If
        If Depth = NUMERIC_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Return 0
    Next Depth
    Dim As LongInt OperandRow = Schema27Find("EX", Schema27Value(ExpressionRow, 1))
    Dim As String OperationText = Schema27Value(OperandRow, 3)
    Dim As LongInt ClassId = Schema27Number(ExpressionRow, 8)
    If Schema27Value(ExpressionRow, 11) = "builtin" AndAlso Schema27Value(OperandRow, 2) = "binary" Then
        ' FB comparisons and short-circuit logical operators normalize to
        ' zero or minus one. Bitwise And/Or are deliberately absent here.
        If (ClassId = FBLINT_SEMANTIC_NODE_CLASS_BOP AndAlso _
            Schema27Value(ActualRow, 10) = OperationText AndAlso _
            Schema27Value(ActualRow, 11) = "builtin" AndAlso BooleanModelRelation(OperationText)) OrElse _
           (ClassId = FBLINT_SEMANTIC_NODE_CLASS_IIF AndAlso _
            (OperationText = "logical-and" OrElse OperationText = "logical-or")) Then
            Return ConversionIntegerFits(0, 0, TargetType) AndAlso _
                ConversionIntegerFits(1, -1, TargetType)
        End If
    End If
    If ClassId <> FBLINT_SEMANTIC_NODE_CLASS_IIF Then Return 0
    Dim As LongInt InputRow = Schema27Find("K", "expression", Schema27Value(ExpressionRow, 1), "original-iif-inputs")
    If InputRow = 0 Then Return 0
    ' Restrict IIf to two compiler-valued arms already in its exact result
    ' type. Mixed-type coercions or unknown arms need a separate value proof;
    ' fitting their old parser values alone would not establish the result.
    For Arm As Integer = 1 To 2
        WorkLeft -= 1: If WorkLeft < 0 Then Return 0
        Dim As LongInt ArmRow = Schema27Find("E", FblintTsvField(Schema27Value(InputRow, 4), Arm))
        If ArmRow = 0 OrElse Schema27Number(ArmRow, 8) <> FBLINT_SEMANTIC_NODE_CLASS_CONST OrElse _
           Schema27Number(ArmRow, 12) <> Schema27Number(ActualRow, 12) OrElse _
           Schema27Number(ArmRow, 14) <> Schema27Number(ActualRow, 14) Then Return 0
        Dim As LongInt ValueRow = NumericSemanticValue(ArmRow)
        ' A well-formed integer value can still contradict its recorded source
        ' type. Such an arm cannot prove preservation through this signed IIf.
        If ConversionValueFits(Schema27Value(ValueRow, 3), Schema27Value(ValueRow, 4), SourceType) = 0 OrElse _
           ConversionValueFits(Schema27Value(ValueRow, 3), Schema27Value(ValueRow, 4), TargetType) = 0 Then Return 0
    Next Arm
    Return -1
End Function

' All implicit scalar boundaries share one type/value policy. Source rows
' select reporting sites and operation patterns; the fresh selected row owns
' the actual type/value, including earlier conversions folded into this AST.
' -------------------------------------------------------------------------
' Shared implicit numeric boundary policy
' -------------------------------------------------------------------------

Sub NumericSemanticConversion(ByRef RootPath As String, ByVal ExpressionRow As LongInt, _
    ByVal TargetDataType As LongInt, ByVal TargetSubType As LongInt, ByRef WorkLeft As LongInt, _
    ByVal ActualRow As LongInt, ByVal OriginalRow As LongInt)
    If ExpressionRow = 0 Then Exit Sub
    NumericSemanticRounding RootPath, ExpressionRow, ExpressionRow, TargetDataType, WorkLeft
    Dim As Integer TargetWidth = NumericSemanticIntegerWidth(TargetDataType, TargetSubType, _
        Schema27Rows(ExpressionRow).ModuleOrdinal)
    If TargetWidth > 0 AndAlso RuleIsEnabled("FBL-NUM-002", "num") Then
        Dim As LongInt ProductRow = NumericSemanticNarrowProduct(ExpressionRow, TargetWidth, WorkLeft)
        If ProductRow > 0 Then NumericSemanticReport RootPath, ProductRow, -1, "FBL-NUM-002", _
            "compiler-selected integer multiplication uses narrower storage than its eventual destination; widen an operand before multiplication."
    End If
    Dim As ConversionNumericType SourceType, TargetType
    ' Conversion classification needs type domains, not wide arithmetic.
    ' Other callers retain the bounded 64-bit default until their value and
    ' shift operations explicitly support a larger carrier.
    If NumericSemanticExpressionType(ActualRow, SourceType, -1, -1) = 0 OrElse _
       NumericSemanticType(TargetDataType, TargetSubType, TargetType, Schema27Rows(ExpressionRow).ModuleOrdinal, -1, -1) = 0 Then Exit Sub
    Dim As LongInt ValueRow = NumericSemanticValue(ActualRow)
    Dim As Integer LossFlags = ConversionTypeLoss(SourceType, TargetType)
    ' Integer truth normalization and Boolean-to-signed conversion are native
    ' quiet cases. Floating truth tests get separate intent advice, including
    ' known constants. Explicit CBool acknowledges that operation and remains
    ' outside this implicit policy. Boolean is signed zero/minus-one in FB.
    Dim As Integer FloatingTruth = (SourceType.IsFloating AndAlso TargetType.IsBoolean)
    If FloatingTruth Then LossFlags = CONVERSION_LOSS_FRACTION
    If LossFlags = 0 Then Exit Sub
    Dim As Integer ValueFits = ConversionValueFits(Schema27Value(ValueRow, 3), Schema27Value(ValueRow, 4), TargetType)
    If LossFlags <> 0 AndAlso ValueFits = 0 AndAlso FloatingTruth = 0 Then _
        ValueFits = NumericSemanticResultFits(OriginalRow, ActualRow, TargetType, WorkLeft)
    If LossFlags <> 0 AndAlso ValueFits = 0 Then
        Dim As String MessageText = "compiler-selected implicit numeric conversion can lose range, sign or precision; check its input domain or use an intentional conversion."
        If FloatingTruth Then MessageText = "compiler-selected floating value is implicitly used as Boolean; compare explicitly or use CBool to document the intended truth test."
        ' The legacy identifier remains available to old profiles, but reporting
        ' both identifiers for one compiler fact duplicates the same warning.
        If RuleIsEnabled("FBL-NUM-003", "num") Then
            NumericSemanticReport RootPath, ExpressionRow, 0, "FBL-NUM-003", MessageText
        ElseIf RuleIsEnabled("FBL420", "type-safety") Then
            NumericSemanticReport RootPath, ExpressionRow, 0, "FBL420", MessageText, "type-safety"
        End If
    End If

End Sub

' -------------------------------------------------------------------------
' Source receipts and numeric operation patterns
' -------------------------------------------------------------------------

Sub NumericSemanticAssignment(ByRef RootPath As String, ByVal ReceiptRow As LongInt)
    Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(ReceiptRow, 2))
    Dim As ConversionNumericType SourceType, TargetType
    If NumericSemanticExpressionType(ExpressionRow, SourceType, -1) = 0 OrElse _
       NumericSemanticType(Schema27Number(ReceiptRow, 4), 0, TargetType, Schema27Rows(ExpressionRow).ModuleOrdinal, -1) = 0 Then Exit Sub
    Dim As String ExpressionId = Schema27Value(ExpressionRow, 1)
    If TargetType.IsFloating = 0 AndAlso TargetType.IsSigned = 0 AndAlso NumericSemanticNegative(ExpressionRow) Then _
        NumericSemanticReport RootPath, ExpressionRow, 0, "FBL-NUM-005", "compiler-valued negative expression is assigned to an unsigned integer."
    Dim As LongInt SourceOperation = Schema27Find("EX", ExpressionId)
    If TargetType.IsFloating = 0 AndAlso SourceType.IsFloating <> 0 AndAlso _
       Schema27Value(SourceOperation, 3) = "divide" AndAlso Schema27Value(ExpressionRow, 11) <> "overloaded" Then _
        NumericSemanticReport RootPath, ExpressionRow, 0, "FBL404", _
            "compiler-selected floating division is implicitly assigned to an integer; make the intended conversion explicit.", "numeric"
End Sub

' Input properties have already passed referential and module-count closure.
' Use their selected E for values; use the parser E only for reporting and
' operation patterns. The provenance index excludes unevaluated queries.
Sub NumericSemanticInput(ByRef RootPath As String, ByVal ReceiptRow As LongInt, _
    Unevaluated() As UByte, ByRef WorkLeft As LongInt)
    Dim As String Payload = Schema27Value(ReceiptRow, 4)
    If FblintTsvField(Payload, 2) <> "0" Then Exit Sub
    Dim As LongInt OriginalId = ValLng(FblintTsvField(Payload, 0))
    If Unevaluated(OriginalId) Then Exit Sub
    Dim As LongInt OriginalRow = Schema27Find("E", LTrim(Str(OriginalId)))
    ' A logical assignment observation can retain the preceding physical
    ' parser occurrence. Following it selects a site, never a substitute value.
    Dim As LongInt SiteRow = OriginalRow
    Dim As Integer Depth
    For Depth = 0 To NUMERIC_SEMANTIC_DEPTH_LIMIT
        WorkLeft -= 1: If WorkLeft < 0 Then Exit Sub
        If Schema27Number(SiteRow, 2) = 1 OrElse Schema27Find("MR", "expression", Schema27Value(SiteRow, 1), "start") > 0 Then Exit For
        Dim As LongInt PreviousRow = Schema27Alias(Schema27Key("expression-predecessor", Schema27Value(SiteRow, 1)))
        If PreviousRow = 0 Then Exit For
        SiteRow = Schema27Find("E", Schema27Value(PreviousRow, 4))
    Next Depth
    If Depth > NUMERIC_SEMANTIC_DEPTH_LIMIT Then WorkLeft = -1: Exit Sub
    NumericSemanticConversion RootPath, SiteRow, ValLng(FblintTsvField(Payload, 1)), 0, WorkLeft, _
        Schema27Find("E", Schema27Value(ReceiptRow, 2)), OriginalRow
End Sub

Sub NumericSemanticOperation(ByRef RootPath As String, ByVal OperandRow As LongInt, ByRef WorkLeft As LongInt, _
    ByVal CheckRounding As Integer)
    Dim As LongInt ExpressionRow = Schema27Find("E", Schema27Value(OperandRow, 1))
    If ExpressionRow = 0 OrElse Schema27Value(ExpressionRow, 11) = "overloaded" Then Exit Sub
    Dim As LongInt LeftRow = Schema27Find("E", Schema27Value(OperandRow, 4))
    Dim As LongInt RightRow = Schema27Find("E", Schema27Value(OperandRow, 5))
    Dim As ConversionNumericType LeftType, RightType, ResultType
    Dim As Integer LeftKnown = NumericSemanticExpressionType(LeftRow, LeftType)
    Dim As Integer RightKnown = NumericSemanticExpressionType(RightRow, RightType)
    Dim As String OperationText = Schema27Value(OperandRow, 3)
    If NumericSemanticConstantOverflow(ExpressionRow) Then NumericSemanticReport RootPath, ExpressionRow, -1, _
        "FBL-NUM-001", "compiler-valued integer operation exceeds the range of its selected result type."
    If Schema27Value(OperandRow, 2) = "binary" AndAlso LeftKnown <> 0 AndAlso RightKnown <> 0 Then
        If OperationText = "integer-divide" AndAlso (LeftType.IsFloating OrElse RightType.IsFloating) Then _
            NumericSemanticReport RootPath, ExpressionRow, -1, "FBL405", _
                "compiler-selected integer division converts a floating operand to integer before dividing.", "numeric"
        If OperationText = "modulo" AndAlso PortableRulesEnabled() AndAlso _
           (NumericSemanticNegative(LeftRow) OrElse NumericSemanticNegative(RightRow)) Then _
            NumericSemanticReport RootPath, ExpressionRow, -1, "FBL406", _
                "compiler-valued negative Mod operand requires checking remainder conventions when porting between languages.", "numeric"
    End If
    If Schema27Value(OperandRow, 2) = "intrinsic-unary" AndAlso LeftKnown <> 0 Then
        If (OperationText = "floor" OrElse OperationText = "truncate") AndAlso LeftType.IsFloating <> 0 AndAlso _
           NumericSemanticNegative(LeftRow) Then
            NumericSemanticReport RootPath, ExpressionRow, -1, "FBL-NUM-014", _
                "compiler-valued negative operand distinguishes Int (floor) from Fix (truncate toward zero)."
            NumericSemanticReport RootPath, ExpressionRow, -1, "FBL408", _
                "compiler-valued negative operand distinguishes Int (floor) from Fix (truncate toward zero).", "numeric"
        End If
        If OperationText = "absolute-value" AndAlso LeftType.IsFloating = 0 AndAlso LeftType.IsSigned <> 0 Then
            Dim As ULongInt Magnitude
            Dim As Integer NegativeValue
            If NumericSemanticInteger(LeftRow, Magnitude, NegativeValue) <> 0 AndAlso NegativeValue <> 0 AndAlso _
               Magnitude = (1ull Shl (LeftType.BitWidth - 1)) Then NumericSemanticReport RootPath, ExpressionRow, -1, _
                    "FBL431", "compiler-valued Abs operand is the minimum signed integer; its positive magnitude does not fit that operand type.", "numeric"
        End If
    End If
    If CheckRounding AndAlso Schema27Value(OperandRow, 2) = "cast" Then
        NumericSemanticRounding RootPath, ExpressionRow, LeftRow, Schema27Number(ExpressionRow, 12), WorkLeft
    End If

End Sub

' -------------------------------------------------------------------------
' Capability checks and bounded pass orchestration
' -------------------------------------------------------------------------

Sub RunNumericSemanticChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse NumericSemanticRulesEnabled() = 0 Then Exit Sub
    If Schema27CurrentProducerAvailable() = 0 Then Exit Sub
    Dim As Integer CheckDestinations = NumericSemanticDestinationsEnabled()
    Dim As Integer AssignmentFactsAvailable = (RuleIsEnabled("FBL-NUM-005", "num") OrElse RuleIsEnabled("FBL404", "numeric"))
    If RuleIsEnabled("FBL-NUM-005", "num") OrElse RuleIsEnabled("FBL404", "numeric") Then
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "numeric-assignment-targets"), 3) <> "available" Then
                If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                    RecordAnalysisFailure "fb-linter: numeric assignment targets are unavailable for " + RootPath
                AssignmentFactsAvailable = 0
                Exit For
            End If
        Next ModuleOrdinal
    End If
    If CheckDestinations Then
        Dim As String Required(0 To 2) = {"source-numeric-conversions", _
            "unevaluated-query-inputs", "size-query-inputs"}
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            For Feature As Integer = 0 To UBound(Required)
                If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), Required(Feature)), 3) <> "available" Then
                    If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                        RecordAnalysisFailure "fb-linter: numeric conversion inputs require " + Required(Feature) + " for " + RootPath
                    Exit Sub
                End If
            Next Feature
        Next ModuleOrdinal
    End If
    If RuleIsEnabled("FBL-NUM-003", "num") OrElse RuleIsEnabled("FBL420", "type-safety") Then
        For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
            If Schema27Value(Schema27Find("CAP", LTrim(Str(ModuleOrdinal)), "source-numeric-truth-inputs"), 3) <> "available" Then
                If SelectedRuleCount > 0 OrElse Options.RequireSemantic Then _
                    RecordAnalysisFailure "fb-linter: numeric conversion inputs require source-numeric-truth-inputs for " + RootPath
                Exit Sub
            End If
        Next ModuleOrdinal
    End If
    Dim As LongInt WorkLeft = NUMERIC_SEMANTIC_WORK_LIMIT
    Dim As LongInt MaxExpressionId, OriginHeads(), NextOrigins()
    Dim As UByte Unevaluated()
    If CheckDestinations Then ExpressionProvenanceIndex MaxExpressionId, Unevaluated(), OriginHeads(), NextOrigins(), WorkLeft
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: numeric provenance work budget exceeded for " + RootPath: Exit Sub
    Dim As LongInt RowIndex = Schema27First("K")
    Do While RowIndex > 0
        WorkLeft -= 1
        If WorkLeft < 0 Then Exit Do
        If AssignmentFactsAvailable AndAlso Schema27Value(RowIndex, 1) = "expression" AndAlso _
           Schema27Value(RowIndex, 3) = "assignment-target-dtype" Then NumericSemanticAssignment RootPath, RowIndex
        If CheckDestinations AndAlso Schema27Value(RowIndex, 3) = "numeric-conversion-input" Then _
            NumericSemanticInput RootPath, RowIndex, Unevaluated(), WorkLeft
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    RowIndex = Schema27First("EX")
    Do While RowIndex > 0 AndAlso WorkLeft >= 0
        WorkLeft -= 1
        ' SizeOf observes syntax without executing its explicit conversions.
        ' Share the already built query index with cast rounding, rather than
        ' adding another graph walk or suppressing ordinary runtime casts.
        Dim As Integer CheckRounding = -1
        If CheckDestinations Then CheckRounding = (Unevaluated(Schema27Number(RowIndex, 1)) = 0)
        NumericSemanticOperation RootPath, RowIndex, WorkLeft, CheckRounding
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If WorkLeft < 0 Then RecordAnalysisFailure "fb-linter: numeric semantic work budget exceeded for " + RootPath
End Sub

#EndIf
' end of fb_linter_numeric_semantics.bi
