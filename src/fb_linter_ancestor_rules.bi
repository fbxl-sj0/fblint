' Project: fb-linter compiler-owned design policies
' File: fb_linter_ancestor_rules.bi
' Purpose: Measure source-defined ancestry with configurable framework roots.
' Responsibilities: Canonical parent identities, qualified exclusions and sites.
' This file intentionally does NOT infer inheritance from names or alter types.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.

#Ifndef FB_LINTER_ANCESTOR_RULES_BI
#Define FB_LINTER_ANCESTOR_RULES_BI

' Policy input and damaged ownership graphs must not create unbounded work.
Const ANCESTOR_MAX_POLICY_CHARS As Integer = 16384
Const ANCESTOR_MAX_NAME_WORK As LongInt = 5000000

' -------------------------------------------------------------------------
' Qualified ignored-parent policy
' -------------------------------------------------------------------------

Function AncestorIgnoreList(ByRef OptionName As String, ByRef ValueText As String) As String
    Dim As Integer StartPosition = 1, EndPosition
    Dim As String Result, ItemText, Ch
    If Len(ValueText) > ANCESTOR_MAX_POLICY_CHARS Then
        Print "fb-linter: "; OptionName; " exceeds the 16384-character parent-list bound"
        End 2
    End If
    For EndPosition = 1 To Len(ValueText) + 1
        Ch = Mid(ValueText, EndPosition, 1)
        If EndPosition <= Len(ValueText) AndAlso Ch <> "," AndAlso Ch <> ";" Then Continue For
        ItemText = UCase(Trim(Mid(ValueText, StartPosition, EndPosition - StartPosition)))
        If Len(ItemText) Then
            If Len(Result) Then Result += ";"
            Result += ItemText
        End If
        StartPosition = EndPosition + 1
    Next EndPosition
    Return Result
End Function

Function AncestorQualifiedName(ByVal SymbolId As LongInt, ByRef NameOut As String, _
    ByRef WorkLeft As LongInt, ByVal AllowGlobal As Integer = 0) As Integer

    Dim As LongInt OwnerId = SymbolId, Visits
    Dim As String PartText
    NameOut = ""
    Do While OwnerId > 0
        WorkLeft -= 1
        Visits += 1
        If OwnerId > UBound(ContractSymbols) OrElse Visits > UBound(ContractSymbols) OrElse _
           WorkLeft < 0 Then Return 0
        With ContractSymbols(OwnerId)
            Select Case .ClassId
            Case 8, FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT, FBLINT_SEMANTIC_SYMBOL_CLASS_CLASS
                ' Class 8 is the normalized schema namespace label. The
                ' unnamed global namespace is already projected to owner zero.
                PartText = .NameText
            Case FBLINT_SEMANTIC_SYMBOL_CLASS_PROC
                ' Local types belong to their written procedure. The compiler's
                ' generated main routine is not part of a source-qualified name.
                PartText = ""
                If .OriginText = "source" Then PartText = .NameText
            Case 15
                ' Lexical scopes establish lifetime, not a named qualification.
                PartText = ""
            Case Else
                Return 0
            End Select
            If Len(PartText) Then
                If Len(NameOut) Then NameOut = "." + NameOut
                NameOut = PartText + NameOut
            End If
            If Len(NameOut) > ANCESTOR_MAX_POLICY_CHARS Then Return 0
            OwnerId = .OwnerId
        End With
    Loop
    ' An API leaf can belong to the unnamed global namespace. Existing parent
    ' policies still require a named owner; only that explicit caller permits it.
    Return (Len(NameOut) > 0 OrElse AllowGlobal <> 0)
End Function

' -------------------------------------------------------------------------
' Validated single-inheritance graph
' -------------------------------------------------------------------------

