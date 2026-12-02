# Security research and maintenance

Public record of selected defensive security work by **Ivan Angelov** (`ivangotoy`). Each item links to the corresponding public commit, including regression tests where present.

Focus areas: vulnerability analysis and remediation, software supply-chain integrity, credential protection, and secure infrastructure.

## Vulnerability analysis and remediation

- **3proxy mbedTLS: stack out-of-bounds write and certificate-cache collisions.** Fixed certificate-cache path handling that could write past a stack buffer or truncate names so different certificates shared a cache file. Added boundary and cache-read/write regression checks. [Commit `486112d9`](https://git.digtvbg.com/ivangotoy/modemfeed-rm520n/commit/486112d90d08c6ea1f2e63569838bead183262c0)
- **3proxy mbedTLS: predictable random stream after seed failure.** Changed initialization to record DRBG seed success and refuse TLS connections when seeding failed, instead of continuing with a predictable stream for TLS sessions and certificate signatures. [Commit `b22d4a00`](https://git.digtvbg.com/ivangotoy/modemfeed-rm520n/commit/b22d4a005154586be143169faf99e60c272d7249)

## Software supply-chain integrity

- **Privileged module updates: mandatory SHA-256 verification.** Added a release-generated hash to `update.json` and made the WebUI updater verify the downloaded ZIP before root installation. Missing or invalid hashes, mismatches, and hash failures prevent installation; the downloaded file is removed on mismatch. Added release and updater regression tests. [Commit `aa20b6dd`](https://git.digtvbg.com/ivangotoy/Tricky-Addon-Update-Target-List/commit/aa20b6dd271bace1497ec60752b6799af3da0ca6)

## Credential and secret protection

- **Android module deep links: sensitive clipboard handling.** Marked copied module deep links as sensitive because they carry the intent token authorizing module actions or WebUI access. Android 13 and later hide the content in clipboard previews and supporting keyboard histories. [Commit `1ae3ed5c`](https://git.digtvbg.com/ivangotoy/BakaSU/commit/1ae3ed5c022ade00f8d859665e9faa8d286d38a1)
- **Build systems: credential-value redaction.** Prevented rejected Git credential configuration, including HTTP authorization headers, from being printed into build logs while retaining the origin and key name needed for diagnosis. Added regression tests using synthetic credentials. [Commit `32f61bc1`](https://git.digtvbg.com/ivangotoy/GKI_KERNELSU/commit/32f61bc1ee2a98600e385dfb26d6220566c551cf)
- **Backup tooling: unsafe password-file permissions.** Added detection and a corrective warning when a plaintext Restic repository password file is readable by group or others, with regression coverage for multiple file modes. [Commit `11c90835`](https://git.digtvbg.com/ivangotoy/bash-tryouts/commit/11c908358b88178d0edd13e4efef9ceb6e448702)

## Security reporting

For a security issue in one of my projects, email **ivangotoy@gmail.com** with the affected project and version, impact, reproduction details, and a proposed disclosure timeline. Do not include secrets or personal data in the initial report.
