---
name: obs-github-package
description: Use when packaging a GitHub-hosted project in a personal OBS project, wiring OBS builds to GitHub pushes, or debugging OBS source services, multi-distro subprojects and install instructions.
---

# OBS builds from GitHub

- **Layout**: main project `home:<user>:<name>` with the package and `_service`; a linked subproject such as `home:<user>:<name>:Leap` holds extra distributions (`osc linkpac` + its own repositories). Run `osc meta prj -F` / `osc meta pkg -F` for project and package metadata; `linkpac` creates `_link` automatically.
- **Server-side limits**: inspect `/usr/lib/obs/service/*.service` before assuming a service exists. OBS servers have no `cargo_vendor`, and build workers have no network, so vendoring must happen before the source service run. Check the service mode list: default runs server-side, `buildtime` runs in the worker only.
- **GitHub Actions chain** (push to main): vendor with `cargo vendor --locked > .cargo/config.toml`, tar `.cargo vendor` as `vendor.tar.zst`, upload to a rolling release asset (`gh release upload ... --clobber`), then POST `https://api.opensuse.org/trigger/runservice?project=...&package=...` with an OBS `runservice` token (`osc token --create --operation runservice`) stored as a repo secret. Keep the token out of output; pipe creation output into `gh secret set` without printing it. `_service` fetches the release asset via `download_url` and extracts spec/desktop from `obs_scm`.
- **Verify each layer**: `osc api /source/<prj>/<pkg>` shows `<serviceinfo code="succeeded|failed">`; `osc results` shows build state. Never use `osc rbl`/`remotebuildlog` to poll: it follows a live log and hangs; fetch `/build/<prj>/<repo>/<arch>/<pkg>/_log?nostream=1` with `timeout` and `</dev/null` instead.
- **Wrapped osc**: if `osc` refuses unattended mutations, ask the user for `OSC_ALLOW_UNATTENDED_WRITES=1` scoped to that project; never write outside it. Test the built RPM in a clean distro container (`zypper addrepo`, install, run `--help` and the fetch step) and check `opi` lookup: it queries the running distribution's OBS project (`openSUSE:Factory` on Tumbleweed, `openSUSE:Slowroll` on Slowroll), so each distribution needs its own repository and README lines.
- **Build pitfalls**: serial `%check` with `debuginfo=0` avoids OOM linking large Rust test binaries on small-architecture builders; list runtime libraries from the built binary; document the signing-key prompt (`--gpg-auto-import-keys`) because the default answer rejects the project key.
