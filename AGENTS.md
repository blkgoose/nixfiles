# Security rules

This repo is public on GitHub (`blkgoose/nixfiles`). Anything committed in clear text is public.

## Encrypted with git-crypt

`.gitattributes` encrypts these paths. Never remove a rule, and add a rule before committing a new sensitive module.

- `secrets/**`
- `modules/home-assistant/**`
- `modules/sito_fly/**`

Before committing a new file under these paths, check that it is staged encrypted: `git show :path | head -c 9` must start with `GITCRYPT`.

## Values that must live in `secrets/`

Never write these in clear text in any `.nix`, script, config or commit message. Read them with `pkgs.secret "<path>"` (first line of the file).

- LAN IPs, gateway, broadcast address (`house_local_ip`, `house_gateway`, `sbobina/wake_broadcast`)
- MAC addresses (`sbobina/wake_mac`)
- DuckDNS subdomain and every hostname built on it (`duckdns/name`; build the domain as `"${pkgs.secret "duckdns/name"}.duckdns.org"`)
- Tokens, passwords, API keys, user hashes, SSH keys, Wi-Fi credentials
- Internal URLs that embed any of the above

When adding a service that needs one of these, create a new secret file instead of inlining the value.

## Fine in clear text

- Ports, service names, generic public URLs, `.com`/`.it` links in `chromeapps.nix`
- Rounded coordinates, the git author email
- Nix build hashes (`sha256-...`, `flake.lock`)

## History

The history was rewritten on 2026-12-05 to replace the LAN IPs, MACs and DuckDNS name with placeholders (`192.0.2.x`, `00:00:00:00:00:0x`, `example`) and to encrypt old versions of `home-assistant` and `sito_fly`. Do not reintroduce clear text values. Pushing requires an explicit request each time, and a history rewrite needs a bare clone, a backup, a tree-equality check and a leftover scan before the force-push.
