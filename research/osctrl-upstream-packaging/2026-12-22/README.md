# osctrl: the suggestions made into tested branches (2026-12-22)

On the author's turn of 2026-12-22, the suggestions of the reply to javuto on jmpsec/osctrl#1294 ([the research of 2026-12-21](../2026-12-21/README.md)) were made into branches of jmpsec/osctrl's main, one commit each, so the reply can point at code instead of describing it. Nothing is pushed: there is no fork yet, and that step waits on the author's word. The branches are in a local clone of jmpsec/osctrl on the lab machine, `~/build/osctrl-upstream`, and as patches in [`upstream/jmpsec-osctrl/`](../../../upstream/jmpsec-osctrl/), one folder per branch.

The base is main at `dbd3c6b` (v0.7.2; main and develop are the same commit). His PRs go to develop.

## The branches

| # | Branch | Commit | Diff | What it changes |
|---|---|---|---|---|
| 1 | `arch-sysusers-tmpfiles` | `f4c27ce3` Declare the osctrl account and config group on Arch Linux | 6 files, +54 −16 | On Arch, osctrl-tls and osctrl-api ship `/usr/lib/sysusers.d/osctrl-{tls,api}.conf` (`u osctrl - "osctrl" /opt/osctrl`) and each of osctrl-tls, osctrl-api and osctrl a `/usr/lib/tmpfiles.d/*.conf` with `d /opt/osctrl/config 0750 root osctrl` and `z` lines for its own configs, through nfpm `packager: archlinux` contents. The install scripts move from the shared `scripts:` into the `deb` and `rpm` overrides, so Arch runs no `pre_install`, `post_install` or `post_upgrade`. ARCHITECTURE.md's Arch line follows. The hook explanation is in the commit message. |
| 2 | `arch-config-dir-mode` | `8ce4627f` Ship /opt/osctrl/config as 0750 in the Arch Linux packages | 1 file, +22 | An nfpm `type: dir` entry for `/opt/osctrl/config`, mode 0750, `packager: archlinux`, in osctrl-tls, osctrl-api, osctrl-frontend and osctrl. |
| 3 | an Arch-only `preremove` | not made | | It would need three new scripts repeating the bodies of the pre-remove scripts without their `case`, more than the risk it removes: pacman's argument is the old version, and osctrl's versions always have a dot. |
| 4 | the local-only hardening in the `osctrl` drop-in | not made | | Left out without a run: on one machine osctrl-tls and osctrl-api still reach outside by design: alert channels ([docs/alert-channels.md](https://github.com/jmpsec/osctrl/blob/dbd3c6bc73876c3365db39261ff360331eff146b/docs/alert-channels.md)), OIDC and SAML login ([docs/auth-providers.md](https://github.com/jmpsec/osctrl/blob/dbd3c6bc73876c3365db39261ff360331eff146b/docs/auth-providers.md)), log sinks (`pkg/logsinks`) and the startup version check (#1326). `IPAddressDeny=any` would break each of them. And the service template already hardens both services, with `ProtectSystem=full` on purpose so file log sinks stay writable ([deploy/config/systemd.service](https://github.com/jmpsec/osctrl/blob/dbd3c6bc73876c3365db39261ff360331eff146b/deploy/config/systemd.service)). The suggestion in drafts 3–5 was wrong and is dropped from the reply. |
| 5 | `readme-single-machine` | `2b00b79f` Document the osctrl package on one machine and moving onto it | 1 file, +22 −2 | README: an "On one machine" part (`pacman -S osctrl osquery`, `osctrl.target`, the admin user, the UI on 127.0.0.1:8444 and how to open it to other machines), the move of an existing install's key and certificate, written for any install, and the Arch key's fingerprint written in. The fingerprint is a placeholder, `<FINGERPRINT>`: the key is not published yet. |

The three branches merge with each other without conflicts (`git merge-tree`).

## The tests

Each branch was built as a goreleaser snapshot (goreleaser v2.20.6, `release --snapshot --skip=docker,sign,publish,validate`, as osctrl's `packages.yml` does), and so was main, for comparison ([scripts/build.sh](scripts/build.sh)). Then:
- **osctrl's own [`install-test.sh`](https://github.com/jmpsec/osctrl/blob/dbd3c6bc73876c3365db39261ff360331eff146b/deploy/cicd/package/test/install-test.sh)**, in its own Dockerfile's systemd container ([scripts/run-his.sh](scripts/run-his.sh)): install, `osctrl.target`, enrollment, an on-demand query through the UI's API, off and on again, purge. Fresh, and over main's packages.
- **A pacman run that keeps pacman's warnings** ([scripts/run-pacman.sh](scripts/run-pacman.sh)): install, reinstall (pacman runs it as an upgrade), removal; the account, the folder and the configs' owners after each step. Fresh, and over main's packages.
- **The DEB and RPM packages against main's** ([scripts/diff-debrpm.sh](scripts/diff-debrpm.sh)): maintainer scripts, control (without version and size) and the file list with modes and owners.
- **The README's commands as written** ([scripts/in-container-readme.sh](scripts/in-container-readme.sh)), on main's packages: on one machine, and a move over an environment made as `deploy/provision.sh` makes it.

The snapshot version is the same for every build (0.7.2-1 for pacman), so "over main" is a reinstall, which pacman runs as an upgrade: the hooks see `Operation = Upgrade`. It is not an upgrade across versions.

| | install-test.sh, Arch fresh | over main | Debian 12 | pacman warnings: install / reinstall | DEB+RPM vs main |
|---|---|---|---|---|---|
| main | | | | 4 / 4 ([log](logs/pacman-main.log)) | |
| 1 arch-sysusers-tmpfiles | PASS ([log](logs/test-arch-sysusers-tmpfiles-install-test-arch.log)) | PASS ([log](logs/test-arch-sysusers-tmpfiles-install-test-arch-over-main.log)) | PASS ([log](logs/test-arch-sysusers-tmpfiles-install-test-debian12.log)) | 0 / 4 ([log](logs/test-arch-sysusers-tmpfiles-pacman-fresh.log)) | 11 the same ([log](logs/debrpm-arch-sysusers-tmpfiles.log)) |
| 2 arch-config-dir-mode | PASS ([log](logs/test-arch-config-dir-mode-install-test-arch.log)) | PASS ([log](logs/test-arch-config-dir-mode-install-test-arch-over-main.log)) | | 0 / 0, and 0 upgrading from main ([log](logs/test-arch-config-dir-mode-pacman-over-main.log)) | 11 the same ([log](logs/debrpm-arch-config-dir-mode.log)) |
| 1 and 2 merged | PASS ([log](logs/test-combined-1-2-install-test-arch.log)) | | | 0 / 0, and 0 upgrading from main ([log](logs/test-combined-1-2-pacman-over-main.log)) | |
| 5 readme-single-machine | | | | | |

Branch 5's two runs ([one machine](logs/test-readme-single-machine-one-machine.log), [move](logs/test-readme-single-machine-move.log)): every README command worked as written; the UI answered, the admin logged in, this machine's osqueryd enrolled; in the move, `osctrl-env` was skipped and the stored certificate was the one served.

What the runs show:
- With branch 1 on a fresh install, the account (`/opt/osctrl`, `/usr/bin/nologin`), the folder (`root:osctrl 750`) and every config (`root:osctrl 640`) come from the declared files alone, with no install script. Over main's packages, the account made by `useradd` is kept.
- Branch 1 alone keeps pacman's warning on a reinstall or upgrade, as expected: the folder on disk is 0750 and the packages still list it 0755. Branch 2 ends it, alone or with branch 1.
- In one of three move runs (the first, not kept: its log was overwritten by the rerun), osctrl-tls refused this machine's first enrollment once ("invalid enrolling secret"), and osqueryd's retry got in a few minutes later. The two runs after enrolled at once. The cause is not known yet.

## Also seen

- **The v0.7.2 release published nothing.** Its run ([50916453702](https://github.com/jmpsec/osctrl/actions/runs/50916453702)) failed in the upgrade install tests at "Download the latest release's DEB packages": `gh release download` found v0.7.2 itself, already the latest release and without assets yet, so "no assets to download". The release, pacman, apt and rpm jobs were skipped; packages.osctrl.net/arch still answers 404, so osctrl-arch can't be archived yet.
- `go mod tidy`, goreleaser's first hook, changes main's `go.mod` and `go.sum` (−1 and −189 lines here). The build's change was undone in the clone; the branches don't carry it.

## Added 2026-12-22: DEB and RPM too

The author asked why DEB and RPM were left untouched. Only because #1294 was about Arch: the same change fits every family, each applied its own way. So a fourth branch, `sysusers-tmpfiles` (`e72ab870` "Declare the osctrl account and config folder with sysusers.d and tmpfiles.d", 7 files, +80 −17), makes it for all three. It is an alternative to `arch-sysusers-tmpfiles`, not an addition: the two conflict, and either one merges cleanly with `arch-config-dir-mode` and `readme-single-machine`.

**One shared branch instead of one per family.** The declared files are the same for every family; only the hooks differ. Separate DEB and RPM branches would each add the same files and edit the same nfpm entries, so taking two of them would conflict. The Arch-only branch stays for taking Arch alone.

**Each family's own way, from its sources:**

| Family | Its way | In the branch |
|---|---|---|
| Arch | pacman hooks of the systemd package apply sysusers.d and tmpfiles.d after the transaction ([alpm-hooks(5)](https://man.archlinux.org/man/alpm-hooks.5)) | no install scripts |
| Debian | debhelper's `dh_installsysusers` (since debhelper 13.3; bookworm has 13.11.4) puts `systemd-sysusers FILE` in postinst ([postinst-sysusers](https://salsa.debian.org/debian/debhelper/-/blob/96da787f56fc851de580e219ee43cbe809574401/autoscripts/postinst-sysusers)) and adds `systemd \| systemd-standalone-sysusers \| systemd-sysusers` to Depends; `dh_installtmpfiles` puts `systemd-tmpfiles --create FILE` ([postinst-init-tmpfiles](https://salsa.debian.org/debian/debhelper/-/blob/96da787f56fc851de580e219ee43cbe809574401/autoscripts/postinst-init-tmpfiles)). No preinst. | `postinst-deb.sh`: the same two calls on the package's own files (`$DPKG_MAINTSCRIPT_PACKAGE.conf`), and `daemon-reload`; no preinst; the dependency |
| RPM | rpm 4.19+ creates users itself, but from `user()`/`group()` provides that rpmbuild generates from the sysusers.d file, with the line base64-encoded in their version ([rpm: Users and Groups](https://rpm.org/docs/4.20.x/manual/users_and_groups.html)). nfpm runs no rpmbuild, and EL8 and EL9 have rpm 4.14 and 4.16. Fedora's own recipe for releases without it, `%sysusers_create_compat` in `%pre`, is a getent/groupadd/useradd script ([Fedora: Users and Groups](https://docs.fedoraproject.org/en-US/packaging-guidelines/UsersAndGroups/)) | the sysusers.d and tmpfiles.d files, as Fedora's guidelines ask ("shall install a sysusers.d file"); `pre-install.sh` and `post-install.sh` stay, since they already are that compat script |

So on DEB the scripts shrink to two calls; on RPM they stay. Hand-writing rpm's `user()` provide (a base64 string in the nfpm config) was weighed and left out: opaque to read, and it would still need the script for EL8 and EL9.

The DEB packages unpack their configs before the account exists on a fresh install (dpkg then uses the archive's numeric group, 0); postinst's `systemd-tmpfiles --create` gives them group osctrl. osctrl's install test checks exactly that (`root osctrl 640`) and passed.

**Tests** ([scripts/test-families.sh](scripts/test-families.sh), [scripts/test-upgrades.sh](scripts/test-upgrades.sh)):
- osctrl's `install-test.sh`: PASS on Debian 13 fresh, over main's packages (osctrl.target running, then upgraded, restarted, data kept) and over the v0.7.1 release; Debian 12; Fedora 45 fresh and over v0.7.1; AlmaLinux 9; Arch fresh and over main.
- **An upgrade from osctrl's released v0.7.1 packages** (the latest with DEB and RPM; v0.7.2 published none, and packages.osctrl.net has none), with osctrl-tls and osctrl-api running ([scripts/in-container-upgrade.sh](scripts/in-container-upgrade.sh)), on Debian 13 (dpkg 1.22.22, systemd 257), Fedora 45 (rpm 6.1.0, systemd 262) and AlmaLinux 9 (rpm 4.16.1.3, systemd 252), for main and for the branch. In every run the account and group (same uid and gid), the folder (`root:osctrl 750`), the configs (`root:osctrl 640`) and both services (enabled, active, the same MainPID) were the same after the upgrade; both restarted on the new binaries; removal left no units and kept the shared account.
- One check failed the same way on main and the branch: osctrl-api did not answer on 9002, because the config kept from v0.7.1 (`noreplace`) points at PostgreSQL as user postgres over TCP, which this setup did not give a password. The service stayed active and retrying. What it answers after an upgrade is not known from these runs.
- The DEB and RPM packages against main's ([log](logs/debrpm-sysusers-tmpfiles.log)): RPM osctrl-tls and osctrl-api gain only the two files, with the same scripts; DEB osctrl-tls, osctrl-api and osctrl have the new postinst, no preinst, and the dependency; cli, mcp and frontend are the same.
- pacman: as with `arch-sysusers-tmpfiles`, no warning on a fresh install and the folder warning on a reinstall, which `arch-config-dir-mode` ends.
