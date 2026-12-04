' Project: fb-linter CRT math precision policy
' File: fb_linter_math_promotion.bi
' Purpose: Review actual Single-to-Double promotions at selected C math calls.
' Responsibilities: Native ABI contracts, original inputs and exact advisory sites.
' This file intentionally does NOT change precision, infer wrappers or rewrite calls.
#Ifndef FB_LINTER_MATH_PROMOTION_BI
#Define FB_LINTER_MATH_PROMOTION_BI

Const MATH_PROMOTION_WORK_LIMIT As LongInt = 32000000
Const MATH_PROMOTION_SITE_LIMIT As LongInt = 4096

' Signature letters describe the C ABI: d double, i int, l long, q long long,
' p writable int pointer. Only floating formals participate in promotion.
' C modf's double output pointer forces its precision. C long double cannot
' be represented by a FreeBASIC Double declaration, so nexttoward is excluded.
Private Function MathPromotionSpec(ByRef AliasText As String) As String
    Select Case AliasText
    Case "acos", "acosh", "asin", "asinh", "atan", "atanh", "cbrt", "ceil", _
         "cos", "cosh", "erf", "erfc", "exp", "exp2", "expm1", "fabs", _
         "floor", "lgamma", "log", "log10", "log1p", "log2", "logb", _
         "nearbyint", "rint", "round", "sin", "sinh", "sqrt", "tan", _
         "tanh", "tgamma", "trunc": Return "d/d"
    Case "ilogb": Return "i/d"
    Case "lrint", "lround": Return "l/d"
    Case "llrint", "llround": Return "q/d"
    Case "atan2", "copysign", "fdim", "fmax", "fmin", "fmod", "hypot", _
         "nextafter", "pow", "remainder": Return "d/dd"
    Case "fma": Return "d/ddd"
    Case "frexp": Return "d/dp"
    Case "remquo": Return "d/ddp"
    Case "ldexp", "scalbn": Return "d/di"
    Case "scalbln": Return "d/dl"
    End Select
    Return ""
End Function

Private Function MathPromotionType(ByVal TypeRow As LongInt, ByVal Mode As String, ByVal Code As String, _
    ByVal ModuleOrdinal As LongInt, ByRef FailureText As String) As Integer
    If TypeRow = 0 Then FailureText = "math promotion native type is incomplete": Return 0
    Dim As LongInt Depth = Schema27Number(TypeRow, 6), Bytes = Schema27Number(TypeRow, 9)
    Dim As String Primitive = Schema27Value(TypeRow, 4)
    If Mode = "byref" Then Depth += 1
    If Mode <> "byval" AndAlso Mode <> "byref" Then Return 0
    If Schema27Number(TypeRow, 5) <> 0 Then Return 0
    If Code = "p" Then
        ' The exponent/quotient output is a writable C int, not a Double
        ' output whose storage would force the original math precision.
        Return (Depth = 1 AndAlso Schema27Number(TypeRow, 7) = 0 AndAlso _
            Schema20Choice(Primitive, "|long|integer|") AndAlso _
            (Primitive = "long" OrElse Schema27Number(Schema27Find("Q", LTrim(Str(ModuleOrdinal))), 6) = 4))
    End If
    If Mode <> "byval" OrElse Depth <> 0 Then Return 0
    Select Case Code
    Case "d": Return (Primitive = "double" AndAlso Bytes = 8)
    Case "i": Return (Bytes = 4 AndAlso Schema20Choice(Primitive, "|long|integer|"))
    Case "q": Return (Bytes = 8 AndAlso Schema20Choice(Primitive, "|longint|integer|"))
    Case "l"
        ' This is the same data model as crt/long.bi: C long is pointer-sized
        ' on the non-Windows 64-bit targets, and 32-bit on Windows and ILP32.
        Dim As LongInt TargetRow = Schema27Find("Q", LTrim(Str(ModuleOrdinal)))
        Dim As String Target = Schema27Value(TargetRow, 2)
        Dim As Integer Split = InStr(Target, "-")
        If Split Then Target = Left(Target, Split - 1)
        Dim As LongInt LongBytes = Schema27Number(TargetRow, 6)
        If Target = "win32" OrElse Target = "win64" OrElse Target = "wince" Then LongBytes = 4
        Return (Bytes = LongBytes AndAlso Schema20Choice(Primitive, "|long|integer|longint|"))
    End Select
    Return 0
