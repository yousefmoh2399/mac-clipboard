# Security & Privacy

ClipVault is local-only by design:

- **No network.** The app makes no network requests. The only outbound
  action is the manual "Check for updates" button, which opens the
  GitHub Releases page in your browser.
- **No account, no tracking, no analytics.**
- **Secrets are skipped.** Items marked concealed/transient/auto-generated
  by password managers (`org.nspasteboard.*` types) are never recorded.
- **You control recording.** Pause anytime (⌘⇧P), exclude apps by bundle
  ID, cap image size, clear history (pinned items can be kept).
- **Storage** is plain files under
  `~/Library/Application Support/ClipVault/` — delete that folder to erase
  everything.
- **Accessibility permission** is optional and used only to synthesize ⌘V
  in the previous app after you pick an item.

Found a security issue? Please open a private report via GitHub Security
Advisories on this repository instead of a public issue.
