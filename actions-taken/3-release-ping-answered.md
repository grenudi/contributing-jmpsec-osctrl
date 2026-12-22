# 3. The answer to javuto's release ping on #1294 (2026-12-22)

On 2026-12-22 at 10:55 UTC, javuto pinged on [jmpsec/osctrl#1294](https://github.com/jmpsec/osctrl/issues/1294#issuecomment-7947994706): v0.7.2 is out, and the Arch repository is live at <https://packages.osctrl.net/arch/>. The folder-mode fix for the warning we noticed missed v0.7.2 and comes in the next release; he invited us to archive osctrl-arch and point its README there. That fix is [#1330](https://github.com/jmpsec/osctrl/pull/1330), merged the same day (2026-12-22 12:04 UTC, 5107086): it declares `/opt/osctrl/config` 0750 root:osctrl and fixes the publish jobs.

What went out, as grenudi, on the author's word:
- the answer on [#1294](https://github.com/jmpsec/osctrl/issues/1294#issuecomment-7959570186): thanks; [grenudi/osctrl-arch](https://github.com/grenudi/osctrl-arch#readme) is archived and its README points to his repository, with the move from its package; the live repository tested in a clean container; this lab machine moved onto it, keeping its certificate and node.
- No branch is offered, and no pull request was opened.

The branches in the fork [grenudi/osctrl](https://github.com/grenudi/osctrl), where they stand:
- **readme-single-machine**: dropped from the reply and held in the fork. The author: "does it really offers any value to the author ? because i dont see it". His README already names the single-machine `osctrl` package and sends readers to his page for the fingerprint; the move from osctrl-arch is in osctrl-arch's own README.
- **sysusers-tmpfiles** and **arch-sysusers-tmpfiles**: held. They are a preference, not a fix, and #1330 chose his own way on the same entries.
- **arch-config-dir-mode**: not needed. #1330, merged, makes the same change.

How it was done:
- **Before the reply**, the live repository was tested in Arch containers (research `osctrl-live-repo-2026-12-22`, [material](../research/osctrl-upstream-packaging/2026-12-22-live-repo/)). On the author's word ("before we reply anything this will be a final decisive check"), this lab machine was moved from osctrl-arch 0.7.1-2 onto it: `move now` 26 ok, `check` 23 of 23 (research `lab-machine-moved`, [material](../research/osctrl-upstream-packaging/2026-12-22-lab-machine-move/)). osctrl-arch got its final README (grenudi/osctrl-arch#15) and was archived, and [grenudi] stopped serving osctrl (grenudi/arch-repository#9).
- **The reply** is draft 8, with one paragraph dropped (readme-single-machine) and osctrl-arch made a link to its README, both at the author's word. The Top Coordinator session posted it.
- **Below:** the text exactly as GitHub returns it (`gh api`, read on 2026-12-22), with its time in UTC.

## 1. Answer on #1294

- Link: https://github.com/jmpsec/osctrl/issues/1294#issuecomment-7959570186
- Posted: 2026-12-22T16:51:46Z

````markdown
Thank you! [osctrl-arch](https://github.com/grenudi/osctrl-arch#readme) is archived now, and its README points to https://packages.osctrl.net/arch/, with the steps to move from its package while keeping the certificate.

I tried the live repository in a clean Arch container, following that page as written. The key matches the fingerprint shown there. `pacman -Syu osctrl` with osquery, `osctrl.target`, enrollment and a query all worked, and so did a move from osctrl-arch 0.7.1-2 that kept its certificate ([logs](https://github.com/grenudi/contributing-jmpsec-osctrl/tree/37fc4bd5269755349173f225ec584087a156df6e/research/osctrl-upstream-packaging/2026-12-22-live-repo)).

I've also moved my own machine from osctrl-arch onto the live repository, and it kept its certificate and its node ([check](https://github.com/grenudi/contributing-jmpsec-osctrl/blob/7d18d312ed880e5b0b27f6fc9db3f952825279ea/research/osctrl-upstream-packaging/2026-12-22-lab-machine-move/lab-machine-check.log)).

<details><summary>How this was done</summary>

I'm not an expert in any of these fields and don't claim to be. For each subject, whether a language, a piece of software, a package or a concept, I first do a small to extended research with LLMs (here Claude Code, Claude Opus 5.5, with an agent setup that is public as [ideal-agent](https://github.com/grenudi/ideal-agent)), then a design and tests built on that research, and only then the change. The level of detail in my work comes from that approach, not from knowing a lot. The approach isn't perfect, and it's no substitute for hands-on experience.

This is one person's view, from my own tests and reading, and I'm happy to be corrected.

I read and checked everything above myself before posting.

</details>



````

## The author's words

His turns about this round are kept, with their moments, in this repository's base (`tad q about --subject reply-1294-ping-answer`). The three that shaped and sent it:

1. (2026-12-22 17:48 CET) "ye, makes sense. ok, post the reply. and make a final ask with explicit markdown section of what will be posted"
2. (2026-12-22 17:50 CET, of the readme-single-machine paragraph) "im still not sure this small thing is relevant. does it really offers any value to the author ? because i dont see it"
3. (2026-12-22 17:51 CET) "Post it"
