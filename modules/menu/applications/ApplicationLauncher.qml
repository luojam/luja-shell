import QtQml
import Quickshell
import qs.helpers

QtObject {
    property string query: ""
    readonly property var results: searchApplications(query)

    function searchApplications(text: string): var {
        const term = text.trim().toLowerCase();
        const matches = [];
        for (const entry of DesktopEntries.applications.values) {
            const rank = matchRank(entry, term);
            if (rank >= 0)
                matches.push({
                    entry: entry,
                    rank: rank
                });
        }
        matches.sort((a, b) => a.rank - b.rank || a.entry.name.localeCompare(b.entry.name));
        return matches.map(match => match.entry);
    }

    function matchRank(entry: DesktopEntry, term: string): int {
        const name = entry.name.toLowerCase();
        if (!term || name === term)
            return 0;
        if (name.startsWith(term))
            return 1;
        if (name.includes(term))
            return 2;
        if ((entry.genericName || "").toLowerCase().includes(term))
            return 3;
        if ((entry.keywords || []).some(keyword => keyword.toLowerCase().includes(term)))
            return 3;
        return -1;
    }

    function launch(entry: DesktopEntry): void {
        if (entry.runInTerminal) {
            Ghostty.launch(entry.command, {
                workingDirectory: entry.workingDirectory
            });
        } else {
            entry.execute();
        }
    }
}
