# Skills for internal systems

Some skills describe internal systems: service desk procedures, internal GitLab instances, hostnames and paths that
must not be published. Publishing them anyway was considered, since a public repository is easier to sync.

## Why not here

The repository is public by design, and the internal-data check exists to keep it that way. Those skills stay
hand-written in `~/.agents/skills` on the machines that need them, unmanaged by the passlist, and
`scripts/sync-vendor-skills.sh` names them as unmanaged instead of pretending they are generated.

## What would change it

A private repository with the same layout and checks, which would then be installed the same way and would pull
these skills out of the hand-written copies.
