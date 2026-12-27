# AGENTS.md

## Coding conventions

- Follow the [Qt QML Coding Conventions](https://doc.qt.io/qt-6/qml-codingconventions.html).
- Follow the [Quickshell Usage Guide](https://quickshell.org/docs/v0.3.2/guide/) for Quickshell-specific practices.
- Keep property declarations easy to scan. Extract multi-statement JavaScript bindings into descriptively named functions. Keep simple expressions and short UI conditionals inline.

## Format and lint

Format and lint your changes by running these commands from the repository root:

```sh
find . -type f -name '*.qml' -exec /usr/lib/qt6/bin/qmlformat -i {} +
./scripts/qmllint
```
