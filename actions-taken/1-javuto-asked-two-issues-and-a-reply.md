# 1. javuto asked for two issues; posted with a reply on #1294 (2026-12-11)

On 2026-12-11 at 21:33 UTC, javuto (osctrl's maintainer) replied on [jmpsec/osctrl#1294](https://github.com/jmpsec/osctrl/issues/1294#issuecomment-7635618424). He will take [grenudi/osctrl-arch](https://github.com/grenudi/osctrl-arch)'s `packaging/` and workflows into jmpsec/osctrl. He asked for one issue for each of the two problems #1294 mentioned under "Things I noticed while packaging".

What went out, all as grenudi, on the author's word:
- two issues: [#1303](https://github.com/jmpsec/osctrl/issues/1303) and [#1304](https://github.com/jmpsec/osctrl/issues/1304);
- two comments on javuto's packaging plans: [#1301](https://github.com/jmpsec/osctrl/issues/1301#issuecomment-7637858891) and [#1299](https://github.com/jmpsec/osctrl/issues/1299#issuecomment-7637859407);
- a reply on [#1294](https://github.com/jmpsec/osctrl/issues/1294#issuecomment-7638955908) naming both issues.

How it was done:
- **The issues and comments** were drafted by a builder session with Claude Code (Claude Opus 5.5). The comments came from a sweep of every open osctrl issue and PR on 2026-12-11; the drafts list the threads skipped and why.
- **The #1294 reply** was drafted by the Top Coordinator session and edited by the author.
- **Posting:** the author read every draft before it was posted. Each post was read back identical to its draft.
- **Below:** every text exactly as GitHub returns it (`gh api`, read on 2026-12-12), with its time in UTC.

## 1. Issue #1303

- Link: https://github.com/jmpsec/osctrl/issues/1303
- Posted: 2026-12-11T22:57:30Z
- Title: Add a flag to turn off the startup version check against stats.osctrl.net

````markdown
Follow-up to #1294, as asked there.

## What happens

At startup, `osctrl-tls` and `osctrl-api` each fetch `https://stats.osctrl.net/version_data.json` to compare their version with the suggested release. I could not find a flag or environment variable that turns this off.

On a host that can't reach the internet, each service logs an error at every start. Where the request is dropped, it waits 10 seconds first. Where DNS fails, the error comes at once. The services keep working: the check runs in its own goroutine and only logs.

With `--health-enabled`, `osctrl-api` also fetches the same URL for the health page, once at boot and then every 24 hours.

## Where it is in the code (v0.7.1)

- The URL and the 10-second timeout: [`pkg/version/version.go#L19-L22`](https://github.com/jmpsec/osctrl/blob/8921eea6adb4567882e117e95473f76aeb93b359/pkg/version/version.go#L19-L22). The request: [`#L38-L62`](https://github.com/jmpsec/osctrl/blob/8921eea6adb4567882e117e95473f76aeb93b359/pkg/version/version.go#L38-L62).
- `osctrl-tls`: [`checkLatestRelease`](https://github.com/jmpsec/osctrl/blob/8921eea6adb4567882e117e95473f76aeb93b359/cmd/tls/main.go#L176-L190), started every time at [`cmd/tls/main.go#L1074-L1075`](https://github.com/jmpsec/osctrl/blob/8921eea6adb4567882e117e95473f76aeb93b359/cmd/tls/main.go#L1074-L1075).
- `osctrl-api`: [`checkLatestRelease`](https://github.com/jmpsec/osctrl/blob/8921eea6adb4567882e117e95473f76aeb93b359/cmd/api/main.go#L283-L297), started every time at [`cmd/api/main.go#L2117-L2118`](https://github.com/jmpsec/osctrl/blob/8921eea6adb4567882e117e95473f76aeb93b359/cmd/api/main.go#L2117-L2118).
- The health page's fetch, only with `--health-enabled`: [`cmd/api/main.go#L467-L484`](https://github.com/jmpsec/osctrl/blob/8921eea6adb4567882e117e95473f76aeb93b359/cmd/api/main.go#L467-L484).

Neither call site checks a flag first, and `osctrl-tls --help` in 0.7.1 lists no option for it. The check was added in #786 (`osctrl-api`) and #788 (`osctrl-tls`).

## Steps to reproduce

1. Run `osctrl-tls` and `osctrl-api` 0.7.1 on a host with no outbound internet. In the Arch package, the units only allow localhost ([`osctrl-tls.service#L19-L20`](https://github.com/grenudi/osctrl-arch/blob/be256c71880157d22acd4647c3daf75a54b9089c/packaging/arch/osctrl-tls.service#L19-L20), [`osctrl-api.service#L20-L21`](https://github.com/grenudi/osctrl-arch/blob/be256c71880157d22acd4647c3daf75a54b9089c/packaging/arch/osctrl-api.service#L20-L21)).
2. Start both services.
3. Read their logs.

**What I saw:** "Checking for the latest release...", then an error 10 seconds later, at every start.

**What I expected:** a way to say "don't check", so a locked-down or air-gapped install starts without an outbound request and without an error in its log.

<details><summary>Journal from one start (2026-12-10)</summary>

```
Dec 10 16:43:58 grig osctrl-tls[2440]: 2026-12-10T16:43:58+01:00 INF main.go:178 > Checking for the latest release...
Dec 10 16:43:58 grig osctrl-api[2441]: 2026-12-10T16:43:58+01:00 INF main.go:285 > Checking for the latest release...
Dec 10 16:44:08 grig osctrl-tls[2440]: 2026-12-10T16:44:08+01:00 ERR main.go:181 > Error retrieving latest release information error="Get \"https://stats.osctrl.net/version_data.json\": context deadline exceeded"
Dec 10 16:44:08 grig osctrl-api[2441]: 2026-12-10T16:44:08+01:00 ERR main.go:288 > Error retrieving latest release information error="Get \"https://stats.osctrl.net/version_data.json\": context deadline exceeded"
```

The start on 2026-12-07 logged the same.

</details>

<details><summary>With no network at all, it fails at once (container, --network none, 2026-12-11)</summary>

```
{"level":"info","time":"2026-12-11T22:45:13Z","caller":"github.com/jmpsec/osctrl/cmd/tls/main.go:178","message":"Checking for the latest release..."}
{"level":"error","error":"Get \"https://stats.osctrl.net/version_data.json\": dial tcp: lookup stats.osctrl.net: Temporary failure in name resolution","time":"2026-12-11T22:45:13Z","caller":"github.com/jmpsec/osctrl/cmd/tls/main.go:181","message":"Error retrieving latest release information"}
```

</details>

## A suggestion

One possible shape, if it fits:

- a boolean flag such as `--version-check` (default `true`), with an environment variable like the other flags (for example `VERSION_CHECK=false`);
- when it is off, both `checkLatestRelease` calls and the health page's fetch are skipped, and one info line says the check is off.

A flag for the URL could also help mirrors, but turning it off is the part that matters for locked-down hosts. Happy to adjust to whatever fits osctrl's flags best.

<details><summary>How this was found</summary>

I found this with the help of Claude Code (Claude Opus 5.5), using an agent setup that is public as [ideal-agent](https://github.com/grenudi/ideal-agent), while packaging osctrl for Arch Linux in [grenudi/osctrl-arch](https://github.com/grenudi/osctrl-arch). I read and checked everything above myself before posting.

</details>
````

## 2. Issue #1304

- Link: https://github.com/jmpsec/osctrl/issues/1304
- Posted: 2026-12-11T22:57:31Z
- Title: `osctrl-cli --db query run` does not invalidate the query dispatch cache, so the query reaches the node up to 2 minutes later

````markdown
Follow-up to #1294, as asked there.

## What happens

When a query is started with `osctrl-cli --db query run`, the node gets it about 2 minutes later. A query started from the web UI or through `osctrl-api` reaches the node at its next check-in.

It looks like this comes from the query dispatch cache in Redis. When a node checks in and has no pending query, `osctrl-tls` stores "no queries pending" for that node, for 2 minutes. Creating a query clears that entry, but only if the `Queries` manager has the cache attached. `osctrl-tls` and `osctrl-api` attach it. `osctrl-cli` in `--db` mode does not. So after a CLI query, `osctrl-tls` keeps answering "nothing pending" until the entry expires.

## Where it is in the code (v0.7.1)

- The 2-minute TTL: [`pkg/queries/query-dispatch-cache.go#L29-L32`](https://github.com/jmpsec/osctrl/blob/8921eea6adb4567882e117e95473f76aeb93b359/pkg/queries/query-dispatch-cache.go#L29-L32). A cached "no queries pending" returns before the database is read: [`#L71-L73`](https://github.com/jmpsec/osctrl/blob/8921eea6adb4567882e117e95473f76aeb93b359/pkg/queries/query-dispatch-cache.go#L71-L73).
- Creating node queries clears the entries only when `q.Cache != nil`: [`pkg/queries/queries.go#L545-L549`](https://github.com/jmpsec/osctrl/blob/8921eea6adb4567882e117e95473f76aeb93b359/pkg/queries/queries.go#L545-L549).
- `osctrl-tls` attaches the cache: [`cmd/tls/main.go#L426-L430`](https://github.com/jmpsec/osctrl/blob/8921eea6adb4567882e117e95473f76aeb93b359/cmd/tls/main.go#L426-L430). `osctrl-api` does too: [`cmd/api/main.go#L541-L542`](https://github.com/jmpsec/osctrl/blob/8921eea6adb4567882e117e95473f76aeb93b359/cmd/api/main.go#L541-L542). Its query handler also clears the entries itself: [`cmd/api/handlers/queries.go#L302`](https://github.com/jmpsec/osctrl/blob/8921eea6adb4567882e117e95473f76aeb93b359/cmd/api/handlers/queries.go#L302).
- `osctrl-cli` in `--db` mode creates the manager without it: [`cmd/cli/main.go#L2531-L2533`](https://github.com/jmpsec/osctrl/blob/8921eea6adb4567882e117e95473f76aeb93b359/cmd/cli/main.go#L2531-L2533). `query run` then calls `CreateNodeQueries`: [`cmd/cli/query.go#L310`](https://github.com/jmpsec/osctrl/blob/8921eea6adb4567882e117e95473f76aeb93b359/cmd/cli/query.go#L310).

`carve run` in `--db` mode goes through the same call ([`cmd/cli/carve.go#L430`](https://github.com/jmpsec/osctrl/blob/8921eea6adb4567882e117e95473f76aeb93b359/cmd/cli/carve.go#L430)), so I think carves wait the same way. I only tested queries.

The `--db` flag's help already mentions a similar case for the environment cache ([`cmd/cli/main.go#L120`](https://github.com/jmpsec/osctrl/blob/8921eea6adb4567882e117e95473f76aeb93b359/cmd/cli/main.go#L120)), but not this one.

The cache came with #957. #990 fixed the same kind of missing clear for the console and the file explorer.

## Steps to reproduce

This is what the osctrl-arch CI runs ([`packaging/test/smoke.sh#L45-L55`](https://github.com/grenudi/osctrl-arch/blob/be256c71880157d22acd4647c3daf75a54b9089c/packaging/test/smoke.sh#L45-L55)):

1. Run `osctrl-tls`, `osctrl-api` and Redis (Valkey here), 0.7.1, with one `osqueryd` enrolled. `distributed_interval` is the default 60 seconds.
2. Let the node check in at least once with nothing pending. The key `osctrl:tls:query-dispatch:<node id>` is then `1`.
3. Start a query from the CLI:
   ```sh
   osctrl-cli --db query run --env local --uuid "$uuid" --query "SELECT version FROM osquery_info;"
   ```
4. Wait until `distributed_queries.executions` is above 0 for that query.

**What I saw:** in four CI runs, the answer came 2 minutes after the node enrolled, almost to the second.

**What I expected:** the answer within one `distributed_interval` (60 seconds), as when the query is started from the web UI.

<details><summary>CI timings: enrolled, then answered</summary>

From the smoke test's output in osctrl-arch CI ([47738920890](https://github.com/grenudi/osctrl-arch/actions/runs/47738920890), [47743447779](https://github.com/grenudi/osctrl-arch/actions/runs/47743447779), [47761098956](https://github.com/grenudi/osctrl-arch/actions/runs/47761098956), [48315109333](https://github.com/grenudi/osctrl-arch/actions/runs/48315109333)):

```
2026-12-07T03:01:30.9415148Z   ok  osqueryd enrolled as 1288077c47f5 (D937AF61-DEF6-4174-9AE9-D9D1DC2161F2)
2026-12-07T03:03:30.7003568Z   ok  the on-demand query was answered

2026-12-07T03:43:31.2477248Z   ok  osqueryd enrolled as 8736945146e6 (67B35C01-CE73-4A36-BAFD-8B12A793EA75)
2026-12-07T03:45:30.5644983Z   ok  the on-demand query was answered

2026-12-07T06:12:37.5912267Z   ok  osqueryd enrolled as f3bf3588301d (9C0A095C-BB21-4E24-A13A-52B9A9F46E06)
2026-12-07T06:14:37.4895255Z   ok  the on-demand query was answered

2026-12-09T13:47:43.4686079Z   ok  osqueryd enrolled as f21783cd91b6 (EC22F312-AC7C-B6DE-9EE3-5A40EB3F89C6)
2026-12-09T13:49:43.6189963Z   ok  the on-demand query was answered
```

The query is started right after "enrolled". The test checks once a second.

</details>

<details><summary>The cache entry on a running install</summary>

On an idle node, read from Valkey on 2026-12-11:

```
osctrl:tls:query-dispatch:1 = 1 ttl 74
```

</details>

## A suggestion

Two possible ways, whichever fits better:

- `osctrl-cli --db` connects to Redis too (when it is configured) and attaches the same `QueryDispatchCache`, so `CreateNodeQueries` clears the entries as it does in `osctrl-api`.
- Or, if the CLI should stay database-only, the `--db` help could mention this delay, as it does for the environment cache. `--query-dispatch-ttl` / `QUERY_DISPATCH_TTL` on `osctrl-tls` ([`pkg/config/flags.go#L107-L112`](https://github.com/jmpsec/osctrl/blob/8921eea6adb4567882e117e95473f76aeb93b359/pkg/config/flags.go#L107-L112)) can shorten the wait meanwhile.

<details><summary>How this was found</summary>

I found this with the help of Claude Code (Claude Opus 5.5), using an agent setup that is public as [ideal-agent](https://github.com/grenudi/ideal-agent), while packaging osctrl for Arch Linux in [grenudi/osctrl-arch](https://github.com/grenudi/osctrl-arch). I read and checked everything above myself before posting.

</details>
````

## 3. Comment on #1301

- Link: https://github.com/jmpsec/osctrl/issues/1301#issuecomment-7637858891
- Posted: 2026-12-11T22:57:35Z

````markdown
Two timings from the osctrl-arch test that matter for steps 3 and 5:

- **Step 3, the on-demand query.** If the job starts the query with `osctrl-cli --db query run` (as osctrl-arch's [`smoke.sh#L51`](https://github.com/grenudi/osctrl-arch/blob/be256c71880157d22acd4647c3daf75a54b9089c/packaging/test/smoke.sh#L51) does), the node gets it only after the query dispatch cache entry expires: about 120 seconds in each of four CI runs. That's #1304. The test waits up to 240 seconds for it ([`#L54`](https://github.com/grenudi/osctrl-arch/blob/be256c71880157d22acd4647c3daf75a54b9089c/packaging/test/smoke.sh#L54)). Starting the query through `osctrl-api` should avoid the wait, because the API clears the cache entry ([`cmd/api/handlers/queries.go#L302`](https://github.com/jmpsec/osctrl/blob/8921eea6adb4567882e117e95473f76aeb93b359/cmd/api/handlers/queries.go#L302)). I haven't timed that path.
- **Step 5, "nothing is left running".** `systemctl disable --now osctrl.target` returned while the services were still stopping. A check right after it saw them still active, so the test polls for up to 30 seconds ([`smoke.sh#L58-L60`](https://github.com/grenudi/osctrl-arch/blob/be256c71880157d22acd4647c3daf75a54b9089c/packaging/test/smoke.sh#L58-L60)).

<details><summary>How this was found</summary>

I found this with the help of Claude Code (Claude Opus 5.5), using an agent setup that is public as [ideal-agent](https://github.com/grenudi/ideal-agent), while packaging osctrl for Arch Linux in [grenudi/osctrl-arch](https://github.com/grenudi/osctrl-arch). I read and checked everything above myself before posting.

</details>
````

## 4. Comment on #1299

- Link: https://github.com/jmpsec/osctrl/issues/1299#issuecomment-7637859407
- Posted: 2026-12-11T22:57:36Z

````markdown
On sharing the units: three things in osctrl-arch's units are Arch's own.

- **`osctrl-initdb.service`** runs `initdb` into `/var/lib/postgres/data` ([`osctrl-initdb.service#L4-L12`](https://github.com/grenudi/osctrl-arch/blob/be256c71880157d22acd4647c3daf75a54b9089c/packaging/arch/osctrl-initdb.service#L4-L12)). Arch's `postgresql` package doesn't create a cluster, so this step does. Debian's package creates one when it is installed, so a DEB build can leave the unit out. The target only `Wants=` it ([`osctrl.target#L11`](https://github.com/grenudi/osctrl-arch/blob/be256c71880157d22acd4647c3daf75a54b9089c/packaging/arch/osctrl.target#L11)), so leaving it out doesn't break the target.
- **`osctrl-web.service`** calls `/usr/bin/nginx` ([`#L14-L16`](https://github.com/grenudi/osctrl-arch/blob/be256c71880157d22acd4647c3daf75a54b9089c/packaging/arch/osctrl-web.service#L14-L16)). On Debian and Ubuntu, nginx is `/usr/sbin/nginx`.
- **`osctrl-migrate.service`** is `After=valkey.service` ([`#L3`](https://github.com/grenudi/osctrl-arch/blob/be256c71880157d22acd4647c3daf75a54b9089c/packaging/arch/osctrl-migrate.service#L3)). On Debian and Ubuntu, Redis runs as `redis-server.service`. systemd ignores `After=` on a unit that doesn't exist, without an error. So this one wouldn't fail in a test; it would only lose the ordering.

<details><summary>How this was found</summary>

I found this with the help of Claude Code (Claude Opus 5.5), using an agent setup that is public as [ideal-agent](https://github.com/grenudi/ideal-agent), while packaging osctrl for Arch Linux in [grenudi/osctrl-arch](https://github.com/grenudi/osctrl-arch). I read and checked everything above myself before posting.

</details>
````

## 5. Reply on #1294

- Link: https://github.com/jmpsec/osctrl/issues/1294#issuecomment-7638955908
- Posted: 2026-12-11T23:39:42Z

````markdown
Thank you!

I've opened the two separately, as you asked:

- #1303: the version check against stats.osctrl.net
- #1304: `osctrl-cli --db query run` and the query dispatch cache

I'll keep watching this issue. Give me a ping if you need any help. When you're ready to take over, let me know here, and I'll archive [grenudi/osctrl-arch](https://github.com/grenudi/osctrl-arch) and put a link to the packages here at the top of its README, so anyone who finds it is sent to the right place.
````

## The author's words

The author's turns about this round, as said, kept as they were logged in grenudi/osctrl-arch (which had no tad base) before this round moved here on 2026-12-22. They carry their dates, not their moments, so they are not turn rows:

1. (2026-12-11, on javuto's reply on jmpsec/osctrl#1294, which asks for two separate issues: the startup version check against stats.osctrl.net with a flag to turn it off, and `osctrl-cli --db query run` not clearing osctrl-tls's "no query pending" cache) "can we bring back the agent who has this context "The two issues: I can have both drafted from what osctrl-arch recorded about these problems, with evidence and steps to reproduce, for you to read before anything is posted, as we did for KeePassDX." so he can compose the issues properly and come back to us with them in .md . properly done in clean way, with similar collapsed note about how it was done like we did for keepassdx but without keepass regards ? written with the same care and detail we did in keepass, so we do not sound like experts and all that we reffer to has clear links, collapsable exerpts/quotes where needed and so on ?"

2. (2026-12-11) "also can you compose a reply for the osctrl issue that we will keep the issue on the watch, asking to please post something when they are ready to take over the packaging so we will archive our repo and provide a link to upstream packaging in the archived repo ? and come back to me with the draft, no need to spawn it in zed ill use claude code default preview for it"

3. (2026-12-11, about lighthouse) "it will do the sweep of osctrl issues to make sure its not duplicating them, and also if it spots some easy fix like we did with keepass it can suggest them too, with a proper collapsed how it was done ?"

4. (2026-12-11, on the two osctrl draft files in the notes folder) "we can add them as actions-taken log folder like we did for keepass, but later, after we see the draft"

5. (2026-12-11, on the drafts) "ok, post these two \"The two issues javuto asked for: osctrl-issues-2026-12-11.md / The two optional comments (#1301, #1299): osctrl-comments-2026-12-11.md\" properly and come back to me with links. then we adjust this one with actual links \"The jmpsec/osctrl#1294 reply, which goes out last: osctrl-1294-reply-draft.md\""
   Posted by the Top 2026-12-11: issues #1303, #1304; comments on #1301 (issuecomment-7637858891), #1299 (issuecomment-7637859407); each read back identical to its draft.

6. (2026-12-12, after edits to the #1294 reply: just "Thank you!", the issues one per line, no condition) "ok, lets post the comment"
   Posted by the Top: https://github.com/jmpsec/osctrl/issues/1294#issuecomment-7638955908, read back identical.

7. (2026-12-12, on saving the osctrl posts into osctrl-arch actions-taken/ now) "Yes, save them"
