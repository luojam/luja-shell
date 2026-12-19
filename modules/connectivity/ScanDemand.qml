import QtQml

QtObject {
    property QtObject owner: null
    readonly property bool requested: owner !== null

    component Request: QtObject {
        id: request

        required property ScanDemand demand
        required property bool active

        property ScanDemand held: null

        function update(target: ScanDemand): void {
            if (held?.owner === request)
                held.owner = null;
            held = target;
            if (held)
                held.owner = request;
        }

        onActiveChanged: update(active ? demand : null)
        onDemandChanged: if (active)
            update(demand)
        Component.onDestruction: update(null)
    }
}
