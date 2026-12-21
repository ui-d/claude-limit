# Miarka

A tiny macOS menu bar app that shows your current Claude subscription limits, and your ChatGPT (GPT / Codex) limits too.

The menu bar shows a labelled number per limit, for example `5h 27% · 7d 69% · Fable 52%`: how much you have used of your 5-hour session limit, your weekly limit, and any per-model weekly limit on your plan. With a ChatGPT plan signed in too, it switches to a compact form so it still fits beside the notch: `5h 27 · 7d 69 · Fable 52 | G 14 · 7`, where the numbers after `G` are your ChatGPT session and weekly usage in percent (`G 7d 1` if your plan has only a weekly limit). Click it for every limit on each plan, when each one resets, a refresh button and a "Launch at login" switch.

If only one of the two is signed in, the app shows just that one.

Website: https://ui-d.github.io/miarka/ (source in `docs/`)

> Unofficial. Not affiliated with or endorsed by Anthropic or OpenAI. It relies on undocumented endpoints that can change or disappear at any time.

The name is Polish for a measure or gauge. The app was called Claude Limit before; if you installed it under that name, quit and delete the old copy.

## Requirements

- macOS 14 or later
- Xcode or the Swift toolchain (Swift 5.10+) to build
- [Claude Code](https://claude.com/claude-code) installed and signed in with a Claude subscription (Pro or Max), and/or
- the [Codex CLI](https://github.com/openai/codex) signed in with a ChatGPT plan (`codex login`).

API-key billing is not covered for either.

## Install

```bash
git clone https://github.com/ui-d/miarka.git
cd miarka
./scripts/build-app.sh
cp -R "build/Miarka.app" /Applications/
open "/Applications/Miarka.app"
```

The app is ad-hoc signed and built on your own machine, so there is no download to trust and no Gatekeeper warning.

### Update

Run this in your `miarka` folder. It quits and removes the old app first: macOS can refuse to start a new version that was copied over the old one.

```bash
git pull
./scripts/build-app.sh
pkill -x ClaudeLimit
rm -rf "/Applications/Miarka.app"
cp -R "build/Miarka.app" /Applications/
open "/Applications/Miarka.app"
```

## How it works

1. It reads the Claude Code login from the macOS Keychain item `Claude Code-credentials`, through `/usr/bin/security` — the same way Claude Code reads it. The app never writes to the Keychain.
2. It calls `GET https://api.anthropic.com/api/oauth/usage` with that token, the endpoint behind `/usage` in Claude Code.
3. It refreshes every 2 minutes and whenever you open the dropdown.

The token is only ever sent to `api.anthropic.com`. Nothing is stored or sent anywhere else.

### GPT limits

1. It reads the Codex CLI login from `~/.codex/auth.json` (or `$CODEX_HOME/auth.json`), read-only.
2. It calls `GET https://chatgpt.com/backend-api/wham/usage` with that token and your ChatGPT account id, the endpoint behind `/status` in Codex.
3. The primary window is shown as the session limit and the secondary as the weekly one, plus any per-model limits. Some plans have only a weekly limit; it is then shown as weekly.

The ChatGPT token is only ever sent to `chatgpt.com`. The app never refreshes it: the Codex CLI renews its own login whenever you use it (its token lasts several days). If it has expired, the dropdown asks you to run `codex` once.

### Login renewal uses a little of your quota

Claude Code's access token expires after about 8 hours, and the CLI only renews it when it runs a prompt. When the stored token has expired, the app runs one minimal Haiku prompt through the `claude` CLI (`claude -p "Reply with: ok" --model haiku`) so that Claude Code renews its own login. It does this at most once every 15 minutes. If you use Claude Code regularly, the token stays fresh and this rarely happens.

## Command line

Print the limits once and exit:

```bash
"/Applications/Miarka.app/Contents/MacOS/ClaudeLimit" --print
```

```
Menu bar: 5h 27 · 7d 69 | G 14 · 7
Claude · Session (5h): 27% (resets in 3h 52m)
Claude · Weekly · All models: 69% (resets in 13h 52m)
GPT · Session (5h): 14% (resets in 4h 51m)
GPT · Weekly · All models: 7% (resets in 6d 8h)
```

## Development

```bash
swift test              # unit tests (Swift Testing)
./scripts/build-app.sh  # release build into build/Miarka.app
```

- `Sources/ClaudeLimitCore` — parsing and formatting, no I/O, fully unit tested
- `Sources/ClaudeLimit` — Keychain read, network call, SwiftUI menu bar UI (`Theme.swift` holds the colours shared with the website)
- `Resources/AppIcon.icns` — the app icon, rendered from `docs/icon.svg`

## License

[MIT](LICENSE)
