# Task runner for annatarr-indexers (evaluate, test, build, and sign Pkl indexer catalogs)

set shell := ["bash", "-euo", "pipefail", "-c"]

default:
    @just --list

# Evaluate catalog.pkl to JSON
eval:
    pkl eval -f json catalog.pkl

# Run Pkl catalog tests
test:
    pkl test tests/catalog.pkl

# Build a Zstd-compressed CBOR bundle using annatarr-registry from the annatar checkout
build output="dist/catalog.cbor.zst" catalog="catalog.pkl":
    mkdir -p "$(dirname {{quote(output)}})"
    pkl eval -f json {{quote(catalog)}} | cargo run --manifest-path "${ANNATARR_ROOT:-../annatar}/Cargo.toml" --quiet --locked -p annatarr-registry --bin indexer-catalog -- embed {{quote(output)}}

# Sign an indexer catalog and print only its public verification key
sign seed output="dist/catalog.indexers.signed" catalog="catalog.pkl":
    mkdir -p "$(dirname {{quote(output)}})"
    pkl eval -f json {{quote(catalog)}} | cargo run --manifest-path "${ANNATARR_ROOT:-../annatar}/Cargo.toml" --quiet --locked -p annatarr-registry --bin indexer-catalog -- sign {{quote(output)}} {{quote(seed)}}
