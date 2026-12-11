# Security research and maintenance

Public record of selected defensive security work by **Ivan Angelov** (`ivangotoy`). Each item links to the corresponding public commit, including regression tests where present.

Focus areas: vulnerability analysis and remediation, software supply-chain integrity, credential protection, and secure infrastructure.

## Vulnerability analysis and remediation

- **3proxy mbedTLS: stack out-of-bounds write and certificate-cache collisions.** Fixed certificate-cache path handling that could write past a stack buffer or truncate names so different certificates shared a cache file. Added boundary and cache-read/write regression checks. [Commit `3d0e7cf7`](https://git.digtvbg.com/ivangotoy/modemfeed-rm520n/commit/3d0e7cf79621b0e40ce857420bad4934a0c04187); a follow-up gives whole certificate names room in the certificate copy, so a site with a long name gets a copy instead of an error: [commit `8bed3f19`](https://git.digtvbg.com/ivangotoy/modemfeed-rm520n/commit/8bed3f19835cd5a7022227a0555c3f1277a54db5)
- **3proxy mbedTLS: predictable random stream after seed failure.** Changed initialization to record DRBG seed success and refuse TLS connections when seeding failed, instead of continuing with a predictable stream for TLS sessions and certificate signatures. [Commit `2d36f5c5`](https://git.digtvbg.com/ivangotoy/modemfeed-rm520n/commit/2d36f5c55b77075c67e5a5ba3adf866494484e51)

Both 3proxy mbedTLS defects were reported to the upstream package feed on 2026-12-09: [koshev-msk/modemfeed issue #72](https://github.com/koshev-msk/modemfeed/issues/72) (open, awaiting maintainer response).

- **wg-shield-arm64 backup: root command execution through a world-writable entry list.** While a backup was written, the archive's list of entries lay next to the zip in shared storage (`/storage/emulated/0/wg-shield/`), where apps with access to all files can write, and was read back into the shell's arithmetic. An app that changed it during a backup started from the WebUI got a command run as root. The list now stays in the module's own root-only folder, with a harness check for it. [Commit `23011b26`](https://git.digtvbg.com/ivangotoy/wg-shield-arm64/commit/23011b2696c099c7bbaffd7d5ffb50af50a5a1f1)
- **Trust-User-Certs: symlink following in the user certificate folder.** A link in Android's user certificate folder was followed, so the file it pointed at (any file root can read) was copied into the trust store that every app can read, and a link named like a stock certificate replaced that certificate. Only regular files are staged now, with regression cases for links in the user folder. [Commit `e1b98c1b`](https://git.digtvbg.com/ivangotoy/Trust-User-Certs/commit/e1b98c1b2beef57f7b8146b02944c002c3ecd9b6)
- **FuseHide: reload, status and debug requests from an app the provider does not trust.** Such a request was honoured; it is now ignored as if the app were absent, so it cannot cut short a running load, queue work or trigger a debug refresh. [Commit `0bad009a`](https://git.digtvbg.com/ivangotoy/FuseHide/commit/0bad009a1fd25f2eb8746f1ea977e5c85896e878), [commit `f4b24bab`](https://git.digtvbg.com/ivangotoy/FuseHide/commit/f4b24babb508b946f7fb6c6d23312cdb3aa9dff8) (with `UntrustedReloadTest`)

## Software supply-chain integrity

- **Privileged module updates: mandatory SHA-256 verification.** Added a release-generated hash to `update.json` and made the WebUI updater verify the downloaded ZIP before root installation. Missing or invalid hashes, mismatches, and hash failures prevent installation; the downloaded file is removed on mismatch. Added release and updater regression tests. [Commit `aa20b6dd`](https://git.digtvbg.com/ivangotoy/Tricky-Addon-Update-Target-List/commit/aa20b6dd271bace1497ec60752b6799af3da0ca6)

- **Gradle wrapper distribution pinned by SHA-256.** The wrapper properties now carry `distributionSha256Sum`, so the build refuses a distribution that does not match. [Commit `6b5c361a`](https://git.digtvbg.com/ivangotoy/PhoneDrive/commit/6b5c361a574b2194fb7da104042e759c48acc512)
- **CI build isolation.** The release build runs as a uid that owns nothing outside its work tree (the runner's shared Gradle cache and the SDK are read-only for it), and it cannot reach the release step through the runner's environment and PATH command files; the step fails if the build changed one of them or can write the release step's directory. [Commit `052756c0`](https://git.digtvbg.com/ivangotoy/PhoneDrive/commit/052756c0df832530e898487055b80d8721045b09), [commit `977dcc07`](https://git.digtvbg.com/ivangotoy/PhoneDrive/commit/977dcc075c4a549a4fce7a107aa8f405315024dd)
- **Release token scoped to the repository's own secret.** The release workflow publishes with a token that belongs to this repository only, instead of one shared by every module repository. [Commit `cc5829e9`](https://git.digtvbg.com/ivangotoy/PhoneDrive/commit/cc5829e90b6194565aa2974a3421ee4adf5a134c)

## Credential and secret protection

- **Android module deep links: sensitive clipboard handling.** Marked copied module deep links as sensitive because they carry the intent token authorizing module actions or WebUI access. Android 13 and later hide the content in clipboard previews and supporting keyboard histories. [Commit `1ae3ed5c`](https://git.digtvbg.com/ivangotoy/BakaSU/commit/1ae3ed5c022ade00f8d859665e9faa8d286d38a1)
- **Build systems: credential-value redaction.** Prevented rejected Git credential configuration, including HTTP authorization headers, from being printed into build logs while retaining the origin and key name needed for diagnosis. Added regression tests using synthetic credentials. [Commit `32f61bc1`](https://git.digtvbg.com/ivangotoy/GKI_KERNELSU/commit/32f61bc1ee2a98600e385dfb26d6220566c551cf)
- **Backup tooling: unsafe password-file permissions.** Added detection and a corrective warning when a plaintext Restic repository password file is readable by group or others, with regression coverage for multiple file modes. [Commit `11c90835`](https://git.digtvbg.com/ivangotoy/bash-tryouts/commit/11c908358b88178d0edd13e4efef9ceb6e448702)

- **Release tokens kept out of child process environments.** The release token stays a shell variable of the release script (`export -n`), so no child process (curl, git, python3, unzip) receives it in its environment; the tests record whether a child had it. [Commit `7831a479`](https://git.digtvbg.com/ivangotoy/Trust-User-Certs/commit/7831a479266aa731a8a5bc9b38d90a6511634a42), [commit `0759726c`](https://git.digtvbg.com/ivangotoy/play-detach/commit/0759726cfac182c52ae01143ad9f91cf28a423f2), [commit `a3bbc509`](https://git.digtvbg.com/ivangotoy/wg-shield-arm64/commit/a3bbc5091b96503fea3ea63e290982b0cb6dca87)

## Security reporting

For a security issue in one of my projects, email **ivangotoy@gmail.com** with the affected project and version, impact, reproduction details, and a proposed disclosure timeline. Do not include secrets or personal data in the initial report.
