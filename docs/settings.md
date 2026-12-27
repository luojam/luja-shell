# Shell Settings

Example `settings.json`:

```json
{
  "barStyle": "pill",
  "outputPriority": ["HDMI-A-1", "eDP-1", "DP-3"]
}
```

- `barStyle`: `"notch"` (default) or `"pill"`.
- `outputPriority`: (default `[]`). Run `hyprctl monitors` to find output names. The bar and notifications use the first connected output in the list. If none match, they use the first screen Quickshell reports.
