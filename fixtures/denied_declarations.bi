'' Project: fb-linter denied declaration tests
'' File: denied_declarations.bi
'' Purpose: Supply real included declaration kinds and canonical reopenings.
'' Responsibilities: Exact header sites, aliases and native field access.
'' This file intentionally does NOT invent declarations from their spelling.

namespace HeaderNames.foo ' EXPECT-NAME: foo,1
end namespace
namespace HeaderNames.foo
end namespace

namespace AliasNames
    type foo as long ' EXPECT-NAME: foo,1
end namespace

namespace TypeNames
    type foo ' EXPECT-NAME: foo,1
        baz as long ' EXPECT-NAME: baz,1
    end type
end namespace

namespace ConstantNames
    const foo as long = 31 ' EXPECT-NAME: foo,1
end namespace

namespace EnumNames
    enum foo explicit ' EXPECT-NAME: foo,1
        baz = 1, ' EXPECT-NAME: baz,1
        readableValue = 2,
        quux = 3 ' EXPECT-NAME: quux,1
    end enum
end namespace

'' end of denied_declarations.bi
