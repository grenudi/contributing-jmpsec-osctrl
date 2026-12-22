# AGENTS.md - contributing-jmpsec-osctrl

The author's contributions to [jmpsec/osctrl](https://github.com/jmpsec/osctrl), one round at a time: `actions-taken/N-name.md`
holds what was posted in each round, its text as GitHub returns it, and this repository's tad knowledge base holds the rest -
the research behind each round (its material in `research/`), where each contribution stands (`tad q upstreaming`), the
changes offered as patches (`upstream/jmpsec-osctrl/`, carried in the fork grenudi/osctrl), the author's words, decisions,
the work ahead. Nothing is posted on jmpsec/osctrl but on the author's word, after he has read it. Licence 0BSD.

| To know | Ask |
|---|---|
| how the work stands | `tad q about --subject osctrl-upstream-packaging` |
| where each contribution stands | `tad q upstream` |
| which branches the fork carries | `tad q carried` |
| what waits | `tad q next` |

<!-- idealkb:begin - kept by grenudi/ideal-knowledge-base at the release idealkb.toml names: change it there -->
## Finding what is known
Ask a query; never read `data/` or `docs/` to answer - they are the database's files and the pages for people.

| To know | Ask |
|---|---|
| how a subject stands, then all that is known of it | `tad q about --subject S` (`--whole true` for every record in full; `tad q about` lists the subjects, and where a summary is due) |
| the work ahead (an item closed without doing is `--status dropped`, with its note: why, and whose word) | `tad q next` (`--about S` for one subject) |
| what you may take now, and why the rest may not | `tad q ready --for keeper\|builder\|research` (`--show ready` for the picks only) - the one picking query; a brief names it and carries no picking SQL. An item `--witness person` is skipped ("needs a witness") until a person's go is open: `ikb backlog-go --id ID --until "$(date -Is -d +1hour)" --outcomes "if X then it proves Y"` (a go lists its outcomes; they go into the item's note; `--image-sha256` names the image the go covers, exactly 64 lowercase hex, kept as the item's own field `image_sha256` for a gate to read). An item with no rank shows `finding: unranked` and comes first, not last |
| the author's turn as said, with the moment, tied to what it led to | `ikb turn --at "$(date -Is)" --text "his words verbatim" --about ID [--after TURN_ID]` - the base of the question's owner keeps it; `tad q about ID` and `tad q recent` show it |
| a thing, its kind, and its answers to the eleven questions (which are left) | `ikb thing --title T --kind K [--level kind\|variant\|one]`, `ikb answer --thing ID --question q-which --says "..."` (or `--to ROW`; not known yet is said: `--says "not known yet"`), then `tad q unanswered [--thing ID]`; the kinds and the questions are rows (`tad q row --id q-why`), never copied into a skill |
| how far what we send has got, per target and stage | `tad q upstreaming` (`--upstream U`); `tad q upstreaming-counts` for the totals |
| where something is said | `tad q find --text WORDS` |
| one record whole | `tad q row --id ID` |
| what was recorded lately | `tad q recent` (`--days N`) |
| anything else | `tad statements`: every query and record, with its parameters |

At a task's start ask only about its subject (`about --subject S`, or `next --about S`) and act. Every
answer gives each record by its brief, its one line. Read deeper - `row --id`, `--whole true`, a file past
its first paragraph, another subject, `tad statements` - only when a step needs more. Long answers read best
with `--format csv`.

## Recording
Record with `ikb` (`sh bin/install-ikb.sh` once installs it): `ikb --help` lists the records of this base, one line each; `ikb help RECORD` gives the one you need, its options written from `records/*.sql`. Then `ikb RECORD --option value`: long text from a file or stdin (`--found @-`), the id made from the brief, canon done after - never SQL, never by hand. A .sql file of queries/ or records/ is laid out by `tad fmt` (sql-formatter under the folder's `.sql-formatter.json`, the same every time); the ones ikb lays are laid out already, so a base's `tad fmt` leaves them as they are. Each record names what it is about (`--about`) and, for a decision or a research, its brief (the record in one line; the title is the brief of the rest), then land. A change to a row no record covers (a status, a wait, a field of a decision, a source taken away): `ikb set TABLE --key K --field NAME=VALUE`, `ikb remove TABLE --key K` - checked, never `tad sql`. Where `tad q about` says a summary is due for a subject you recorded into, renew it: `ikb summary --about S --says ...` - how it stands now, naming the records that carry it.
A purpose's name is its record's id: made without a date it is cut at 24 characters and said on a line `name ID`; an agent working on it is called ABBR--ROLE--DOMAIN--PURPOSE, which `ikb name --role R --purpose ID [--domain D]` prints (DOMAIN is this repository, or a lane by `--domain`; ABBR is one part per name part: initials, a thing's `--abbr` kept whole - ideal-knowledge-base is ikb).
A thing there are many of with one shape is a row; prose read once in order is a file (README, this entry,
a brief), and a file opens with its own brief: its first paragraph says what it holds. Research is both: its finding a row, its own material - notes, excerpts, measurements - a dated
folder the row names (`--material auto` makes `research/ABOUT/DATE/`); redone, a new row `--supersedes` the old.
Work headed to others (a patch, finding, correction or question for a project, list, wiki, standard, person or another base) is an upstream item: `tad q upstream` shows where each stands; record with `ikb upstream-item --from-work ID`. A prepared series, its cover letter and send notes go in `upstream/DESTINATION/ITEM/` (`--file auto` makes it), or the base's own place for them - any path in the repository, a file or a folder (a contributing base keeps a round's drafts in `actions-taken/N-NAME.md`); never `research/`, which keeps only the material behind it. A patch carried in a fork until its upstream has it names the fork (`--carried-in FORK-ID/BRANCH`; the fork is an upstream of its own: `ikb upstream --fork-of ORIGINAL`); `tad q carried` says which to keep and which to drop at the next rebase. Its tag column - UPSTREAM, FROMGIT, FROMLIST, OURS - is how far the patch has travelled, read off the item's state; the fork's commit subjects carry it as `FROMLIST(item-id): subject` (`bin/check-fork-tags.sh BASE REPO RANGE` finds one that disagrees). A workaround standing in for an upstream fault is marked `WORKAROUND(item-id)` in place and its place goes in the item's `--local-ref`; it ends when the item lands. Move an item on as the replies come (`ikb upstream-state --state accepted --reviewed-by "Name"`), never leave it as it was sent.
A page for people written whole by one query (its `md` column) is a composed page: `ikb composed-page --page docs/composed/NAME.md --query Q --about S --brief "..." [--param V]` records it, `ikb compose` writes every page from its query, and `ikb compose --check` (run it in CI after `tad canon`) fails when a page is not what its query writes - never a hand-kept loop; a base lists its pages in docs/composed/README.md, itself a composed page.
A value that comes from observing something - a version, a count, a state - is a field with the day it was observed and what it was observed from, or it is not stored and the query asks; a row never carries one without its age.
A decision never edited when it changes: a new one `--supersedes` it whole or `--amends` it in part, says who it binds (`--scope`) and the backlog item that carries it out (`--tracked-by`); `tad q decided` reads where each stands - superseded, in work, carried out, untracked - from that work.
<!-- idealkb:end -->
