{
  pkgs,
  lib,
  nixvim,
  ...
}:
let
  lspDir = ./lsp;
  lspFiles = builtins.attrNames (builtins.readDir lspDir);
  lspNames = map (f: lib.removeSuffix ".lua" f) lspFiles;

  keymap = key: action: {
    mode = "n";
    inherit key action;
    options.silent = true;
  };
  luaKeymap = key: lua: keymap key { __raw = "function() ${lua} end"; };
in
{
  imports = [ nixvim.homeModules.nixvim ];

  programs.nixvim = {
    enable = true;
    defaultEditor = true;
    viAlias = true;
    vimAlias = true;
    withRuby = false;
    withPython3 = false;

    nixpkgs.source = pkgs.path;
    nixpkgs.config.allowUnfree = true;

    colorscheme = "retrobox";

    globals.mapleader = " ";

    opts = {
      number = true;
      relativenumber = true;
      wrap = false;
      showmatch = true;
      hidden = true;
      hlsearch = true;
      ignorecase = true;
      smartcase = true;
      incsearch = true;
      completeopt = "menu";
      autoindent = true;
      expandtab = true;
      shiftwidth = 4;
      smarttab = true;
      softtabstop = 4;
      cursorline = true;
      laststatus = 2;
      guicursor = "i:block";
      termguicolors = true;
      pumheight = 12;
      foldcolumn = "1";
      foldlevel = 99;
      foldlevelstart = 99;
      foldenable = true;
      fillchars = "eob: ,fold: ,foldopen:,foldsep: ,foldclose:";
      mouse = "";
      clipboard = "unnamed,unnamedplus";
    };

    keymaps = [
      (keymap "cf" ":!touch <cfile><cr>")
      (keymap "*" ''"syiw<Esc>: let @/ = @s<CR>:set hlsearch<CR>'')
      (keymap "<F1>" '':let @/ = ""<CR>'')

      (keymap "<C-f>" ":Neotree toggle<CR>")
      (keymap "<leader>b" ":Git blame<CR>")
      (keymap "<leader>gm" "/<<<<<<<\\|=======\\|>>>>>>><CR>")
      (keymap "<leader>gs" ":Gvdiffsplit<CR>")
      (keymap "<leader>d" ":lua require('trouble').toggle('workspace_diagnostics')<cr>")

      (luaKeymap "<leader>fw" "Snacks.picker.grep()")
      (luaKeymap "<leader>fW" "Snacks.picker.grep_word()")
      (luaKeymap "<leader>of" "Snacks.picker.files()")
      (luaKeymap "<leader>ob" "Snacks.picker.buffers()")
      (luaKeymap "<c-h>" "Snacks.picker.resume()")
      (luaKeymap "gi" "Snacks.picker.lsp_implementations()")
      (luaKeymap "gd" "Snacks.picker.lsp_definitions()")
      (luaKeymap "gr" "Snacks.picker.lsp_references()")
      (luaKeymap "gt" "Snacks.picker.lsp_type_definitions()")
    ];

    plugins = {
      web-devicons.enable = true;

      copilot-vim.enable = true;
      commentary.enable = true;
      fugitive.enable = true;

      snacks = {
        enable = true;
        settings = {
          bigfile.enabled = true;
          notifier.enabled = true;
          quickfile.enabled = true;
          statuscolumn.enabled = false;
          words.enabled = true;
          picker = {
            enabled = true;
            win.input.keys = {
              "<c-j>" = [
                "list_down"
                [
                  "i"
                  "n"
                ]
              ];
              "<c-k>" = [
                "list_up"
                [
                  "i"
                  "n"
                ]
              ];
            };
          };
        };
      };

      statuscol = {
        enable = true;
        settings = {
          relculright = true;
          segments = [
            {
              text = [ { __raw = "require('statuscol.builtin').foldfunc"; } ];
              click = "v:lua.ScFa";
            }
            {
              text = [ " %s" ];
              click = "v:lua.ScSa";
            }
            {
              text = [
                { __raw = "require('statuscol.builtin').lnumfunc"; }
                " "
              ];
              click = "v:lua.ScLa";
            }
          ];
        };
      };

      treesitter = {
        enable = true;
        highlight.enable = true;
        grammarPackages = with pkgs.vimPlugins.nvim-treesitter.builtGrammars; [
          bash
          css
          diff
          dockerfile
          elixir
          elm
          fish
          gitcommit
          html
          javascript
          json
          markdown
          python
          rust
          lua
          toml
          typescript
          vim
          nix
        ];
      };

      neo-tree = {
        enable = true;
        settings = {
          close_if_last_window = true;
          window.mappings."<C-f>" = false;
          filesystem = {
            follow_current_file.enabled = true;
            filtered_items.visible = true;
          };
          buffers.follow_current_file.enabled = true;
        };
      };

      gitsigns = {
        enable = true;
        settings.numhl = true;
      };

      fidget = {
        enable = true;
        settings.window.relative = "editor";
      };

      trouble = {
        enable = true;
        settings = {
          position = "bottom";
          height = 10;
        };
      };

      cmp = {
        enable = true;
        autoEnableSources = true;
        settings = {
          window = {
            completion.__raw = "require('cmp').config.window.bordered()";
            documentation.__raw = "require('cmp').config.window.bordered()";
          };
          snippet.expand = ''
            function(args)
              vim.fn["vsnip#anonymous"](args.body)
            end
          '';
          mapping = {
            "<C-k>" = "cmp.mapping.select_prev_item()";
            "<C-j>" = "cmp.mapping.select_next_item()";
            "<C-e>" = "cmp.mapping.close()";
            "<cr>" = "cmp.mapping.confirm({ select = true })";
          };
          sources = [
            { name = "nvim_lsp"; }
            { name = "vsnip"; }
            { name = "path"; }
            {
              name = "buffer";
              keyword_length = 2;
              max_item_count = 8;
            }
          ];
          formatting = {
            fields = [
              "abbr"
              "kind"
            ];
            format = ''
              function(_, vim_item)
                local max = 40
                local text = vim_item.abbr
                if text and #text > max then
                  text = text:sub(1, max) .. "..."
                end
                vim_item.menu = ""
                vim_item.abbr = text
                return vim_item
              end
            '';
          };
        };
      };

      cmp-nvim-lsp.enable = true;
      cmp-path.enable = true;
      cmp-buffer.enable = true;
      cmp-vsnip.enable = true;
    };

    extraPlugins = with pkgs.vimPlugins; [
      vim-vsnip
      rainbow_csv
      vim-fish
      stay-centered-nvim
    ];

    extraFiles = {
      "lua/utils.lua".source = ./lua/utils.lua;
    }
    // lib.listToAttrs (map (f: lib.nameValuePair "lsp/${f}" { source = lspDir + "/${f}"; }) lspFiles);

    extraConfigLuaPre = ''
      require("utils")
    '';

    extraConfigLua = ''
      require("stay-centered")
      vim.lsp.enable(${lib.generators.toLua { } lspNames})
      ${builtins.readFile ./extra.lua}
    '';

    extraPackages = with pkgs; [
      lua-language-server
      nil
      nixfmt
      taplo
      biome
      elixir-ls
      elmPackages.elm-language-server
      stylua
      tailwindcss-language-server
      python313Packages.python-lsp-server
      python313Packages.python-lsp-black
      haskellPackages.haskell-language-server
      ormolu
      vscode-langservers-extracted
      typescript-language-server
      yaml-language-server
      rust-analyzer
    ];
  };

  home.packages = [ pkgs.xclip ];
}
