{
  lib,
  buildGoModule,
  fetchFromGitHub,
  nix-update-script,
}:

buildGoModule (finalAttrs: {
  pname = "kula";
  version = "0.22.0";
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "c0m4r";
    repo = "kula";
    tag = finalAttrs.version;
    hash = "sha256-r0gbsIHrrb07cpAyIsu5AiUUs/DQpMeAtqFtl6Tjru0=";
  };

  vendorHash = "sha256-lcg9VOYHiwQdTpsWL73z4QOvpEbgvAnpt8+1zaWsKaU=";

  ldflags = [ "-s" ];

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Lightweight, self-contained Linux® server monitoring tool";
    homepage = "https://github.com/c0m4r/kula";
    changelog = "https://github.com/c0m4r/kula/blob/${finalAttrs.src.rev}/CHANGELOG.md";
    license = lib.licenses.agpl3Only;
    maintainers = with lib.maintainers; [ alinnow ];
    mainProgram = "kula";
  };
})
