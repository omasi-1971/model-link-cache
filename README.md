# model-link-cache

model-link-cache links model directories from wherever you keep them into one
stable cache path, so training scripts and notebooks stop hardcoding absolute
locations. Every link is checked first: a missing source is reported, a stale
link is replaced, and a real directory sitting at the cache path is left alone.

## Quick start

```sh
git clone https://github.com/omasi-1971/model-link-cache.git
cd model-link-cache
./bin/model-link --verbose
```

The first run creates the cache root and links each configured model:

```
cache root: /home/ana/.cache/model-link
linked llama-3-8b -> /home/ana/models/llama-3-8b
linked mistral-7b -> /home/ana/models/mistral-7b
warn: whisper-small source is not a directory: /srv/models/whisper-small (optional model, skipped)
all models ok
```

## Flags

| Flag | Argument | Default | Purpose |
| --- | --- | --- | --- |
| `--config` | path | `config/model-link.toml` | TOML file listing models |
| `--check` | none | off | Verify links, change nothing |
| `--list` | none | off | Print name and source per line |
| `--dry-run` | none | off | Show planned links only |
| `--verbose` | none | off | Echo each action |
| `--help` | none | off | Print usage text |

## Config file

`cache_root` is required. Each `[models.<name>]` table needs a `source`, and
`required = true` turns a missing source into a hard error instead of a warning.

```toml
cache_root = "~/.cache/model-link"

[models.llama-3-8b]
source = "~/models/llama-3-8b"
required = true
```

`~` is expanded against `$HOME`. Nothing is downloaded: the source directory
has to exist before the tool runs.

## Exit codes

| Code | Meaning |
| --- | --- |
| 0 | Every model linked or verified |
| 1 | At least one source or link failed a check |
| 64 | Unknown command line option |
| 78 | Config file missing or unreadable |

## Tests

```sh
./tests/run-tests.sh
```

The suite builds a throwaway cache under `mktemp -d`, exercises link, check and
conflict handling, then removes it on exit.
