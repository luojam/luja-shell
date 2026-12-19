import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root

    required property bool active
    readonly property var entries: request.entries
    readonly property bool loading: active && (request.reloadPending || request.running)
    readonly property string errorMessage: request.errorMessage
    readonly property string currentEntryId: (lookup.item as CurrentLookup)?.entryId ?? ""

    signal copied

    onActiveChanged: {
        if (active) {
            request.reload();
        } else {
            lookup.active = false;
            request.entries = [];
        }
    }

    function copy(entry: var): void {
        request.perform("copy", entry);
    }

    function togglePin(entry: var): void {
        request.perform("pin", entry);
    }

    function remove(entry: var): void {
        if (!entry?.pinned)
            request.perform("delete", entry);
    }

    function clear(): void {
        request.perform("clear", null);
    }

    component HistoryProcess: Process {
        readonly property string helper: Quickshell.shellPath("modules/menu/pages/clipboard/clipboard.sh")
        readonly property string output: collector.text

        stdout: StdioCollector {
            id: collector
            waitForEnd: true
        }
        stderr: StdioCollector {}
    }

    component Preview: HistoryProcess {
        required property string entryId
        property string source: ""
        property bool failed: false

        command: ["bash", helper, "image", entryId]
        running: true
        onExited: (exitCode, exitStatus) => {
            failed = exitCode !== 0 || exitStatus !== 0 || !output;
            if (!failed)
                source = "data:application/octet-stream;base64," + output;
        }
    }

    HistoryProcess {
        id: request

        property var entries: []
        property string action: ""
        property string errorMessage: ""
        property bool reloadPending: false

        function reload(): void {
            errorMessage = "";
            reloadPending = true;
            Qt.callLater(load);
        }

        function load(): void {
            if (!root.active || !reloadPending || running)
                return;

            reloadPending = false;
            action = "list";
            exec(["bash", helper, action]);
        }

        function perform(name: string, entry: var): void {
            if (!root.active || root.loading || errorMessage || (name !== "clear" && !entry))
                return;

            lookup.active = false;
            action = name;
            exec(["bash", helper, action, entry?.id ?? ""]);
        }

        function parseEntries(text: string): var {
            return text.split("\n").filter(line => line.indexOf("\t") > 0).map(line => {
                const separator = line.indexOf("\t");
                const id = line.slice(0, separator);
                const preview = line.slice(separator + 1);
                const image = /^\[\[ binary data (.+) (png|jpeg|gif|bmp|tiff|webp) (\d+)x(\d+) \]\]$/.exec(preview);
                return {
                    id: id,
                    preview: preview,
                    image: image ? {
                        size: image[1],
                        format: image[2],
                        width: image[3],
                        height: image[4]
                    } : null,
                    pinned: id.startsWith("pin:")
                };
            });
        }

        onExited: (exitCode, exitStatus) => {
            if (!root.active)
                return;
            if (reloadPending) {
                Qt.callLater(load);
                return;
            }
            if (exitCode !== 0 || exitStatus !== 0) {
                errorMessage = action === "list" ? "Could not load clipboard history" : "Clipboard action failed";
                return;
            }

            if (action === "list") {
                entries = parseEntries(output);
                lookup.active = entries.length > 0;
            } else if (action === "copy") {
                root.copied();
            } else {
                reload();
            }
        }
    }

    LazyLoader {
        id: lookup

        CurrentLookup {
            snapshot: request.output
        }
    }

    component CurrentLookup: HistoryProcess {
        required property string snapshot
        property string entryId: ""

        command: ["bash", helper, "current"]
        stdinEnabled: true
        running: true
        onStarted: {
            write(snapshot);
            stdinEnabled = false;
        }
        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0 && exitStatus === 0)
                entryId = output.trim();
        }
    }
}
