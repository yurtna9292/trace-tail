# trace-tail

Trace Tail pretty-prints newline-delimited JSON traces without requiring `jq`. It is intended for local agent runs and hook scripts where a small, dependency-free viewer is preferable to a full log pipeline.

```sh
bin/trace-tail --file traces/agent.jsonl
```

Sample input:

```json
{"ts":"2026-02-14T09:12:03Z","level":"info","event":"plan","message":"loaded 3 tools","tokens":184}
```

Sample output:

```json
{
  "ts": "2026-02-14T09:12:03Z",
  "level": "info",
  "event": "plan",
  "message": "loaded 3 tools",
  "tokens": 184
}
```

## How it works

`bin/trace-tail` reads one JSON value per physical line. The parser in `lib/jsonl.sh` extracts scalar fields with bash regular expressions and pretty-prints objects without invoking `jq` or a network installer. Blank lines are ignored. A line longer than `max_line_chars` is truncated with a diagnostic on standard error.

The renderer in `lib/render.sh` has three modes: pretty (default), compact, and summary. Summary mode projects configured scalar keys in the order given and is useful when the trace is too wide for a terminal. Missing keys are omitted rather than rendered as empty values. The renderer preserves string escapes and does not rewrite values.

## Options

| Flag | Meaning |
| --- | --- |
| `--file PATH` | Read PATH instead of standard input. |
| `--config PATH` | Load a JSON configuration file. |
| `--compact` | Echo each trace line without indentation. |
| `--summary` | Print selected fields only. |
| `--follow` | Follow a growing file, starting at the beginning. |
| `--help` | Print usage and exit. |
| `--version` | Print the version and exit. |

Configuration is a small JSON object. The checked-in default is `config/trace-tail.json`:

```json
{
  "summary_keys": "ts level event message",
  "max_line_chars": 4096
}
```

`summary_keys` is a space-separated projection list. Unknown keys are skipped rather than treated as errors, which keeps heterogeneous traces readable.

## Output modes

Pretty mode is the default and is suitable for inspection. Compact mode is the original line. Summary mode emits one line per record:

```sh
bin/trace-tail --summary --file traces/agent.jsonl
```

```text
ts=2026-02-14T09:12:03Z level=info event=plan message=loaded 3 tools
```

The tool never invents fields and never changes the order of projected keys.

## Development and tests

The test suite is a shell script:

```sh
tests/run.sh
```

It checks syntax with `bash -n`, validates the JSON configuration with Python's standard library, exercises pretty, compact, and summary modes, and verifies that blank lines are ignored. ShellCheck is run when available, but it is not required for local use.

## Limitations and license

Trace Tail expects one complete JSON value per line. Multi-line JSON documents are not reassembled. The field extractor is a viewer aid, not a validating parser; malformed records are passed through or reported according to mode. Files are opened read-only. Released under the MIT license; see `LICENSE`.
