# Content Library (Stage 060)

## Storage model

Content metadata is stored per authenticated 1C user in `SystemSettingsStorage` object `VerityContentStudio`, keyed by stable IDs `ct-<n>`. Image binaries are stored as managed files under `C:\ProgramData\VERITY\content-assets\<id>.<ext>`; only path, MIME type, byte size and SHA-256 hash are kept in metadata. Large image binaries are never placed in `SystemSettingsStorage` ordinary fields.

Each record contains:

- `Id`, `Type`, `Title`, `Category`, `Tags`, `Status`
- `Prompt` (original user idea), `Parameters` (generation settings), `Body` (generated text / caption / status)
- `Provider`, `Model`, `GeneratedBy`, `UsageUnits`, `ErrorCode`, `ErrorDetail`
- `AssetPath`, `AssetMime`, `AssetBytes`, `AssetHash`
- `Created`, `Updated`, `IsFavorite`
- `PackId` (links text + image items from a Quick Slop pack)
- `RequestHash` (duplicate-request fingerprint for image records)

Legacy records are read with safe defaults; `MigrationStatus()` reports non-destructive schema state (`migrated-0-to-2`, `current-2`). Existing conversation history and preferences are untouched.

## Operations

| Operation | BSL / COM | Notes |
|---|---|---|
| Save | `VerityContentStudioCore.CreateRecord`, `UpdateRecord`, `SaveAssetBytes` | Unique IDs, safe relative asset paths, no overwrite |
| Open / Preview | `PreviewByNumber`, `PreviewById`, `FormatRecordText` | Shows title, type, category, status, favorite, dates, prompt, parameters, tags, body |
| Search / Filter | `ListText`, `LibraryCount`, `SearchRecords` | Query over title/prompt/tags/text; category and favorites-only filters |
| Favorite | `ToggleFavorite` | Persistent per item |
| Copy | Native `LibraryCopyServer` | Selectable-output fallback with explicit Ctrl+C instruction (platform clipboard API NOT VERIFIED) |
| Regenerate | `Regenerate(Id, Mode)` | Type-aware; `VARIATION` creates a new variation for Quick Slop text packs |
| Delete one | `DeleteContent(Id)` | Removes metadata and its managed asset file only |
| Delete pack | `DeletePack(Id)` | Deletes the pack root and all records sharing `PackId`, with their managed assets |
| Export | `ExportContent(Id, Format)` | TXT, Markdown, JSON, IMAGE, COMBINED, ZIP |
| Export pack | `ExportPackZip(Id)` | ZIP containing `*-pack.md` summary plus all pack image assets |

Missing or invalid IDs return `InvalidContentId` / `ContentNotFound` on preview, favorite, regenerate, delete and export. Paths are validated to reject `..`, drive separators and separators inside relative asset filenames; exports use unique timestamped base names and never overwrite an existing file.

## Native form

The **Library** workspace provides search, category and favorites-only filter, a numbered content list, item number selection, and wired actions: Refresh, Preview, Favorite/Unfavorite, Regenerate, Delete, Delete pack, Copy, Export TXT, Export Markdown, Export Image, Export ZIP and Export pack ZIP. Preview uses `ContentPreview` (`PictureDecoration`) guarded with `PictureLib.VerityMascotCompanion` fallback; detailed text metadata is displayed in the shared result panel.

The native UI uses a practical managed-form list presentation rather than a web-based gallery. Thumbnail-grid rendering in the thin client remains a Stage 061 UX item.

## Export directory

`ExportDirectory` is a per-user setting (default `C:\ProgramData\VERITY\content-exports`, configurable via Settings and AI Providers only under `C:\ProgramData\VERITY`). Exports never contain credentials or secret material.
