---
name: obs-authentication
description: Use when configuring or debugging osc credentials for OBS APIs, switching between password/keyring and SSH signature auth, or checking why a request was created under another account.
---

# OBS authentication

- Keep `~/.config/osc/oscrc` free of plaintext passwords. Remove active and commented `pass`/`passx` leftovers.
- For password auth, use a desktop keyring:
  `credentials_mgr_class = osc.credentials.KeyringCredentialsManager:keyring.backends.kwallet.DBusKeyring`
  (or `keyring.backends.SecretService.Keyring`). Populate it with `osc config <apiurl> pass --prompt`.
  Do not use `passx`; it only obfuscates, and the default keyring chain can fall back to a plaintext file.
- Where the API advertises `Signature` auth and an SSH public key is registered in the account, use
  `credentials_mgr_class = osc.credentials.TransientCredentialsManager` plus `sshkey = ~/.ssh/id_ed25519`.
  Inspect `WWW-Authenticate`: a Basic-only API still needs password/keyring auth. SSH auth signs with
  `ssh-keygen -Y sign`; keep the key file mode `600`.
- `osc` caches session cookies in `~/.local/state/osc/cookiejar`. A stale session can override configured
  credentials and attribute a request to another account. Clear the jar when identity looks wrong, then verify
  the logged-in user with an auth-only request such as `osc api /person/<user>/token` before mutating anything.
  All hosts share that jar, so alternating calls against different OSC API hosts can overwrite a host's
  session cookie; serialize per-host work or clear the jar between hosts, and verify identity after switching.
- Never use a shared bot account for personal submissions. If a request was created under the wrong account,
  revoke it with a clear message and resubmit under the verified account.
