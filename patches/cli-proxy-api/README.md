# CLIProxyAPI suspend patch

`suspend-aware.patch` is applied to CLIProxyAPI 7.3.16 from the pinned
`llm-agents` input. It keeps an expired-but-refreshable OAuth credential
selectable, so the first request after a resume triggers a refresh instead of
failing with no available credential.

Upstream now solves the other half of this problem itself: `maxRefreshTimerWait`
in `sdk/cliproxy/auth/auto_refresh_loop.go` clamps the refresh timer to 30s so a
deadline missed during suspend is noticed shortly after resume. The local
`CLOCK_BOOTTIME` timerfd implementation this patch used to carry was dropped at
7.3.16 as redundant. `authHasRefreshCredential` is upstream, but
`isAuthBlockedForModel` in `selector.go` still does not consult it — that single
guard is all this patch changes.

The package runs `go test ./sdk/cliproxy/auth` after applying the patch. The two
selector tests and the execute-path test in this patch fail without the
`selector.go` change, so the check will catch the day upstream fixes it. Update
the pinned input and this patch together.
