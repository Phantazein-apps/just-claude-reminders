# just-claude-reminders

MCP server for Apple Reminders on macOS. Read, create, update, complete, and delete reminders directly from Claude.

Built with the same architecture as [just-claude-things](https://github.com/Phantazein-apps/just-claude-things).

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

### One-line installer (recommended)

The interactive installer checks prerequisites, clones the repo, builds, and auto-configures Claude Desktop and Claude Code:

```bash
curl -fsSL https://raw.githubusercontent.com/Phantazein-apps/just-claude-reminders/main/install-just-claude-reminders | bash
```

The installer will:
1. Verify macOS, Node.js 18+, and Apple Reminders
2. Clone this repo to `~/just-claude-reminders` (or your chosen directory)
3. Install dependencies and build
4. Auto-detect and configure Claude Desktop and Claude Code
5. Guide you through macOS Automation permissions

### Manual setup

#### Claude Code

```bash
claude mcp add reminders -- npx -y reminders-mcp
```

#### Claude Desktop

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

#### Local Development

```bash
git clone https://github.com/Phantazein-apps/just-claude-reminders.git
cd just-claude-reminders
npm install
npm run build
```

Then add to Claude Code:

```bash
claude mcp add reminders -- node /path/to/just-claude-reminders/dist/index.js
```

## Tools

### Read

| Tool | Description |
|------|-------------|
| `reminders_get_reminders` | List reminders with filters (list name or ID, completed, search) and pagination |
| `reminders_get_reminder` | Get a single reminder by ID |
| `reminders_get_lists` | List all reminder lists, including shared and grouped lists |

### Write

| Tool | Description |
|------|-------------|
| `reminders_create_reminder` | Create a new reminder with title, notes, due date, alert, priority, flag |
| `reminders_update_reminder` | Update an existing reminder or move it to another list (partial updates supported) |
| `reminders_complete_reminder` | Mark a reminder as complete |
| `reminders_delete_reminder` | Permanently delete a reminder |

## Examples

**Create a reminder with a due date and alert:**
> "Remind me to renew my passport on June 1st at 9am"

**List incomplete reminders in a specific list:**
> "What's on my Groceries list?"

**Complete a reminder:**
> "Mark the dentist appointment reminder as done"

## Permissions

On first use, macOS asks whether your Claude app (or terminal) may access Reminders. If you declined, turn it on in:

**System Settings → Privacy & Security → Reminders**

Setting flags also needs **Privacy & Security → Automation → Reminders**.

## License

MIT
