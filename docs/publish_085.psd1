# Project: fb-linter release publication
# File: publish_085.psd1
# Purpose: Pin independent physical-line budgets and full Unicode width proof.
# Responsibilities: Exact products, qualified regressions and installed smoke.
# This file intentionally does NOT rebuild FBC or broaden display defaults.
@{
    Ruleset='2026.10.085'
    LinterSHA256='7B5D47613452AC13BC50F769AD3981E0A4DC9DC59B5C4AA2EA2D966892920ADB'
    PreviousSHA256='082EA3FBC80F201505DD55F1CB057F898A31711059D8D6567C21FCDE13E01556'
    CompilerSHA256='D9F46B2CB3138DC2956F5C4BCCEAC483512BED145C78A830B95E19B614C4125E'
    PreviousReceipt='docs\UPSTREAM-AUDIT-084-INSTALL.json'
    Receipt='docs\UPSTREAM-AUDIT-085-INSTALL.json'
    CompiledInputs=111
    CatalogRules=565
    AggregateSuiteCount=83
    AffectedSuites=@('source_line_length','source_indentation','source_budgets','source_endings','uniform_endings','source_whitespace',
        'recurring_rules','string_literal_rules','decoded_suppressions','semantic_status','product_cli',
        'fix_rules','footer_rules','source_unicode_rules','bidi_rules','semantic_schema27','semantic_metadata','parameter_modes')
    FocusedEvidence=@(
        @{Suite='source_line_length';Pattern='policy passed: 192 cases; 6 native encoding frontends'},
        @{Suite='source_indentation';Pattern='policy passed: 114 cases; 6 native encoding frontends'},
        @{Suite='source_budgets';Pattern='policy passed: 123 cases; 6 native encoding frontends'},
        @{Suite='source_whitespace';Pattern='policy passed: 108 cases; 5 native value executions'},
        @{Suite='uniform_endings';Pattern='policy passed: 166 cases'},
        @{Suite='source_endings';Pattern='policy passed: 125 cases'}
    )
    WidthProof='source-width-proof-085.json'
    NativeControls=6
    LintReport='source-bounded-lint-085.jsonl'
    LintFiles=4
    ReviewedWarnings=35
    LintReview='Nineteen existing main/SDK warnings cover include cycles, dispatcher length/complexity, intentional newline Print, bounded allocated Mid overwrite, and nine preexisting long summary strings now reported individually rather than one file aggregate. Thirteen advice warnings in the new focused module cover nine paired initialized fact cursors, bounded dispatch complexity, a fixed nonempty static-table bounds lookup, a CLngInt-promoted regex cost with independently capped pattern length, and an intentional neutral native-whitespace CASE. The generated immutable-by-convention table has one shared-state boundary warning. The Unicode option reader has two advice warnings: paired pointer/count initialization and pointer indexing within Shell32-owned NUL-terminated argv. Argc, UTF-16 length, native command-line limits and surrogate reads are explicitly bounded; LocalFree releases the allocation on every path. All are reviewed, unsuppressed advice; zero errors. Runtime checks, complete source validation and bounded deferred sites remain enabled.'
    BuildLog='linter-build-085.log'
    GccWarnings=11
    GccWarningReview='Eleven existing initialized locals, outputs and generated loop temporaries remain in CollectPath, PreserveBooleanReplayEncoding, included-suppression and formal-span readers. New line-budget and width helpers emit no GCC warning. Width arithmetic is 64-bit, arrays and regex work are bounded, runtime checks are enabled and no warning is disabled.'
    Inventory='docs\inventory-candidate-085.csv'
    InventoryCounts=@{mapped=150;partial=375;deferred=447;'not applicable'=2130}
    NewlyCompletedEntries=@('Pylint|C0301','Ruff|E501','Ruff|W505')
    SupportPaths=@('README.md','generate_rule_catalog.ps1','generate_upstream_rule_inventory.ps1','test_all.ps1',
        'test_source_line_length.ps1','docs\RULES.md','docs\SOURCE-LINE-LENGTH-CHECKS.md',
        'docs\prepare_inventory_085.ps1','docs\publish_verified_linter.ps1','docs\publish_085.psd1',
        'docs\prove_source_width_085.ps1','source-width-proof-085.json','tools\source_width_oracle.rs',
        'tools\generate_source_width.ps1','docs\UNICODE-WIDTH-LICENSE-MIT.txt')
    Smoke=@(
        @{Name='characters-utf16le';SourceText="' abcdefghijkl`r`n";Encoding='utf16le';Rule='FBL002';Sites=1;Line=1;Column=1;HonorSuppressions=$true;Arguments=@('--max-line-length','12')},
        @{Name='display-utf32be';SourceText="' abcdefghijkl`n";Encoding='utf32be';Rule='FBL-FMT-011';Sites=1;Line=1;Column=13;HonorSuppressions=$true;Arguments=@('--max-display-line-length','12')},
        @{Name='docs-utf16be';SourceText="' abcdefghijkl`n";Encoding='utf16be';Rule='FBL-FMT-012';Sites=1;Line=1;Column=11;HonorSuppressions=$true;Arguments=@('--max-doc-line-length','10')},
        @{Name='inline-code-not-doc-utf32le';SourceText="Print 1 ' abcdefghijkl`n";Encoding='utf32le';Rule='FBL-FMT-012';Sites=0;HonorSuppressions=$true;Arguments=@('--max-doc-line-length','10')},
        @{Name='suppressed-utf16be';SourceText="' FB-LINTER: DISABLE-NEXT-LINE FBL002`n' abcdefghijkl`n";Encoding='utf16be';Rule='FBL002';Sites=0;HonorSuppressions=$true;Arguments=@('--max-line-length','12')},
        @{Name='unicode-regex-utf16be';SourceText="Print `"亜亜亜亜亜亜亜亜`"`n";Encoding='utf16be';Rule='FBL002';Sites=0;HonorSuppressions=$true;Arguments=@('--max-line-length','12','--ignore-pattern-in-long-lines','亜')}
    )
    NextImplementation='Native uppercase numeric suffix scope, then another least-complex backlog rescan; keep property callability partial until compiler-owned lookup receipts exist'
}
# end of publish_085.psd1
