# 2. The short reply on #1294, to javuto's questions on his Arch packages (2026-12-22)

On 2026-12-20 at 10:24 UTC, javuto replied on [jmpsec/osctrl#1294](https://github.com/jmpsec/osctrl/issues/1294#issuecomment-7884960892). He has built Arch Linux packages into osctrl itself ([#1319](https://github.com/jmpsec/osctrl/pull/1319)) and asked an Arch user to look at five points: `osctrl-initdb.service`, the `chgrp` in `post_install`/`post_upgrade`, the `pre_remove` scripts, the dependencies, and the `.sig` files.

What went out, as grenudi, on the author's word:
- a short reply on [#1294](https://github.com/jmpsec/osctrl/issues/1294#issuecomment-7933679636): the five points look right, and one thing noticed, pacman's folder-mode warning.
- the fork [grenudi/osctrl](https://github.com/grenudi/osctrl), with four branches pushed to it, one commit each (patches in [`upstream/jmpsec-osctrl/`](../upstream/jmpsec-osctrl/); `tad q carried` lists them). No pull request was opened, and no comment links them yet.

How it was done:
- **The research** behind it is in [`research/osctrl-upstream-packaging/`](../research/osctrl-upstream-packaging/) (research rows `osctrl-upstream-packaging-2026-12-21` and `osctrl-branches-2026-12-22`): his packages tested hands-on in Arch containers, each point read against the family's own way, and the suggestions made into tested branches (patches in [`upstream/jmpsec-osctrl/`](../upstream/jmpsec-osctrl/); `tad q carried` lists them).
- **The reply** went through seven drafts with the author. He chose the shortest, the "absolute minimum that is asked of me", and said "post this short reply for now". The Top Coordinator session posted it. The branches are offered separately, by a follow-up comment the author has not posted yet.
- **Below:** the text exactly as GitHub returns it (`gh api`, read on 2026-12-22), with its time in UTC.

## 1. Reply on #1294

- Link: https://github.com/jmpsec/osctrl/issues/1294#issuecomment-7933679636
- Posted: 2026-12-22T01:56:14Z

````markdown
Thanks, this looks right to me from an Arch user's side: initdb, the `chgrp`, `pre_remove`, the dependencies, and the `.sig` files are all fine as far as I can tell. One small thing I noticed: pacman warns `directory permissions differ on /opt/osctrl/config/`, because the packages ship that folder `0755` and `pre_install` makes it `0750`. Looking forward to the release ping.

````

## The author's words

His turns about this round are kept, with their moments, in this repository's base (`tad q about --subject 2026-12-22-osctrl-1294-answered-with-the-short-reply`). The two that chose this reply:

1. (2026-12-22 02:54 CET, asked of the drafts) "what is the absolute minimum that is asked of me by the author ?"
2. (2026-12-22 02:56 CET) "post this short reply for now"
