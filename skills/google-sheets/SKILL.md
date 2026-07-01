# Google Sheets Skill

## Overview
Read and write Google Sheets via the `gog sheets` CLI (already authenticated as `lyth@uplinkads.com`).
No additional credentials needed — `gog` OAuth covers this.

## Core Commands

### Read a range
```bash
gog sheets get <SHEET_ID> "<Tab>!<Range>" -a lyth@uplinkads.com --plain
# Example: gog sheets get $SHEET_ID "Master Prospects!A1:Z1" -a lyth@uplinkads.com --plain
```

### Update a single cell or range
```bash
gog sheets update <SHEET_ID> "<Tab>!<Cell>" "<value>" -a lyth@uplinkads.com
# Never overwrites blindly — always read the row first to confirm target
```

### Append a new row
```bash
gog sheets append <SHEET_ID> "<Tab>!A:Z" "col1" "col2" "col3" -a lyth@uplinkads.com
```

### Clear a range
```bash
gog sheets clear <SHEET_ID> "<Tab>!<Range>" -a lyth@uplinkads.com
```

## Safety Rules
1. **Always read before writing.** Pull the row first to confirm you're targeting the right record.
2. **Never clear a range without dry-run confirmation** unless the user explicitly approves.
3. **Log every write** to `data/execution_log.jsonl` with: timestamp, sheet_id, tab, cell_range, old_value, new_value.
4. **Never mix client data.** Use per-client sheet IDs from `clients/<name>/sheets.json`.
5. **Use column headers as anchors**, not positional indexes — column positions can shift.

## Finding the Right Row
To update a specific prospect row:
1. Read the full column that contains the unique identifier (email or business name).
2. Find the row number where the value matches.
3. Update `<Tab>!<ColumnLetter><RowNumber>`.

```bash
# Example: find row for "info@awge.com" in column F
gog sheets get $SHEET_ID "Outreach Sent!F:F" -a lyth@uplinkads.com --plain | grep -n "info@awge.com"
# Returns line number → that's the row
```

## Standard Status Values
Use consistent values across all sheets:

| Field | Values |
|-------|--------|
| Outreach Status | `not_contacted`, `contacted`, `bounced`, `replied_positive`, `replied_negative`, `do_not_contact` |
| Campaign Status | `active`, `paused`, `completed`, `draft` |
| Prospect Score | 0–100 integer |

## Client Sheet Registry
Per-client sheet IDs live in `clients/<name>/sheets.json`. Never hardcode sheet IDs in scripts.

```json
// clients/uplink/sheets.json
{
  "prospect_tracker": "1mH-N9DAYi54aa0fMf624L2NMPtYSPvJesgM2yFP8XIs",
  "a_list_outreach":  "<sheet_id>",
  "account": "lyth@uplinkads.com"
}
```

## Logging Template
Every write must produce an execution_log entry:
```json
{
  "timestamp": "ISO-8601",
  "action": "sheets_write",
  "client": "<client_name>",
  "sheet_id": "<id>",
  "tab": "<tab_name>",
  "range": "A12",
  "field": "outreach_status",
  "old_value": "contacted",
  "new_value": "bounced",
  "reason": "mailer-daemon bounce confirmed 2026-06-02",
  "result": "success"
}
```
