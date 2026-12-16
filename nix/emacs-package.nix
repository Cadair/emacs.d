{pkgs, emacs-overlay}: let
  emacsPkgs = pkgs.extend emacs-overlay.overlays.emacs;
  melpaPkgs = pkgs.extend emacs-overlay.overlays.package;
in
(emacsPkgs.emacsWithPackagesFromUsePackage {
  # Your Emacs config file. Org mode babel files are also
  # supported.
  # NB: Config files cannot contain unicode characters, since
  #     they're being parsed in nix, which lacks unicode
  #     support.
  config = ../init.org;

  # Whether to include your config as a default init file.
  # If being bool, the value of config is used.
  # Its value can also be a derivation like this if you want to do some
  # substitution:
  #   defaultInitFile = pkgs.substituteAll {
  #     name = "default.el";
  #     src = ./emacs.el;
  #     inherit (config.xdg) configHome dataHome;
  #   };
  defaultInitFile = true;

  # Package is optional, defaults to pkgs.emacs
  package = pkgs.emacs-pgtk;

  # By default emacsWithPackagesFromUsePackage will only pull in
  # packages with `:ensure`, `:ensure t` or `:ensure <package name>`.
  # Setting `alwaysEnsure` to `true` emulates `use-package-always-ensure`
  # and pulls in all use-package references not explicitly disabled via
  # `:ensure nil` or `:disabled`.
  # Note that this is NOT recommended unless you've actually set
  # `use-package-always-ensure` to `t` in your config.
  alwaysEnsure = true;

  # For Org mode babel files, by default only code blocks with
  # `:tangle yes` are considered. Setting `alwaysTangle` to `true`
  # will include all code blocks missing the `:tangle` argument,
  # defaulting it to `yes`.
  # Note that this is NOT recommended unless you have something like
  # `#+PROPERTY: header-args:emacs-lisp :tangle yes` in your config,
  # which defaults `:tangle` to `yes`.
  alwaysTangle = true;

  # Optionally provide extra packages not in the configuration file.
  # This can also include extra executables to be run by Emacs (linters,
  # language servers, formatters, etc)
  extraEmacsPackages = epkgs: with pkgs; let
    gitEmacs = { pname, owner, version, rev, hash, repo ? pname, packageRequires ? [ ] }:
      epkgs.trivialBuild {
        inherit pname version packageRequires;
        src = fetchFromGitHub { inherit owner repo rev hash; };
      };
  in [
    # Extra emacs packages not in use-package directives
    epkgs.treesit-grammars.with-all-grammars
    # Pull in new version with #150 fixed
    melpaPkgs.emacsPackages.base16-theme
    (gitEmacs {
      pname = "combobulate";
      owner = "mickeynp";
      version = "20260921";
      rev = "f7ea37b7ed5a463781a4b7122e4563f1c0fdc90f";
      hash = "sha256:1qdlmgp59mxdx8iy736086kmpvzfblfhq388w04yp2qng1klap66";
    })
    (gitEmacs {
      pname = "ox-reveal";
      owner = "Cadair";
      repo = "org-reveal";
      version = "20250605";
      rev = "5e2980755b3c794d9beb9dca73e2f2dce06c2390";
      hash = "sha256:01yiwdkybdglsd75x6lrvghn0gp6bnn1dzc7rh0k6y7kkj9nr6in";
    })
    (epkgs.trivialBuild {
      pname = "org-clock-waybar";
      version = "20260415";
      src = fetchgit {
        url = "https://gitea.polonkai.eu/gergely/org-clock-waybar.git";
        rev = "36544be31d635609f511c91a4ca2fdb0c4ac34da";
        hash = "sha256:1brf5z9317vrzi5iylhj5nshcwb4w87zhavc325y6cway8s9c795";
      };
    })
    (gitEmacs {
      pname = "org-clock-float";
      owner = "Cadair";
      version = "20261210";
      rev = "fe36c68205572d1316646cca4b082ce11681a62b";
      hash = "sha256:0j5k4mnppccpxpxjhg4igwgdicw2b483138zyflcl6c5fgmw4wf8";
      packageRequires = [ epkgs.request ];
    })
    # Other packages / tools used by emacs
    ## Core Tools
    git
    ripgrep
    fd
    # Spelling
    (hunspell.withDicts (d: [ d.en_GB-ise ]))
    ## Python LSPs
    ty
    python314Packages.python-lsp-server
    python314Packages.pylsp-mypy
    ## DAP
    python314Packages.debugpy
    ## Python Linters / Tools
    python314Packages.ruff
    python314Packages.debugpy
    # Other LSPs
    ## Nix
    nixd
    nixfmt
    ## YAML
    yaml-language-server
    ## Ansible
    ansible-language-server
    ansible-lint
    ansible
    ## Language
    harper
    ## zig
    zls
    # Other Tools
    ## rust
    rust-analyzer
    ## mermaid
    mermaid-cli
    ## gh for consult-gh
    gh
  ];

  # Optionally override derivations.
  override = final: prev: {
    ranger = prev.ranger.overrideAttrs (old: {
      packageRequires = (old.packageRequires or [ ]) ++ [ final.hydra ];
    });
  };
}).overrideAttrs (old: {
  # let `nix run` find bin/emacs instead of the wrapper name
  meta = (old.meta or { }) // { mainProgram = "emacs"; };
})
