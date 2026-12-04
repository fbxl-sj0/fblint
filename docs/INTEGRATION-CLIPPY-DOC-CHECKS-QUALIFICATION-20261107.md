# Clippy Rustdoc-only checks: applicability review (2026-11-07)

Seven deferred Clippy entries are now recorded as not applicable to FreeBASIC source lint: "doc_broken_link", "doc_comment_double_space_linebreaks", "doc_lazy_continuation", "doc_markdown", "doc_nested_refdefs", "doc_overindented_list_items", and "doc_suspicious_footnotes".

The official Clippy descriptions define these checks over Rustdoc documentation comments, Rustdoc links, and CommonMark/GFM constructs rendered through Rustdoc. FreeBASIC has no language-defined Rustdoc comment syntax or compiler documentation renderer. FBLint does not treat arbitrary comments as Markdown documentation, so running these checks on arbitrary source comments would have no sound input scope. The disposition does not cover standalone Markdown files or project-specific documentation pipelines.

"doc_paragraphs_missing_punctuation" remains deferred because it is a configurable prose-style policy that could apply to explicitly modeled documentation text. The refreshed 3,105-entry inventory has zero unreviewed rows. The machine-readable receipt lists each upstream description, source URL, rationale, and inventory hash.