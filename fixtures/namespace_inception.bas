'' Project: fb-linter namespace naming tests
'' File: namespace_inception.bas
'' Purpose: Separate immediate-parent repetition from other name similarities.
'' Responsibilities: Canonical groups, physical anchors and deliberate controls.
'' This file intentionally does NOT alter or flatten namespace APIs.

#include once "namespace_inception.bi"

namespace Echo.Echo ' EXPECT-NS: Echo,2
end namespace
namespace Echo.Echo
end namespace

namespace Nested
    namespace Nested ' EXPECT-NS: Nested,1
        namespace Nested ' EXPECT-NS: Nested,1
        end namespace
    end namespace
end namespace

namespace First.Second.First
end namespace
namespace Foo.Foobar
end namespace
namespace Foobar.Foo
end namespace

namespace MixedCase
    namespace mixedcase ' EXPECT-NS: mixedcase,1
    end namespace
end namespace

namespace Aliased alias "OuterABI"
    namespace Aliased alias "InnerABI" ' EXPECT-NS: Aliased,1
    end namespace
end namespace

namespace TypeOnly
    type TypeOnly.TypeOnly
        Value as long
    end type
end namespace
namespace FunctionOnly
    function FunctionOnlyRoutine() as long
        return 3
    end function
end namespace
namespace
    namespace AnonymousChild
    end namespace
end namespace

#define EXPANDED_NAMES Generated.Generated
namespace EXPANDED_NAMES
end namespace
#define WHOLE_NAMESPACE namespace FullyGenerated.FullyGenerated : end namespace
WHOLE_NAMESPACE

#if 0
namespace Inactive.Inactive
end namespace
#endif

namespace Suppressed
    namespace Suppressed ' fblint:disable-line FBL-NAME-009; EXPECT-NS-SUPPRESSED: Suppressed,1
    end namespace
end namespace

const EmojiPrefix = "😁": namespace UnicodeSite.UnicodeSite ' EXPECT-NS: UnicodeSite,2
end namespace

print Included.Included.Answer

'' end of namespace_inception.bas
