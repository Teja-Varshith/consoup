# Banner artwork

Seven constitutional motifs, drawn as flat white SVGs so they sit on any banner
gradient without being re-tinted:

| File | `art` value in Firestore |
| --- | --- |
| `chakra.svg` | `chakra` — the 24-spoke Ashoka wheel |
| `scroll.svg` | `scroll` — sealed parchment scroll |
| `scales.svg` | `scales` — scales of justice |
| `pillars.svg` | `pillars` — a pillared civic facade |
| `book.svg` | `book` — an open bound volume |
| `gavel.svg` | `gavel` — gavel and sound block |
| `quill.svg` | `quill` — quill and inkwell |

To swap one out for art you found elsewhere, overwrite the file keeping the same
name — nothing else needs to change. Anything in this folder is bundled
automatically; the `assets:` block in `pubspec.yaml` declares the whole
directory.

> The **State Emblem of India** (the Lion Capital) is deliberately absent. Its
> use is restricted by the State Emblem of India (Prohibition of Improper Use)
> Act, 2005, so it must not be used as app decoration.

## Authoring a banner in Firebase

Collection `home_banners`, one document per slide. Every field is optional
except `title` — a document with no title is skipped.

```json
{
  "title": "Know Your Fundamental Rights",
  "subtitle": "Articles 12–35, explained in plain language.",
  "ctaLabel": "Start reading",
  "ctaRoute": "/",
  "palette": "chakra",
  "backdrop": "newsprint",
  "art": "scroll",
  "artAsset": null,
  "artUrl": null,
  "order": 0,
  "active": true
}
```

- `palette` — `chakra` · `saffron` · `seal` · `ink` · `plum`
- `backdrop` — the watermark: `newsprint` · `rays` · `rings` · `none`
- `art` — one of the seven names in the table above
- `artAsset` — a bundled file (`assets/images/banner/…`), overrides `art`
- `artUrl` — a remote image, `.svg` included; overrides both
- `ctaRoute` — must be a route the app actually serves (see `AppRoute.known` in
  `lib/routes.dart`). Anything else, or `null`, makes the CTA say the section is
  still being built rather than navigating into an error page.
- `order` — ascending sort key
- `active` — set `false` to retire a banner without deleting it. A missing
  `active` field counts as visible.

Any unrecognised `palette`, `backdrop` or `art` value falls back to a default
instead of breaking the banner, so a typo in the console is never fatal.

While the collection is empty — or unreachable — the carousel renders the three
bundled banners in `HomeBanner.defaults`. Those are a safety net, not the
content: as soon as `home_banners` has documents they replace the defaults
entirely, live, with no app restart.

Three starter documents are already seeded: `landmark_judgments`, `preamble`
and `fundamental_duties`. Edit them in the console and the app updates while
it is open.
