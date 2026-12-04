'' Project: fb-linter namespace naming tests
'' File: namespace_inception.bi
'' Purpose: Exercise real included namespace ownership and reopening.
'' Responsibilities: Physical positive sites and unchanged native access.
'' This file intentionally does NOT implement namespace parsing.

namespace Included.Included ' EXPECT-NS: Included,2
    const Answer as long = 17
end namespace

namespace Included.Included
    const AnotherAnswer as long = 19
end namespace

'' end of namespace_inception.bi
