# osctrl's own Arch packages (jmpsec/osctrl#1319) checked against the distribution's way (2026-12-21)

Research lead: Lighthouse. It answers javuto's comment of 2026-12-20 10:24 UTC on [jmpsec/osctrl#1294](https://github.com/jmpsec/osctrl/issues/1294#issuecomment-7884960892), on the author's turn of 2026-12-21. **Nothing is posted.** The reply is a draft in the notes folder, for the author.

**What was read:**
- osctrl at [#1319's merge, `724caf1`](https://github.com/jmpsec/osctrl/commit/724caf1b3aaa911e3db76ff5edc4e3542cda5367). All `L` links below are at that commit.
- The built packages: the `packages` artifact of [run 50747090712](https://github.com/jmpsec/osctrl/actions/runs/50747090712), at `79dde56` (main after #1326, which includes #1319), version `0.7.1-SNAPSHOT-0dec0fa2`.
- Our own: [grenudi/osctrl-arch](https://github.com/grenudi/osctrl-arch) at `a618a6c`, and docs' research `packaging-the-distribution-way-2026-12-12` (each family's way, written once).


## Where it stands

- #1319 is merged. #1294 was closed by it on 2026-12-20 12:22 UTC.
- The repository `packages.osctrl.net/arch` is not live yet: `osctrl.db` returns 404. No release since v0.7.1 (2026-12-06), so the `pacman` job has never run.
- Our two issues are closed by his fixes: [#1304](https://github.com/jmpsec/osctrl/issues/1304) by #1325 (2026-12-21 06:42 UTC), and [#1303](https://github.com/jmpsec/osctrl/issues/1303) by #1326 (07:15 UTC).
- [#1297](https://github.com/jmpsec/osctrl/issues/1297)–[#1301](https://github.com/jmpsec/osctrl/issues/1301) are all closed. [#1302](https://github.com/jmpsec/osctrl/issues/1302), their tracking issue, is still open with all five boxes unticked.

## His point 1: differences, and the parts he wants second eyes on

| Point | What #1319 does | The distribution's way | Verdict |
|---|---|---|---|
| Files under `/opt/osctrl`, YAML configs in `/opt/osctrl/config` | binaries, config, setup in `/opt/osctrl` ([.goreleaser.yml#L264-L285](https://github.com/jmpsec/osctrl/blob/724caf1b3aaa911e3db76ff5edc4e3542cda5367/.goreleaser.yml#L264-L285)) | FHS keeps `/opt` for vendor add-on software, and jmpsec is the vendor, so `/opt/osctrl` is legitimate for its own packages ([Fedora: Limited usage of /opt](https://docs.fedoraproject.org/en-US/packaging-guidelines/#_limited_usage_of_opt_etcopt_and_varopt)). Config belongs in `/etc`: Arch puts it in `/etc/pkg` ([Arch package guidelines, Directories](https://wiki.archlinux.org/title/Arch_package_guidelines#Directories)), FHS in `/etc/opt/pkg`. | Fine for binaries. The configs are the one place it departs from every family. Moving them is a later, all-formats change with a migration, so it's not a blocker. |
| `osctrl` user by `pre_install` `useradd` | [pre-install.sh#L6-L34](https://github.com/jmpsec/osctrl/blob/724caf1b3aaa911e3db76ff5edc4e3542cda5367/deploy/cicd/package/pre-install.sh#L6-L34): `groupadd`/`useradd`, then `install -d -g osctrl -m 0750 /opt/osctrl/config` | **Arch:** a `sysusers.d` file, applied by pacman's `20-systemd-sysusers.hook`. **Fedora:** the package "shall install a sysusers.d file" ([Users and groups](https://docs.fedoraproject.org/en-US/packaging-guidelines/UsersAndGroups/)). **Debian:** Policy still says `adduser --system` in maintainer scripts ([Policy 9.2.2](https://www.debian.org/doc/debian-policy/ch-opersys.html#uid-and-gid-classes)); debhelper's `dh_installsysusers` generates a `systemd-sysusers` call. | Works, but it is a script where Arch and Fedora have a declaration. **Seen in the test:** pacman warns `directory permissions differ on /opt/osctrl/config/` once per package, because the script made the folder `0750` and each package ships it `0755`; pacman compares only the mode (see "Added 2026-12-22" below). |
| Configs `chgrp osctrl` in `post_install` and `post_upgrade` | [post-install.sh#L5-L12](https://github.com/jmpsec/osctrl/blob/724caf1b3aaa911e3db76ff5edc4e3542cda5367/deploy/cicd/package/post-install.sh#L5-L12), run on upgrade too ([.goreleaser.yml#L295-L297](https://github.com/jmpsec/osctrl/blob/724caf1b3aaa911e3db76ff5edc4e3542cda5367/.goreleaser.yml#L295-L297)) | Arch's own answer is `tmpfiles.d`: `d /opt/osctrl/config 0750 root osctrl` and `z /opt/osctrl/config/tls.yml 0640 root osctrl` (and so on), applied by `21-systemd-tmpfiles.hook`. That hook runs after the sysusers hook, both at PostTransaction (on the lab machine, `/usr/share/libalpm/hooks`), and again whenever the package holding the file is upgraded. | It works: the test found `root:osctrl 640`. But two declarative files would replace `pre_install`, `post_install` and `post_upgrade` on Arch. Moving to sysusers alone would break the `chgrp`, because `post_install` runs before the PostTransaction hooks; tmpfiles is the piece that makes the move work. |
| `pre_remove` matches pacman's old-version argument | [pre-remove-tls.sh#L5-L13](https://github.com/jmpsec/osctrl/blob/724caf1b3aaa911e3db76ff5edc4e3542cda5367/deploy/cicd/package/pre-remove-tls.sh#L5-L13): `0\|remove\|*.*` | pacman calls `pre_remove` only on removal, with the old version as `$1`, so his reading is right. | Correct. It's simpler as an Arch-only script through nfpm's per-format `archlinux: scripts:` (he already uses that for `postupgrade`), so the shared case doesn't depend on a version having a dot. The `systemctl daemon-reload` in `post_install`/`post_remove` is redundant on Arch (`30-systemd-daemon-reload-system.hook`), but harmless. |
| `osctrl-initdb.service` (from ours) | [osctrl-initdb.service#L7-L19](https://github.com/jmpsec/osctrl/blob/724caf1b3aaa911e3db76ff5edc4e3542cda5367/deploy/cicd/package/setup/osctrl-initdb.service#L7-L19) | Arch's `postgresql` makes no cluster ([ArchWiki PostgreSQL, Initial configuration](https://wiki.archlinux.org/title/PostgreSQL#Initial_configuration)); a oneshot unit with conditions, ordered `Before=postgresql.service`, is the unit form of that step. | Right, and tighter than ours: `ConditionPathIsDirectory` and `ConditionFileIsExecutable` are added. **In the test it ran:** locale C.UTF-8, UTF8, data checksums on. |
| Dependencies | the `osctrl` package depends on tls, api, cli, frontend, `postgresql`, `valkey`, `nginx`, `openssl`; osquery is optional; the split packages' `recommends` become optdepends ([.goreleaser.yml#L455-L470](https://github.com/jmpsec/osctrl/blob/724caf1b3aaa911e3db76ff5edc4e3542cda5367/.goreleaser.yml#L455-L470)) | Arch lists direct dependencies and optional ones as optdepends ([guidelines](https://wiki.archlinux.org/title/Arch_package_guidelines#Package_dependencies)). | Right. |
| No `osctrl-cli-db` wrapper | `sudo -u osctrl /opt/osctrl/bin/osctrl-cli --db --db-file /opt/osctrl/config/api.yml …` | — | Fine. It only costs typing. |
| Shared hardening: `ProtectSystem=full`, no IP allow lists | [systemd.service#L20-L44](https://github.com/jmpsec/osctrl/blob/724caf1b3aaa911e3db76ff5edc4e3542cda5367/deploy/config/systemd.service#L20-L44) | Right for the split packages, which may use a remote database or file sinks. | The single-machine `osctrl` package already installs a drop-in for tls and api ([osctrl-target.conf](https://github.com/jmpsec/osctrl/blob/724caf1b3aaa911e3db76ff5edc4e3542cda5367/deploy/cicd/package/setup/osctrl-target.conf)). That drop-in is where `IPAddressDeny=any`, `IPAddressAllow=localhost` and `ProtectSystem=strict` (with `ReadWritePaths=` for its state) could come back, for the local-only package only, without touching split-package users. |

## His point 2: why pacman fetches each package's `.sig`

It's pacman's design. Nothing needs changing. From [pacman's NEWS](https://gitlab.archlinux.org/pacman/pacman/-/blob/master/NEWS):
- **6.0.0:** "package signatures are always retrieved even if signature is embedded in repo database or package is in cache" ([FS#33992](https://bugs.archlinux.org/task/33992)).
- **6.1.0:** `repo-add` no longer includes package signatures in the database; `--include-sigs` restores the old way.

His [publish.sh#L36-L46](https://github.com/jmpsec/osctrl/blob/724caf1b3aaa911e3db76ff5edc4e3542cda5367/deploy/cicd/pacman/publish.sh#L36-L46) runs `repo-add --sign` without `--include-sigs`, so his database embeds nothing, and the detached `.sig` files are what pacman checks. That's also how Arch's own mirrors serve packages. Serving the `.sig` from Pages while the packages redirect to release assets is fine: 6.0.1 fixed signature downloads after redirects (FS#71148, FS#71274).

## His point 3: archiving osctrl-arch after the next release

Tested on 2026-12-21 in throwaway `archlinux:latest` systemd containers, with osquery 5.23.1 from extra. The script is [`test-in-container.sh`](test-in-container.sh), the same steps as osctrl-arch's CI; the logs are beside it.

- **Fresh install of his packages** ([log](test-fresh.log)):
  - `pacman -U` of `osctrl`, `osctrl-frontend`, `osctrl-tls`, `osctrl-api` and `osctrl-cli` (amd64);
  - `systemctl enable --now osctrl.target`: initdb, db, keys, migrate, env, enroll, tls, api, web and osqueryd all succeeded;
  - the node enrolled, and an on-demand query through `osctrl-cli --db` was answered in **54 s**, within one interval (the fix in #1325);
  - the environment's stored certificate is the one served on :8443;
  - `--version-check` is there (#1326);
  - off left nothing running, and removal went cleanly. It leaves `api.yml.pacsave` (`make-keys` writes the JWT secret into a `backup=` file) and the certificate and key.
- **Moving from osctrl-arch 0.7.1-2** ([log](test-migrate.log)):
  - install ours from grenudi.github.io/osctrl-arch, turn it on, enroll;
  - off, `pacman -R osctrl`, install his, turn his on;
  - the database and the node were kept, `osctrl-env` was skipped (the environment exists), the node enrolled again and a query was answered in 56 s;
  - **but the environment kept osctrl-arch's certificate, while his `make-keys` made and serves a new one.** The local osqueryd works, because its flags point at the new file. Every enrollment the UI hands out for another node would carry the old certificate, which no longer matches.
  - `osctrl-cli env update` has no option to change the certificate.
- **The same move, keeping the old certificate** ([log](test-migrate-keeping-the-certificate.log)): copying `/etc/osctrl/tls/osctrl.key` (as `root:osctrl 0640`) and `osctrl.crt` into `/opt/osctrl/config/` before the first start. `make-keys` keeps a key that exists ([make-keys#L20](https://github.com/jmpsec/osctrl/blob/724caf1b3aaa911e3db76ff5edc4e3542cda5367/deploy/cicd/package/setup/make-keys#L20)), and then the stored and served certificates match.

**Can osctrl-arch be archived now?** Not yet. His packages work, but `packages.osctrl.net/arch` has no database until the next release, so there is nowhere to point users. Archive when javuto pings after that release, with the move steps below in the README.

Two container quirks, neither of them his:
- Arch's `postgresql.service` wants `network-online.target`, which waits about 2 minutes for `systemd-networkd-wait-online` in a container.
- `pacman` warns `directory permissions differ on /opt/osctrl/config/` (see point 1).

## The proper way, per family, and where osctrl stands

| | Arch | Debian / Ubuntu | Fedora / RHEL / SUSE |
|---|---|---|---|
| Paths | `/usr/bin`, `/etc/pkg`, `/var/lib/pkg`; `/opt/pkg` for large self-contained ([guidelines](https://wiki.archlinux.org/title/Arch_package_guidelines#Directories)) | FHS; config in `/etc` as conffiles ([Policy 10.7](https://www.debian.org/doc/debian-policy/ch-files.html#configuration-files)) | FHS; `/opt` reserved for vendors ([guidelines](https://docs.fedoraproject.org/en-US/packaging-guidelines/#_limited_usage_of_opt_etcopt_and_varopt)) |
| Users | `sysusers.d`, alpm hook | `adduser --system` in maintainer scripts (Policy 9.2.2), or `dh_installsysusers` | `sysusers.d` file, "shall" ([UsersAndGroups](https://docs.fedoraproject.org/en-US/packaging-guidelines/UsersAndGroups/)) |
| Directories, modes | `tmpfiles.d`, alpm hook | `dh_installtmpfiles` | `tmpfiles.d` |
| Services at install | none enabled, no presets ([ArchWiki systemd](https://wiki.archlinux.org/title/Systemd#Enable_installed_units_by_default)) | `dh_installsystemd` enables and starts unless `--no-enable`/`--no-start` ([man](https://manpages.debian.org/trixie/debhelper/dh_installsystemd.1.en.html)) | presets; only services needing no configuration may be enabled ([DefaultServices](https://docs.fedoraproject.org/en-US/packaging-guidelines/DefaultServices/)) |
| Config kept on upgrade | `backup=` | conffiles | `%config(noreplace)` |
| Signing | detached `.sig` per package and database | `InRelease` / `Release.gpg` | `repomd.xml.asc` plus signed rpms |

**Where osctrl already does it the distribution's way:**
- install starts nothing;
- one-time setup is units (`osctrl.target`), not scripts;
- the database is initialised by a unit;
- configs are `config|noreplace`, which nfpm turns into `backup=`, conffiles and `%config(noreplace)`;
- units live in `/usr/lib/systemd/system`, hardened;
- each format is signed in its own way, and the live repositories are tested.

**Where a script does what a declaration could:** the user (pre_install), the config folder's group and mode (pre_install's `install -d`), and the configs' group (post_install and post_upgrade).

**What nfpm can do:**
- ship `/usr/lib/sysusers.d/osctrl.conf` and `/usr/lib/tmpfiles.d/osctrl.conf` as plain contents in all three formats;
- keep config files with `config|noreplace`;
- use per-format scripts and overrides (`archlinux: scripts:` is already used).

**What nfpm can't:**
- set file owners in Arch packages (he found this);
- run debhelper's or rpmbuild's sysusers generators. So on DEB and RPM built by nfpm, the files still need a one-line `systemd-sysusers` and `systemd-tmpfiles --create` call in postinst, where today's `useradd` sits. Not tested here.
- On Arch, the two files apply themselves.

## What the author may have forgotten

- **The move from osctrl-arch** (tested above):
  - Both packages are named `osctrl`, and ours is `0.7.1-2` while his is `0.7.1-1`. With both repositories in `pacman.conf`, pacman keeps ours as the newer one.
  - Both ship `/usr/lib/systemd/system/osctrl-*.service`, so ours has to be removed before his installs.
  - Paths move from `/usr/bin` and `/etc/osctrl/*.env` to `/opt/osctrl` and YAML.
  - The data stays: the same `osctrl` role and database, the same peer login.
  - The certificate has to be kept by hand, or other nodes' enrollment breaks.
  - The JWT secret is new, so everyone logs in to the web UI again. The admin user is in the database and stays.
  - The `osctrl` user is made again by `useradd` (ours came from sysusers.d), so its uid may change. Peer login goes by name, and it worked in the test.

- **The key's trust path.** README's Arch snippet has `--lsign-key <fingerprint>` and sends you to the same site that serves the key ([README.md#L268-L276](https://github.com/jmpsec/osctrl/blob/724caf1b3aaa911e3db76ff5edc4e3542cda5367/README.md#L268-L276)). The landing page was 404 on 2026-12-21. A fingerprint written in the README, which is served from GitHub, a second origin, would make the check worth something; osctrl-arch's README does that. The key is the APT key, reused.
- **The README's Arch line installs the split packages, not `osctrl`.** So `osctrl.target` and the single-machine setup aren't in it, and neither are `systemctl enable --now osctrl.target` or the admin-user line. An Arch user coming from osctrl-arch wants `pacman -S osctrl osquery`.
- **aarch64 is published but not tested.** Arch's container image is x86_64 only, and Arch Linux ARM is a separate distribution with its own mirrors.
- **Short outage at each release:** for a few minutes `pacman -Syu` fails for osctrl. #1319 says so itself.
- **#1302** can be closed: all five issues in it are closed, though the boxes are unticked.

## Courses of action

| | Cost | Gain |
|---|---|---|
| **A. A reply only** (point by point, the `.sig` answer, the migration note), and archive after the next release | one comment | he gets his answers and the migration risk before users hit it |
| **B. A reply plus one small PR**: sysusers.d and tmpfiles.d for Arch (dropping pre_install, the chgrp and post_upgrade there), and the local-only hardening in the `osctrl` package's drop-in | a PR across three formats' CI, and his review time | Arch without side-effect scripts, as osctrl-arch was; the pacman warnings gone only if the packages also ship the folder `0750` (see "Added 2026-12-22"); local-only hardening back where it's safe |
| **C. Nothing yet**, wait for his release ping | none | — but the migration risk reaches users first |

**Pick: A now, offering B in the reply** ("happy to send a PR for X if you'd like it"). He chose nfpm over a PKGBUILD for good reasons, and wrote most of this himself in a day. A PR he hasn't asked for would land in the middle of his work, so an offer fits better. The migration note is the one thing that should reach him before the release.

## What osctrl-arch's README should say when archived

> **Archived.** osctrl now publishes its own Arch Linux packages at https://packages.osctrl.net/arch (jmpsec/osctrl#1319). To move, keeping your database, your nodes and their certificate:
>
> 1. `sudo systemctl disable --now osctrl.target`
> 2. `sudo pacman -R osctrl`, and take the `[osctrl]` section for grenudi.github.io out of `/etc/pacman.conf`
> 3. add osctrl's repository as its README says, then `sudo pacman -S osctrl osquery`
> 4. `sudo install -m 0640 -o root -g osctrl /etc/osctrl/tls/osctrl.key /opt/osctrl/config/osctrl.key` and `sudo install -m 0644 /etc/osctrl/tls/osctrl.crt /opt/osctrl/config/osctrl.crt`
> 5. `sudo systemctl enable --now osctrl.target`. Your admin user is kept in the database; log in to the web UI again.
>
> Step 4 matters: without it osctrl makes a new certificate, and enrollment for your other nodes breaks.

## Added 2026-12-21: the certificate catch is not only ours

Asked by the author: does the certificate catch matter for anyone but osctrl-arch users? osctrl's own sources say yes.
- `deploy/provision.sh` keeps the key and certificate in `/etc/nginx/certs` and stores `/etc/nginx/certs/osctrl.crt` in the environment ([provision.sh#L705-L722](https://github.com/jmpsec/osctrl/blob/724caf1b3aaa911e3db76ff5edc4e3542cda5367/deploy/provision.sh#L705-L722)).
- The dev Docker setup mounts its own certificate from `deploy/docker/conf/tls`.
- The `osctrl` package, which holds `make-keys`, `osctrl-env` and `osctrl.target`, is built for deb and archlinux only ([.goreleaser.yml#L441-L448](https://github.com/jmpsec/osctrl/blob/724caf1b3aaa911e3db76ff5edc4e3542cda5367/.goreleaser.yml#L441-L448)).

So anyone who turns on that package's `osctrl.target` over a database whose environment was made another way, without its key at `/opt/osctrl/config/osctrl.key`, gets a served certificate that differs from the stored one. A DEB upgrade isn't affected, since its key is already there.

Tested without our package ([`test-in-container-provision-like.sh`](test-in-container-provision-like.sh), [log](test-provision-like-environment.log)): his packages; the database made by the initdb, db and migrate units only; environment `local` added with its own certificate in `/etc/nginx/certs`, as `provision.sh` does it; then `osctrl.target`. `osctrl-env` was skipped, and the stored and served certificates differed.

## Added 2026-12-22: the reply made readable, and the pacman warning read again

On the author's turn of 2026-12-22 the reply became draft 4 (in the Top's notes folder, `osctrl-1294-reply-4-draft.md`): every file mention linked at its lines, quoted and proposed files in collapsed code blocks, one section per point.

Two things found while doing it:
- **The warning's cause was read wrongly above.** pacman compares only a directory's mode; its ownership check is under `#if 0` ([add.c#L258-L284 at v7.1.0](https://gitlab.archlinux.org/pacman/pacman/-/blob/v7.1.0/lib/libalpm/add.c#L258-L284)). The packages list `opt/osctrl/config/` as `drwxr-xr-x` (`bsdtar -tvf` of the osctrl-tls package), and `pre_install` makes it `0750`. A tmpfiles `d` line alone would keep the warning, since the folder would still differ from the package; shipping the folder as `0750` (an nfpm `type: dir` entry) would likely end it. Not tried.
- **The proposed files pass systemd's own check.** `/usr/lib/sysusers.d/osctrl.conf` (`u osctrl - "osctrl services" /opt/osctrl`) and one `tmpfiles.d` file per package (osctrl-tls, osctrl-api, osctrl), each with `d /opt/osctrl/config 0750 root osctrl -` and `z` lines for its own configs, gave no warnings under `systemd-sysusers --dry-run` and `systemd-tmpfiles --dry-run --create` (systemd 262), including for the same `d` line in three files. Not yet tried in a pacman transaction.

Also from the sources: `provision.sh` makes the environment only in dev mode ([L719-L722](https://github.com/jmpsec/osctrl/blob/724caf1b3aaa911e3db76ff5edc4e3542cda5367/deploy/provision.sh#L719-L722)). And the `osctrl` package's nginx listens on 127.0.0.1 by default ([osctrl-web.conf#L34](https://github.com/jmpsec/osctrl/blob/724caf1b3aaa911e3db76ff5edc4e3542cda5367/deploy/cicd/package/setup/osctrl-web.conf#L34)), so `IPAddressAllow=localhost` on osctrl-tls and osctrl-api would still let nodes in through it.

On the author's next turn of 2026-12-22 the reply became draft 5 (`osctrl-1294-reply-5-draft.md`): the test details moved out of "How this was done" into a collapsed "What I tested" section in the body, and the note now says his method in general (research with LLMs first, then design and tests, then the change; not an expert, no substitute for hands-on experience).
