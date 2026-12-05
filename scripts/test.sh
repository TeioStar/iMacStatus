#!/bin/sh

set -eu

swift_bin="$(xcrun --find swift)"
swift_usr_dir="$(CDPATH= cd -- "$(dirname -- "$swift_bin")/.." && pwd)"
testing_macros="$swift_usr_dir/lib/swift/host/plugins/testing/libTestingMacros.dylib"

if [ ! -f "$testing_macros" ]; then
    echo "错误：当前 Swift 工具链缺少 TestingMacros 插件：$testing_macros" >&2
    exit 1
fi

exec "$swift_bin" test \
    -Xswiftc -load-plugin-library \
    -Xswiftc "$testing_macros" \
    "$@"
