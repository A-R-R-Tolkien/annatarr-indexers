# annatarr-indexers

Pkl-authored indexer preset definitions for [Annatarr](https://github.com/A-R-R-Tolkien/Annatarr).
Annatarr embeds a snapshot of this catalog and verifies signed updates published
from the `indexer-updates` branch of this repository, following the same pattern
as `annatarr-plugins`.

Credentials, plugin bindings, and individual connection settings belong in the
Annatarr web UI or `config.toml`—never in this repository.

## Repository layout

```text
annatarr-indexers/
├── schemas/
│   └── Indexer.pkl        # Schema constraints for all indexer presets
├── templates/
│   ├── Newznab.pkl        # Base template for Newznab providers
│   └── Torznab.pkl        # Base template for Torznab providers
├── providers/
│   └── NZBGeek.pkl        # Provider definitions amending a template
├── tests/
│   └── catalog.pkl        # Pkl unit tests for the catalog
├── catalog.pkl            # Root catalog published to indexer-updates
├── justfile               # Local eval, test, build, and sign recipes
└── .github/workflows/
    └── publish.yml        # CI validation and signed publication
```

## Add a provider

Create a module such as `providers/Example.pkl` that amends one of the two
templates. Use the complete HTTPS API endpoint without credentials, a query
string, or a fragment.

```pkl
amends "../templates/Newznab.pkl"

id = "example"
name = "Example"
endpoint = "https://example.org/api"
poll_interval_secs = 1800
version = "1.0.0"
```

IDs start with a lowercase ASCII letter or digit and may contain lowercase
letters, digits, and hyphens. Keep them stable and unique, including across
bundles. The names `rss`, `sabnzbd`, and `qbittorrent` are reserved IDs.
Increment `version` when changing a definition, and increment `revision` in
`catalog.pkl` for each published release. A `null` endpoint requires the user
to supply a URL.

Add the import and entry to [catalog.pkl](catalog.pkl).

## Test and evaluate locally

Pkl 0.32.1 is used in CI. Run the Pkl tests and inspect evaluated JSON:

```sh
just test
just eval
```

To build the embedded CBOR+Zstd bundle against a sibling `annatar` checkout:

```sh
just build
# Or specify another checkout path:
ANNATARR_ROOT=/path/to/annatar just build
```

## Sign a release

The publisher encodes evaluated Pkl JSON as CBOR, compresses it with Zstd,
and signs the indexer catalog format prefix and compressed bytes with Ed25519.
Plugin and indexer catalogs use distinct prefixes. Both compressed and decoded
catalogs are limited to 4 MiB.

Create a private seed file containing 32 random bytes written as 64
hexadecimal characters and keep it outside every repository:

```sh
(umask 077; set -C; openssl rand -hex 32 > "$HOME/indexers.ed25519-seed")
```

Increment `revision` in `catalog.pkl`, then sign and capture the printed public
key:

```sh
just sign "$HOME/indexers.ed25519-seed" > indexers.pub
```

## Automated publishing

The workflow in [.github/workflows/publish.yml](.github/workflows/publish.yml)
validates `catalog.pkl` with Pkl tests and the Rust `indexer-catalog` schema
checker on pull requests and pushes. On pushes to the default branch, it signs
`catalog.indexers.signed` using the `indexer-signing` environment and pushes it
to the `indexer-updates` branch.

Configure in GitHub repository/environment settings (`indexer-signing`):

- Secret `ANNATARR_INDEXER_SIGNING_KEY`: 64-hex-character Ed25519 seed.
- Variable `ANNATARR_INDEXER_PUBLIC_KEY`: expected 64-hex-character public key
  (when set, CI asserts the derived key matches).

## Consuming updates in Annatarr

Annatarr embeds `config/indexer-source.toml`, which points at
`A-R-R-Tolkien/annatarr-indexers` branch `indexer-updates`. Pin the publisher's
public key in `config/indexer-source.toml` or set `ANNATARR_INDEXER_PUBLIC_KEY`:

```sh
annatarr indexers update
# Or override the source configuration (e.g. a local dist/ directory):
annatarr indexers update --source config/indexer-source.local.toml
```

For private repositories, set `ANNATARR_INDEXER_READ_TOKEN` with read-only
Contents permission. You can also configure a direct HTTPS catalog URL under
`[definitions]` in `config.toml`:

```toml
[definitions]
dir = "./data/indexers"
source = "https://example.org/catalog.indexers.signed"
pinned_key_file = "/etc/annatarr/indexers.pub"
auto_update = false
```
