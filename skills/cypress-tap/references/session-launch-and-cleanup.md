# Launching and cleaning up a headless session

If you start `cypress open`, you own it: run it headless in the background, track its pids, and
stop it when you are done. The commands below are for macOS and Linux. On Windows, do not
self-start: ask the user to open a session (or attach to one they own) and never stop it.

An interrupted or cancelled turn can leave this detached tree running, because the harness
killing your shell does not reap it. Stop is therefore mandatory on every exit path, including
failure and early abort.

## Launch

`--headless` needs `--e2e` or `--component` and a browser (`--browser` or `defaultBrowser`).
Add `--project <target path>` whenever the shell's working directory is not the target project
(without it, `open` uses the current directory), and always if Cypress is installed globally
(not `--global`). Headless open shipped in Cypress 16.4.0 (cypress#35376). If
`npx --no-install cypress open --help` does not list `--headless`, the installed Cypress is
older. Tell the user, and either ask them to open a session for you or, only with their
explicit OK, run a headed `cypress open` the same way (drop `--headless`; expect a window).

Note the existing session pids first so you can tell yours apart, then launch in the background
(a foreground `open` never returns). `set -m` gives the launch its own process group, whose id
is the launch pid, so the whole tree (npx, the Cypress CLI, the app, and its browser) can be
stopped with one signal. Run it under `bash -c` as shown: non-interactive zsh (the default
shell for many agent tools on macOS) rejects `set -m`. Do not add `--detached`: it moves the app
into a process group of its own, outside the one you will stop. Run the whole block below as
**one** shell call so `$LOG` is still set on the launch line. Use your testing type in the flag:

```bash
npx --no-install cypress tap sessions
LOG="$(mktemp -t cypress-open.XXXXXX)"
bash -c 'set -m; nohup npx --no-install cypress open --headless --e2e --browser electron > "$1" 2>&1 & echo "launch pid (= process group): $!  log: $1"' _ "$LOG"
```

If the spec uses `cy.puppeteer()` for anything Electron lacks (opening pages or browser
contexts, screenshotting other tabs, or a popup's `window.opener`), replace `electron` with
another Chromium-family browser that is installed (`npx --no-install cypress info` lists them)
and allowed by the spec's `browser` option: usually `chrome`, `chromium`, or `edge`, or Chrome
for Testing under the name `cypress info` reports. Headed Google Chrome 137+ fails to launch
with the plugin registered, so for any headed launch (the user asks to watch, or the pre-16.4.0
fallback above) pick Chromium, Edge, or Chrome for Testing instead.

Wait (bounded, polling every couple of seconds) for a new pid to appear in `tap sessions` for
your project and testing type. That is your **session pid**: pass `--session <session pid>` on
every call from now on. Keep both the launch pid and the session pid in your notes, since each
shell call is fresh. Then poll `tap status --session <session pid>` until it reaches
`spec not selected`. If more than one new pid matches (the user may have opened one meanwhile),
ask the user which is yours rather than guessing.

If it never becomes ready, or `status` reports `error`, read the log, stop the launch (below),
and report the failure.

## Stop

Before your final answer, and on any failure, stop the whole process group you launched. Use
the **launch pid** here, with the leading `-` that targets the group. Your notes can go stale
after a summary or resume, and a reused pgid would hit unrelated processes, so the block only
signals the group if it still contains a Cypress process. Run it as **one** shell call:

```bash
LP=<launch pid>
grp() { ps -axo pgid=,pid=,command= | awk -v g="$LP" '$1==g'; }
if grp | grep -qi cypress; then
  kill -TERM -- "-$LP"
  for i in 1 2 3 4 5; do [ -z "$(grp)" ] && break; sleep 1; done   # let Cypress shut down
  [ -n "$(grp)" ] && kill -KILL -- "-$LP"   # same group: a live group's id is not reused
  sleep 1; grp                              # expect no output
else
  echo "group $LP has no Cypress process; not signalling it"
fi
rm -f "<log>"
```

Confirm with the `ps` group listing, not `tap sessions`: a session that failed to load (for
example a broken config) can be missing from `tap sessions` while its processes still run.

If the group check fails but your session pid is still listed in `tap sessions`, stop that pid
instead, applying the same check since it comes from the same notes:

```bash
SP=<session pid>
if ps -o command= -p "$SP" | grep -qi cypress; then
  kill "$SP"; sleep 3
  ps -o command= -p "$SP" | grep -qi cypress && kill -9 "$SP"
fi
```

Never stop a session you did not start; it may be the user's. If `tap sessions` shows one you
cannot account for, tell the user rather than killing it. Stop any dev server you started too.
