<div align="center">

<img src="assets/banner.svg" alt="just-claude-reminders — Apple Reminders, driven by Claude over MCP" width="100%">

<p>
  <a href="https://github.com/Phantazein-apps/just-claude-reminders/releases/latest"><img src="https://img.shields.io/github/v/release/Phantazein-apps/just-claude-reminders?style=flat-square&labelColor=000000&color=ff0018&label=release" alt="Latest release"></a>
  <img src="https://img.shields.io/badge/macOS-f4f2ee?style=flat-square&labelColor=000000&logo=apple&logoColor=white" alt="macOS">
  <img src="https://img.shields.io/badge/Claude-MCP-ff0018?style=flat-square&labelColor=000000" alt="Claude MCP">
  <img src="https://img.shields.io/badge/license-MIT-a8a5a0?style=flat-square&labelColor=000000" alt="MIT license">
</p>

**MCP server for Apple Reminders — read, create, update, complete, and delete reminders directly from Claude.**

<sub>Built with EventKit and the <a href="https://modelcontextprotocol.io">Model Context Protocol</a><br>Part of the <a href="https://phantazein.com">Phantazein</a> toolkit</sub>

</div>

---

## Features

- **List reminders** with filters by list, completion status, and text search
- **Create reminders** with title, notes, due date, alert time, priority, and flag
- **Update reminders** with partial field updates
- **Complete and delete** reminders
- **List all reminder lists**, including shared lists and lists inside groups
- **Pagination** for large reminder collections

## Requirements

- macOS 13 or later
- Node.js 18+
- Reminders access for your Claude app (granted on first use)

## How it works

The server talks to Reminders through EventKit, via a small native helper (`bin/reminders-helper`, a universal arm64/x86_64 binary built from `helper/main.swift`). EventKit sees every list, including shared lists and lists inside groups. The AppleScript/JXA interface leaves those lists out without any error.

Flags are the one exception: EventKit has no public flag property, so `flagged` is set through AppleScript, which can take a few seconds.

To rebuild the helper after changing `helper/main.swift` (requires Xcode Command Line Tools):

```bash
npm run build:helper
```

## Installation

### Desktop Extension (recommended)

Download the latest `.mcpb` file from [Releases](https://github.com/Phantazein-apps/just-claude-reminders/releases) and open it with Claude Desktop. The extension installs automatically.

### One-line installer

```bash
curl -fsSL https://raw.githubusercontent.com/Phantazein-apps/just-claude-reminders/master/install-just-claude-reminders | bash
```

### Claude Code

```bash
claude mcp add reminders -- npx -y reminders-mcp
```

### Claude Desktop (manual)

Add to your `claude_desktop_config.json`:

```json
{
  "mcpServers": {
    "reminders": {
      "command": "npx",
      "args": ["-y", "reminders-mcp"]
    }
  }
}
```

### Local Development

```bash
git clone https://github.com/Phantazein-apps/just-claude-reminders.git
cd just-claude-reminders
npm install
npm run build
claude mcp add reminders -- node /path/to/just-claude-reminders/dist/index.js
```

## Configuration

No API keys or tokens are required.

On first use, macOS asks whether your Claude app (or terminal) may access Reminders. If you declined, turn it on in **System Settings > Privacy & Security > Reminders**. Setting flags also needs **Privacy & Security > Automation > Reminders**.

## Tools

### Read Tools

| Tool | Description |
|------|-------------|
| `reminders_get_reminders` | List reminders with filters (list name or ID, completed, search) and pagination |
| `reminders_get_reminder` | Get a single reminder by ID |
| `reminders_get_lists` | List all reminder lists, including shared and grouped lists |

### Write Tools

| Tool | Description |
|------|-------------|
| `reminders_create_reminder` | Create a new reminder with title, notes, due date, alert, priority, flag |
| `reminders_update_reminder` | Update an existing reminder or move it to another list (partial updates supported) |
| `reminders_complete_reminder` | Mark a reminder as complete |
| `reminders_delete_reminder` | Permanently delete a reminder |

## Usage Examples

### Example 1: Create a reminder with a due date and alert

**User prompt:** "Remind me to renew my passport on June 1st at 9am"

**Tool called:** `reminders_create_reminder`
```json
{
  "title": "Renew passport",
  "dueDate": "2026-06-01",
  "remindMeDate": "2026-06-01T09:00:00"
}
```

### Example 2: List incomplete reminders in a specific list

**User prompt:** "What's left on my Groceries list?"

**Tool called:** `reminders_get_reminders`
```json
{
  "listName": "Groceries",
  "completed": false
}
```

**Response:** Returns all incomplete reminders in the Groceries list with titles, notes, due dates, and priority levels.

### Example 3: Complete a reminder

**User prompt:** "Mark the dentist appointment as done"

**Tool calls:**
1. `reminders_get_reminders` with `{ "search": "dentist" }` to find the reminder
2. `reminders_complete_reminder` with `{ "id": "..." }` to complete it

### Example 4: Search and update a reminder

**User prompt:** "Push the team lunch reminder to next Friday and add a note saying it's at the Italian place"

**Tool calls:**
1. `reminders_get_reminders` with `{ "search": "team lunch" }`
2. `reminders_update_reminder` with `{ "id": "...", "dueDate": "2026-04-17", "notes": "Italian place downtown" }`

## Troubleshooting

| Problem | Solution |
|---------|----------|
| "Permission denied" error | Go to **System Settings > Privacy & Security > Reminders** and enable access for your Claude app or terminal |
| Shared or grouped lists missing | Update to v1.2.0 or later, which reads lists through EventKit instead of JXA |
| Flag not applied | Enable **Privacy & Security > Automation > Reminders** for your Claude app |
| "Item not found" | The reminder may have been deleted or its ID changed. Search by name instead |
| Dates appear off by one day | Update to the latest version — this was fixed in v1.1.0 |
| Tool not showing in Claude | Restart Claude Desktop or run `claude mcp list` to verify the server is registered |

## Privacy Policy

This server runs entirely on your Mac. No data is sent to any external service. Reminder data stays in Apple Reminders and is accessed locally via EventKit.

Full privacy policy: [https://privacy.phantazein.com/just-claude-reminders](https://privacy.phantazein.com/just-claude-reminders)

## Support

- **Issues:** [GitHub Issues](https://github.com/Phantazein-apps/just-claude-reminders/issues)
- **Author:** [Phantazein Apps](https://github.com/Phantazein-apps)

## License

[MIT](LICENSE)

---

<div align="center">
<sub>Built by <a href="https://phantazein.com">Phantazein</a> · <a href="https://github.com/Phantazein-apps">more tools →</a></sub>
</div>
