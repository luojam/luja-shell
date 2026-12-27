# QML linting

Run `./scripts/qmllint` from the repository root to check all QML files.
The script exits silently on success. Any warning fails the check.

Quickshell’s type information is incomplete, so Qt’s `qmllint` flags some
valid QML. The [script](qmllint) patches a temporary copy of that information
for the linter. It leaves the installed files alone.

## Checking for upstream fixes

After updating Quickshell, run `./scripts/qmllint --unpatched` to see which
warnings you still get with the installed type information.

To disable just one workaround, run `./scripts/qmllint --without <name>`.
Use `./scripts/qmllint --help` to list the names. You can repeat `--without`
to test related workarounds together.

If lint passes without a workaround, check `/usr/lib/qt6/qml/Quickshell/`
to confirm the fix is in the installed version. The script comments point
to the relevant issues, pull requests and source files in
[Quickshell](https://github.com/quickshell-mirror/quickshell).

Once confirmed, remove the workaround and its entry in `FIXES`, then run
`./scripts/qmllint` again.
