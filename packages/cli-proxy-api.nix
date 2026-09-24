{
  pkgs,
  llmAgents,
}:

llmAgents.packages.${pkgs.stdenv.hostPlatform.system}.cli-proxy-api.overrideAttrs (old: {
  patches = (old.patches or [ ]) ++ [ ../patches/cli-proxy-api/suspend-aware.patch ];

  # The upstream package only checks cmd/server. Exercise every path changed
  # by the suspend-aware refresh patch whenever this derivation is rebuilt.
  # These tests fail without the selector.go guard, so this check also tells us
  # when upstream has fixed it and the patch can be dropped.
  postCheck = (old.postCheck or "") + ''
    go test ./sdk/cliproxy/auth
  '';
})
