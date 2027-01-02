# Configure Zen reproducibly

Zen reads Firefox's enterprise policies, so what every new profile should have is in a file in the image, [`packages/zen-browser/policies.json`](../../packages/zen-browser/policies.json). It turns off Zen's own password manager, lets the sidebar open from the left edge in full screen and installs the extensions kiln comes with from addons.mozilla.org, which also updates them.

## Change it

- **An extension:** add an entry under `ExtensionSettings`, keyed by the add-on's ID. `curl -s https://addons.mozilla.org/api/v5/addons/addon/SLUG/ | jq -r .guid` prints the ID for the add-on at `addons.mozilla.org/firefox/addon/SLUG`. `normal_installed` lets the owner disable it but not remove it; `force_installed` allows neither.
- **A preference:** add it under `Preferences`. `"Status": "default"` lets the owner change it in `about:config`. `browser.fullscreen.autohide` is off because it moves the sidebar off the top of the screen, where compact mode can't slide it in. With compact mode off, the sidebar stays visible in full screen.
- **A setting:** Mozilla lists the policies in its [policy templates](https://mozilla.github.io/policy-templates/).

Try a change on a device before building it. Zen uses `/etc/zen/policies/policies.json` instead of the image's file, not merged with it, whenever it exists:

```bash
sudo install -Dm644 packages/zen-browser/policies.json /etc/zen/policies/policies.json
```

Restart Zen, and check `about:policies`, whose Errors tab names what it couldn't read. Remove the file afterwards, or it hides every later change to the image's.

## Change its colours

[`kiln.css`](../../packages/zen-browser/kiln.css) gives Zen the colours of the [design language](../design-language.md), light and dark. Zen loads it over every profile at startup, through `kiln.js` and `kiln.cfg` beside it. It sets Zen's own CSS variables, so after a Zen update look at the window, the address bar and the settings in both modes.

To try a change, copy the file into the profile's `chrome` folder (`about:support` names the profile) as both `userChrome.css` and `userContent.css`, turn on `toolkit.legacyUserProfileCustomizations.stylesheets` in `about:config`, and restart Zen. Remove both copies afterwards.

## What policies don't cover

- **Settings inside extensions.** An extension takes them from policy (`3rdparty`) only if it was written to; uBlock Origin is. Dark Reader, Stylus and Vimium C export and import theirs from their own options pages.
- **Workspaces, gradients and layout**, and any preference the `Preferences` policy doesn't allow. Those are the owner's taste, so they belong in the dotfiles, as a `user.js` in the profile ([ADR 0004](../adrs/0004-dotfiles-own-the-developer-environment.md)).
- **Sign-ins**, 1Password's included.
