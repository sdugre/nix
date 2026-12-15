# This file defines overlays
{ inputs, ... }: {

  # This one brings our custom packages from the 'pkgs' directory
  additions =
    final: _prev:
    import ../pkgs {
      pkgs = final;
      inherit (inputs) nvf;
    };

  # This one contains whatever you want to overlay
  # You can change versions, add patches, set compilation flags, anything really.
  # https://nixos.wiki/wiki/Overlays
  modifications = final: prev: {
    # example = prev.example.overrideAttrs (oldAttrs: rec {
    # ...
    # });

    paperless-ngx = prev.paperless-ngx.overrideAttrs (oldAttrs: {
      doCheck = false;
      doInstallCheck = false;
      disabledTests = (oldAttrs.disabledTests or [ ]) ++ [
        "test_barcodes"
        "test_consume_file"
        "test_management_consumer"
        "test_preprocessor"
        "test_concurrency"
      ];
    });

    # 2026-10-22: Temporarily skip the failing pyopenjtalk-plus test.
    python314 = prev.python314.override {
      packageOverrides = python-final: python-prev: {
        pyopenjtalk-plus = python-prev.pyopenjtalk-plus.overridePythonAttrs (old: {
          disabledTests = (old.disabledTests or [ ]) ++ [
            "test_run_njd_from_mecab_invalid_input_should_not_break_next_call"
          ];
        });
      };
    };

    python314Packages = final.python314.pkgs;

    # 2026-10-22: Temporary workaround for missing speechd in Calibre tests.
    calibre = prev.calibre.overrideAttrs (_old: {
      doCheck = false;
      doInstallCheck = false;
    });

    # 2026-12-14: Temp workaround for failing grain tests
    pythonPackagesExtensions = prev.pythonPackagesExtensions ++ [
      (pyFinal: pyPrev: {
        grain = pyPrev.grain.overridePythonAttrs (old: {
          doCheck = false;
        });
      })
    ];

  };

  stable-packages = final: _prev: {
    stablePkgs = import inputs.nixpkgs-stable {
      system = final.stdenv.hostPlatform.system;
      config.allowUnfree = true;
    };
  };

  pinned-packages2501 = final: _prev: {
    pinned2501 = import inputs.nixpkgs-pinned2501 {
      system = final.stdenv.hostPlatform.system;
      config.allowUnfree = true;
    };
  };

  pinned-packages = final: _prev: {
    pinned = import inputs.nixpkgs-pinned {
      system = final.stdenv.hostPlatform.system;
      config.allowUnfree = true;
    };
  };
}
