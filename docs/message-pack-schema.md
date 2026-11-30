# Signal Drift message pack format

This documents the built-in `data/messages.json` structure as a starting point for the user-authored packs proposed in [issue #14](https://github.com/aksharghatole/signal-drift/issues/14). The game does not currently import custom packs; this document describes the data format only.

## Top-level object

A pack is a UTF-8 JSON object with:

- `version`: integer schema version. The built-in pack currently uses `1`.
- `messages`: non-empty ordered array of message objects.

## Message fields

| Field | Type | Meaning |
|---|---|---|
| `id` | string | Stable, unique identifier used to track decoding (for example, `msg_001`). |
| `band` | string | Band identifier such as `band_a`. Bands unlock in order of their first appearance in the array. |
| `title` | string | Short title shown with the decoded message. |
| `target_freq` | number | Target frequency from 0 to 100. |
| `target_amp` | number | Target amplitude from 0 to 100. |
| `tolerance` | number | Allowed distance from the target on both tuning axes; must be non-negative. |
| `body` | string | Message text. Newlines are allowed. |

Keep IDs unique within the pack, keep the tuning values within the dial range, and put each band’s messages together: a later band becomes available only after every message in the earlier band has been decoded.

## Minimal example

```json
{
  "version": 1,
  "messages": [
    {
      "id": "msg_001",
      "band": "band_a",
      "title": "First Contact",
      "target_freq": 34,
      "target_amp": 61,
      "tolerance": 6,
      "body": "…if anyone is out there, we made it to the ridge.\nThe beacon is holding."
    }
  ]
}
```

Use `data/messages.json` as the canonical example. Do not include player progress or decoded-message state in a pack; that state is stored separately in the local save file.