End Function

Private Function MathPromotionSignature(ByVal ProcedureId As LongInt, ByRef Spec As String, _
    ByRef Eligible As Integer, ByRef FailureText As String) As Integer
    Eligible = 0
    Dim As String Identity = LTrim(Str(ProcedureId))
    Dim As LongInt Signature = Schema27Find("F", Identity)
    If Signature = 0 Then FailureText = "math promotion selected signature is incomplete": Return 0
    If Schema27Value(Signature, 2) <> "function" OrElse Schema27Number(Signature, 6) <> 0 OrElse _
       Schema27Number(Signature, 4) <> Len(Spec) - 2 OrElse Schema27Find("G", Identity, "-1") > 0 Then Return -1
    Dim As LongInt ModuleOrdinal = Schema27Rows(Signature).ModuleOrdinal
    If MathPromotionType(Schema27Find("NT", "symbol", Identity, "value"), "byval", Left(Spec, 1), ModuleOrdinal, FailureText) = 0 Then Return (Len(FailureText) = 0)
    For Ordinal As Integer = 0 To Len(Spec) - 3
        Dim As LongInt Formal = Schema27Find("G", Identity, LTrim(Str(Ordinal)))
        If Formal = 0 Then FailureText = "math promotion formal is incomplete": Return 0
        If MathPromotionType(Schema27Find("NT", "symbol", Schema27Value(Formal, 2), "value"), _
            Schema27Value(Formal, 4), Mid(Spec, Ordinal + 3, 1), ModuleOrdinal, FailureText) = 0 Then Return (Len(FailureText) = 0)
    Next Ordinal
    Eligible = -1
    Return -1
End Function

Private Function MathPromotionLocation(ByRef Calls As SemanticCallIndex, ByVal Slot As LongInt, _
    Locations() As LongInt, ByRef Location As LongInt, ByRef WorkLeft As LongInt, ByRef FailureText As String) As Integer
    Dim As LongInt NodeRow = Calls.Nodes(Slot).RowIndex
    Location = Locations(NodeRow)
    If Location Then Return -1
    Dim As String CallId = Schema27Value(NodeRow, 1)
    Dim As LongInt Reference = Schema27Find("K", "node", CallId, "source-call-macro-reference")
    If Reference Then
        Dim As LongInt MacroRow = Schema27Find("MR", "symbol", Schema27Value(NodeRow, 9), "reference-" + Schema27Value(Reference, 4))
        If MacroRow = 0 Then FailureText = "math promotion macro reference is incomplete": Return 0
        Dim As String NameText
        Return DeniedApiMacroSite(Schema27Number(MacroRow, 3), Location, NameText, WorkLeft, FailureText, -1)
    End If
    If Calls.Nodes(Slot).ExpressionId > 0 Then
        Dim As SemanticExpressionFact Fact
        Dim As SemanticExpressionOrigin Origin
        If SemanticExpressionRead(Calls.Nodes(Slot).ExpressionId, Fact) AndAlso SemanticExpressionGetOrigin(Fact, Origin, WorkLeft) Then
            Location = Origin.LocationRow: Return -1
        End If
    End If
    FailureText = "math promotion has no exact call origin"
    Return 0
End Function

