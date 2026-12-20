import QtQml
import Quickshell
import "../../../helpers"

QtObject {
    property string query: ""
    readonly property var results: {
        const term = query.trim().toLowerCase();
        return DesktopEntries.applications.values.map(entry => {
            const name = entry.name.toLowerCase();
            let rank = -1;
            if (!term || name === term)
                rank = 0;
            else if (name.startsWith(term))
                rank = 1;
            else if (name.includes(term))
                rank = 2;
            else if ((entry.genericName || "").toLowerCase().includes(term) || (entry.keywords || []).some(keyword => keyword.toLowerCase().includes(term)))
                rank = 3;
            return {
                entry: entry,
                rank: rank
            };
        }).filter(match => match.rank >= 0).sort((a, b) => a.rank - b.rank || a.entry.name.localeCompare(b.entry.name)).map(match => match.entry);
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
