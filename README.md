# Ben Mezger's `.dotfiles`
My personal dotfiles.

You will find my `dotfiles` in the
[`chezmoi`](https://github.com/benmezger/dotfiles/tree/main/chezmoi)
directory.

## Requirements

- [Chezmoi](http://chezmoi.io/)
- Arch Linux or MacOS

## Installation

**⚠️ Note:** _If you're not me, you won't have access to my 1Password
account. To prevent chezmoi from applying files with secrets, answer
`false` to the `secrets` prompt, or pass `--promptBool secrets=false`.
Otherwise chezmoi will fail when attempting to connect to my 1Password
account ¯\\\_(ツ)\_/¯._

```shell
chezmoi init --promptBool secrets=false https://github.com/benmezger/dotfiles.git -S ~/dotfiles
```

I recommend using my `.dotfiles` as a reference rather than applying
them directly. They contain many personal configurations that may not
suit your setup, and some depend on specific files, packages, and
directory structures (e.g. org-mode files in Emacs).

## Applying changes
Use `chezmoi` to apply the dotfiles:

``` shell
chezmoi apply -v
```

## Configuration

`chezmoi init` prompts once for each setting and stores the answer in
`~/.config/chezmoi/chezmoi.yaml` and later runs reuse it:

- `minimal`: install the minimal version of the dotfiles (implies
  `secrets=false`).
- `secrets`: enable 1Password integration.
- `workconf`: enable work-related configurations (e.g., work email).
- `laptop_mode`: running on a laptop and not a desktop.

Answers can be given up front, e.g. `chezmoi init --promptBool
minimal=true`. To change a stored answer, run `chezmoi init --prompt`
or edit `~/.config/chezmoi/chezmoi.yaml`.

## Troubleshooting

### Chezmoi is not reloading the configuration

Run `chezmoi init <dotfiles-path>` again. This will reload the
configuration by regenerating [chezmoi.yaml](.chezmoi.yaml.tmpl) in
`$HOME/.config/chezmoi/chezmoi.yaml`.

## Screenshots

### macOS

![](./static/osx-screenshot.png)

### Arch Linux

![](./static/arch-screenshot.png)

### Weechat IRC

![](./static/weechat.png)

### Emacs

![](./static/emacs.png)

## Contributing

1. Feel free to contribute and/or report any issues.
