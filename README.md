# Engine Library for Blood

Read and maintain standalone Engine DJ SQLite collections. This library ports the collection storage contract from the MIT-licensed Engine CLI Rust library and uses the canonical Engine 3.0.2 schema shipped with Go Engine CLI v2.12.2. The Go CLI uses djtools v0.4.0 for interchange and native performance data, and its own database services for collection edits, snapshots, and origin-aware playlist membership.

## Requirements

Use Blood 0.0.25, SQLite CLI 3.53.4 or a compatible build exposing `-noinit`, `-ifexists`, `-nofollow` and `-safe`, and the POSIX `link` utility. For metadata refresh, supply FFprobe in `audio_metadata.Tools`. The verified environment is macOS arm64. Set `sqlite` explicitly if the system version lacks these flags. SQLite receives input over a pipe with startup files disabled. Connections are per operation with a five-second busy timeout.

## Installation

Add the following dependency and grants to the consumer's `package.blood`. The example uses the verified immutable implementation commit. If the consumer already depends on `audio_metadata` directly, root the audio grants there instead.

```blood
Package {
    name: "collection_consumer"
    toolchain: "0.0.25"
    caps: [.Fs, .Process, .Random, .Env, .Clock]
    deps: [
        Dep { name: "engine_library", source: .Git {
            url: "https://github.com/alexgorbatchev/engine-library-blood.git",
            rev: "7768d42968abb3131661845c77e025e2c3f51c91",
        }, caps: [.Fs, .Process, .Random, .Env, .Clock] },
    ]
    grants: [
        Grant { via: ["engine_library", "audio_metadata"], caps: [.Process, .Fs, .Env, .Clock, .Random] },
        Grant { via: ["engine_library", "audio_metadata", "cli_deps"], caps: [.Fs, .Env, .Process] },
        Grant { via: ["engine_library", "audio_metadata", "shazam"], caps: [.Process, .Fs, .Env, .Clock, .Random] },
        Grant { via: ["engine_library", "audio_metadata", "chromaprint", "audio"], caps: [.Fs] },
    ]
}
```

Run `blood pkg lock`, `blood --frozen pkg fetch`, and `blood --frozen test --engine native`. Tests need a filesystem and process provider such as `provide { std.sys.Host }`.

```blood
let db = engine_library.open("Engine Library/Database2/m.db", false)?
let root_playlists = engine_library.playlists(db, 0)?
let tracks = engine_library.tracks_json(db)?
```

## Operations

| API | Behavior |
| --- | --- |
| `open`, `open_database`, `create` | Validate and open existing collection or side databases without migrating them. Explicit creation initializes native 3.0.2 tables, indexes, triggers, views and a fresh database UUID. |
| `tracks_json`, `track_json`, `insert_track` | Read native columns and nulls, or allocate a track and its local origin and performance row. Track lookup returns an array of zero or one row. |
| `playlists`, `memberships` | Read saved linked order. Disconnected heads are traversed by ID and cycles return an error. Membership keeps unresolved origins and reports the corresponding local ID when present. |
| `create_playlist`, `reorder_playlists`, `reorder_memberships`, `add_membership`, `remove_membership` | Atomically update links. Reorders require an exact permutation of native IDs. Add resolves local track IDs to persistent origin identity. Remove takes a membership entity ID. |
| `resolve_media`, `refresh_metadata` | Resolve paths relative to the database, with containment under a caller-supplied root. Refresh from a caller-authorized local MP3, WAV, FLAC, Ogg, Opus or AIFF, preserving absent tags and source audio bytes. The caller supplies the duration unit. |
| `performance_json`, `set_performance` | Read native performance columns as nullable hex and update one caller-supplied opaque BLOB field without altering adjacent fields. |
| `snapshot` | Use SQLite's online backup for a single database and verify it before publishing to a previously absent path. Use this operation to restore a snapshot to a new location. |
| `query_json`, `transaction`, `sql_text`, `sql_blob` | Compose trusted SQL for native artwork, smartlists, history, and interchange. Queries accept one result set and use read-only connections. Transactions accept DML and run as one SQLite immediate transaction; keep transaction control, PRAGMAs and shell commands out of the input. Encode caller-controlled text and blobs through the provided helpers. |

The library does not interpret opaque performance blobs, coordinate a multi-database restore, replace existing databases, or implement Engine CLI Desktop protection and undo. Callers must coordinate application-level review and mutations. The SQLite CLI adapter captures query output in memory. Metadata refresh is a local probe and database update. Application and device validation require separate fixtures.

## Verification

`just check` runs frozen typechecking, lint, and native tests using synthetic SQLite databases and a generated FLAC. The tests exercise origin-aware ordering, uniqueness constraints and rollback, committed WAL snapshots, opaque blob nullability, path containment, and metadata refresh. No media or database binaries are distributed.

MIT, with Alex Gorbatchev and Nate Randa attribution in [LICENSE](LICENSE).
