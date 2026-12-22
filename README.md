# Contributing to osctrl

What I found, drafted and posted on [jmpsec/osctrl](https://github.com/jmpsec/osctrl), one round at a time. I package osctrl for Arch Linux ([grenudi/osctrl-arch](https://github.com/grenudi/osctrl-arch)) and help where I can, now that osctrl ships its own packages.

The work is done with the help of Claude Code, using the public agent setup [ideal-agent](https://github.com/grenudi/ideal-agent). I read and check everything before it is posted.

## actions-taken/

One file per round, numbered in order: each post's link, when it was posted, and its text as GitHub returns it.

- [1. javuto asked for two issues; posted with a reply on #1294](actions-taken/1-javuto-asked-two-issues-and-a-reply.md) (2026-12-11): issues #1303 and #1304 (both fixed in v0.7.2), comments on #1301 and #1299, and the reply on #1294
- [2. The short reply on #1294, to javuto's questions on his Arch packages](actions-taken/2-short-reply-on-1294.md) (2026-12-22)
- [3. The answer to javuto's release ping on #1294](actions-taken/3-release-ping-answered.md) (2026-12-22): osctrl-arch archived and pointing to packages.osctrl.net/arch, the live repository tested, this lab machine moved onto it; no branch offered

## Changes offered

Four branches of osctrl's main, one commit each, in the fork [grenudi/osctrl](https://github.com/grenudi/osctrl), with their patches in [`upstream/jmpsec-osctrl/`](upstream/jmpsec-osctrl/):

- [arch-config-dir-mode](https://github.com/jmpsec/osctrl/compare/main...grenudi:osctrl:arch-config-dir-mode): `/opt/osctrl/config` shipped as `0750` on Arch, ending pacman's folder-mode warning
- [sysusers-tmpfiles](https://github.com/jmpsec/osctrl/compare/main...grenudi:osctrl:sysusers-tmpfiles): the `osctrl` account and config folder declared in `sysusers.d`/`tmpfiles.d`, applied each family's way; or Arch alone, [arch-sysusers-tmpfiles](https://github.com/jmpsec/osctrl/compare/main...grenudi:osctrl:arch-sysusers-tmpfiles)
- [readme-single-machine](https://github.com/jmpsec/osctrl/compare/main...grenudi:osctrl:readme-single-machine): the single-machine `osctrl` package in the README, and moving an existing install onto it

## The knowledge base

The rest - the research behind each round (its material in [`research/`](research/osctrl-upstream-packaging/)), where each contribution stands, my words to the agents, the decisions and the work ahead - is a [tad](https://github.com/creation-guidelines/tad-engine) knowledge base following [ideal-knowledge-base](https://github.com/grenudi/ideal-knowledge-base): `data/` for the rows, `research/` for their material, `records/` and `queries/` for how they are written and asked. Agents start at [AGENTS.md](AGENTS.md).

This work was first recorded in linux-phone-oco/docs and grenudi/osctrl-arch, and moved here on 2026-12-22.