Sub RunMathPromotionChecks(ByRef RootPath As String)
    If Options.SemanticAnalysis = 0 OrElse SelectedRuleCount = 0 OrElse RuleIsEnabled("FBL-NUM-052", "num") = 0 Then Exit Sub
    If CompilerConstructMetricsAvailable() = 0 Then
        RecordAnalysisFailure "fb-linter: math promotion requires native call ownership for " + RootPath: Exit Sub
    End If
    Dim As LongInt WorkLeft = MATH_PROMOTION_WORK_LIMIT, RowIndex = Schema27First("N")
    Dim As Integer Potential
    Dim As String FailureText
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "math promotion inventory budget exceeded", FailureText) = 0 Then Exit Do
        If Schema27Number(RowIndex, 4) = 9 Then
            Dim As String AliasText = Schema27Value(Schema27Find("T", Schema27Value(RowIndex, 9)), 15)
            If Len(MathPromotionSpec(AliasText)) Then Potential = -1: Exit Do
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    If Potential = 0 Then Exit Sub
    For ModuleOrdinal As LongInt = 1 To Schema27Count("M")
        Dim As String Required(0 To 3) = {"procedure-linkage", "selected-call-argument-inputs", _
            "parsed-expression-origins", "source-call-macro-references"}
        For Position As Integer = 0 To UBound(Required)
            If ExpressionReceiptCapability(ModuleOrdinal, Required(Position)) = 0 Then
                RecordAnalysisFailure "fb-linter: math promotion requires " + Required(Position) + " for " + RootPath: Exit Sub
            End If
        Next Position
    Next ModuleOrdinal
    Dim As SemanticCallIndex Calls
    If SemanticCallIndexBuild(Calls, WorkLeft, FailureText) = 0 Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    Dim Locations() As LongInt
    ReDim Locations(0 To Schema27RowCount)
    RowIndex = Schema27First("H")
    Do While RowIndex > 0
        If SemanticValueSpendWork(WorkLeft, "math promotion binding budget exceeded", FailureText) = 0 Then Exit Do
        If Schema27Value(RowIndex, 1) = "node" AndAlso Schema27Value(RowIndex, 3) = "binding" AndAlso Schema27Value(RowIndex, 5) = "source-binding" Then
            Dim As LongInt NodeRow = Schema27Find("N", Schema27Value(RowIndex, 2))
            If NodeRow = 0 Then FailureText = "math promotion binding has no native node": Exit Do
            Locations(NodeRow) = Schema27Find("LOC", "binding", Schema27Value(RowIndex, 4), "range")
        End If
        RowIndex = Schema27Rows(RowIndex).NextTag
    Loop
    Dim As PrivateUseFinding Pending()
    ReDim Pending(0 To 31)
    Dim As LongInt PendingCount, ByteCount
    Dim As String Bytes(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As LongInt Files(0 To FORMAL_SPAN_FILE_LIMIT)
    Dim As Integer FileCount
    If Len(FailureText) = 0 AndAlso DeniedVerifySources(Bytes(), Files(), FileCount, ByteCount, WorkLeft, FailureText) = 0 Then FailureText = "math promotion sources are incomplete: " + FailureText
    For Slot As LongInt = 1 To Calls.NodeCount
        If Len(FailureText) Then Exit For
        If SemanticValueSpendWork(WorkLeft, "math promotion call budget exceeded", FailureText) = 0 Then Exit For
        Dim As LongInt CallRow = Calls.Nodes(Slot).RowIndex
        If Schema27Number(CallRow, 4) <> 9 Then Continue For
        Dim As String Target = Schema27Value(CallRow, 9)
        Dim As String DeclaredAlias = Schema27Value(Schema27Find("T", Target), 15)
        Dim As String Spec = MathPromotionSpec(DeclaredAlias)
        If Len(Spec) = 0 Then Continue For
        If Schema27Find("K", "symbol", Target, "procedure-linkage") = 0 Then FailureText = "math promotion linkage is incomplete": Exit For
        If Schema27Find("K", "node", Schema27Value(CallRow, 1), "call-kind") = 0 Then FailureText = "math promotion selected call kind is incomplete": Exit For
        Dim As String AliasText = SemanticCallExternalAlias(Calls, Slot, WorkLeft, FailureText)
        If Len(FailureText) Then Exit For
        If Len(AliasText) = 0 Then Continue For
        Dim As Integer Eligible
        If MathPromotionSignature(Schema27Number(CallRow, 9), Spec, Eligible, FailureText) = 0 Then Exit For
        If Eligible = 0 Then Continue For
        Dim As Integer Promoted = -1
        For Ordinal As Integer = 0 To Len(Spec) - 3
            If Mid(Spec, Ordinal + 3, 1) <> "d" Then Continue For
            Dim As LongInt ArgumentSlot
            Dim As SemanticExpressionFact InputFact
            If SemanticCallSelectedArgument(Calls, Slot, Ordinal, ArgumentSlot, WorkLeft, FailureText) = 0 Then Exit For
            Dim As String ArgumentId = Schema27Value(Calls.Nodes(ArgumentSlot).RowIndex, 1)
            Dim As String DefaultMode = Schema27Property(ArgumentId, "default-argument")
            ' Omitted defaults are already converted in their declaration.
            ' They are not Single expressions supplied by this call site.
            If DefaultMode = "1" Then Promoted = 0: Exit For
            If DefaultMode <> "0" Then FailureText = "math promotion argument origin is incomplete": Exit For
            If SemanticCallArgumentInput(Schema27Number(Calls.Nodes(ArgumentSlot).RowIndex, 1), InputFact) = 0 Then
                FailureText = "math promotion original argument is incomplete": Exit For
            End If
            Dim As LongInt Selected = Calls.Nodes(Calls.Nodes(ArgumentSlot).LeftSlot).RowIndex
            If InputFact.Primitive <> "single" OrElse InputFact.PointerDepth <> 0 OrElse InputFact.SubtypeId <> 0 OrElse InputFact.StorageBytes <> 4 Then Promoted = 0: Exit For
            ' The native datatype value 16 is Double; the low nine bits
            ' retain its primitive and pointer depth independently of Const.
            If (Schema27Number(Selected, 8) And &H1FF) <> 16 OrElse Schema27Number(Selected, 10) <> 0 Then
                FailureText = "math promotion selected Double operand is inconsistent": Exit For
            End If
        Next Ordinal
        If Len(FailureText) Then Exit For
        If Promoted = 0 Then Continue For
        If Calls.Nodes(Slot).SourceAmbiguous Then FailureText = "math promotion call origin is ambiguous": Exit For
        If PendingCount >= MATH_PROMOTION_SITE_LIMIT Then FailureText = "math promotion site limit exceeded": Exit For
        If PendingCount > UBound(Pending) Then ReDim Preserve Pending(0 To (UBound(Pending) + 1) * 2 - 1)
        Dim As LongInt Location
        If MathPromotionLocation(Calls, Slot, Locations(), Location, WorkLeft, FailureText) = 0 Then Exit For
        Dim As String AnchorText
        With Pending(PendingCount)
            If UnusedRoundingLocation(Location, .Site, AnchorText, Bytes(), Files(), FileCount, WorkLeft, FailureText) = 0 Then Exit For
            .RuleId = "FBL-NUM-052"
            .MessageText = "C math call '" + AliasText + "' promotes its Single floating inputs to Double. " + _
                "If Single evaluation and results satisfy the numeric contract, review the C99 Single entrypoint '" + AliasText + "f' in the selected CRT. " + _
                "Preserve integer/output arguments and review rounding, precision and error behavior; no automatic rewrite."
        End With
        PendingCount += 1
    Next Slot
    If WorkLeft < 0 AndAlso Len(FailureText) = 0 Then FailureText = "math promotion work budget exceeded"
    If Len(FailureText) Then RecordAnalysisFailure "fb-linter: " + FailureText + " for " + RootPath: Exit Sub
    BeginFindingPublicationPlan WorkLeft
    For Position As LongInt = 0 To PendingCount - 1
        With Pending(Position)
            If PlanFindingPublication(.Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText) = 0 Then Exit For
        End With
    Next Position
    If FinishFindingPublicationPlan() = 0 Then RecordAnalysisFailure "fb-linter: math promotion publication budget exceeded for " + RootPath: Exit Sub
    ConstantInitializeReporting
    For Position As LongInt = 0 To PendingCount - 1
        With Pending(Position)
            ConstantReportAt .Site.Path, .Site.LineNumber, .Site.ColumnNumber, .RuleId, .MessageText, "num", SEVERITY_INFO
        End With
    Next Position
End Sub

#EndIf
' end of fb_linter_math_promotion.bi