Sub ContractCheckAncestorDepth(ByRef FilePath As String)
    Dim As LongInt SymbolId, CurrentId, ParentId, PendingCount, I, DeclarationIndex
    Dim As LongInt WorkLeft = ANCESTOR_MAX_NAME_WORK
    Dim As Integer ValidChain
    Dim As LongInt Depths(Any), Pending(Any)
    Dim As Integer States(Any), IgnoredParents(Any)
    Dim As String QualifiedName, MessageText
    Dim As String PolicyNames = ";" + Options.IgnoredParents + ";"

    If Options.MaxAncestors <= 0 Then Exit Sub
    If UBound(ContractSymbols) < 1 OrElse _
       UBound(ContractSymbols) > FBLINT_MAX_SEMANTIC_SYMBOL_TYPES Then Exit Sub
    ReDim Depths(0 To UBound(ContractSymbols)) As LongInt
    ReDim Pending(0 To UBound(ContractSymbols)) As LongInt
    ReDim States(0 To UBound(ContractSymbols)) As Integer
    ReDim IgnoredParents(0 To UBound(ContractSymbols)) As Integer

    If Len(Options.IgnoredParents) Then
        For SymbolId = 1 To UBound(ContractSymbols)
            If ContractSymbols(SymbolId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT AndAlso _
               ContractSymbols(SymbolId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_CLASS Then Continue For
            If AncestorQualifiedName(SymbolId, QualifiedName, WorkLeft) = 0 Then
                ContractFactsComplete = 0
                Exit Sub
            End If
            WorkLeft -= Len(PolicyNames) + Len(QualifiedName)
            If WorkLeft < 0 Then
                ContractFactsComplete = 0
                Exit Sub
            End If
            IgnoredParents(SymbolId) = (InStr(PolicyNames, ";" + QualifiedName + ";") > 0)
        Next SymbolId
    End If

    ' Single inheritance has at most one outgoing base edge. Iterative
    ' memoization visits each edge once, including shared bases. States are
    ' 0 unseen, 1 on this path, 2 complete, -1 invalid ancestry. Exclusions
    ' affect counting, never validation: an ignored root cannot hide a cycle.
    For SymbolId = 1 To UBound(ContractSymbols)
        If ContractSymbols(SymbolId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT AndAlso _
           ContractSymbols(SymbolId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_CLASS Then Continue For
        If States(SymbolId) <> 0 Then Continue For
        CurrentId = SymbolId
        PendingCount = 0
        ValidChain = -1
        Do While CurrentId > 0
            If CurrentId > UBound(ContractSymbols) Then
                ValidChain = 0
                Exit Do
            End If
            If States(CurrentId) = 2 Then Exit Do
            If States(CurrentId) <> 0 OrElse _
               (ContractSymbols(CurrentId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_STRUCT AndAlso _
                ContractSymbols(CurrentId).ClassId <> FBLINT_SEMANTIC_SYMBOL_CLASS_CLASS) OrElse _
               PendingCount > UBound(Pending) Then
                ValidChain = 0
                Exit Do
            End If
            States(CurrentId) = 1
            Pending(PendingCount) = CurrentId
            PendingCount += 1
            CurrentId = ContractSymbols(CurrentId).BaseTypeId
        Loop
        If ValidChain = 0 Then ContractFactsComplete = 0
        For I = PendingCount - 1 To 0 Step -1
            CurrentId = Pending(I)
            If ValidChain = 0 Then
                States(CurrentId) = -1
                Continue For
            End If
            ParentId = ContractSymbols(CurrentId).BaseTypeId
            If ParentId > 0 AndAlso IgnoredParents(ParentId) = 0 Then
                Depths(CurrentId) = Depths(ParentId)
                ' Ignoring a parent excludes that parent and everything above
                ' it. Its own count remains unchanged. Origin distinguishes
                ' intrinsic Object from an unrelated user type named Object.
                If ContractSymbols(ParentId).OriginText = "source" Then Depths(CurrentId) += 1
            End If
            States(CurrentId) = 2
        Next I
    Next SymbolId

    For SymbolId = 1 To UBound(ContractSymbols)
        If States(SymbolId) <> 2 OrElse Depths(SymbolId) <= Options.MaxAncestors OrElse _
           ContractSymbols(SymbolId).OriginText <> "source" Then Continue For
        MessageText = "type has " + LTrim(Str(Depths(SymbolId))) + _
            " source-defined ancestors, exceeding the configured limit of " + _
            LTrim(Str(Options.MaxAncestors)) + "; consider a shallower hierarchy or composition."
        DeclarationIndex = ContractSymbols(SymbolId).FirstDeclaration - 1
        If DeclarationIndex >= 0 AndAlso DeclarationIndex < ContractDeclarationCount Then
            ' The reader validated B's declaration span. Re-reading an ASCII
            ' name would discard wide input and compiler-expanded declarations.
            ContractReport FilePath, DeclarationIndex, "FBL-DESIGN-006", "design", MessageText
        Else
            MessageText += " No physical type-declaration site was exported for " + _
                ContractSymbols(SymbolId).NameText + "."
            ContractReportAt FilePath, FilePath, 0, -1, "FBL-DESIGN-006", "design", MessageText
        End If
    Next SymbolId
End Sub

#EndIf
' end of fb_linter_ancestor_rules.bi
