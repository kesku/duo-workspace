---
name: Duo Workspace
description: Native utility controls with compact rows and clear hierarchy
colors:
  accent-light: "#155CC0"
  accent-dark: "#83B3FA"
typography:
  page-title:
    fontFamily: "system-ui"
    fontWeight: 600
  section-title:
    fontFamily: "system-ui"
    fontWeight: 600
  body:
    fontFamily: "system-ui"
    fontWeight: 400
  preferred-action:
    fontFamily: "system-ui"
    fontWeight: 600
rounded:
  section: "10pt"
  detail: "12pt"
spacing:
  tight: "4pt"
  label: "8pt"
  section-heading: "10pt"
  row: "12pt"
  group: "16pt"
  page: "24pt"
components:
  host-section:
    rounded: "{rounded.section}"
    padding: "{spacing.group}"
  host-detail:
    rounded: "{rounded.detail}"
    padding: "{spacing.page}"
  workspace-action:
    typography: "{typography.body}"
    padding: "4pt 0"
---

# Design System: Duo Workspace

## Overview

Duo uses native SwiftUI navigation and input controls on each platform. The Mac host groups utility settings beside a persistent sidebar. The phone keeps its navigation stack and presents workspaces as rows beneath each saved Mac.

This system covers the Mac host and the iPhone library/settings. The streamed desktop, fold geometry and keyboard ownership retain their existing behavior.

## Colors

The light and dark accent tokens come from both apps' `AccentColor` assets. Use the accent for primary actions and the preferred workspace icon. Keep secondary icons and explanatory text in native secondary or tertiary foreground styles.

Native background, sidebar, separator and text colors follow the system appearance. Do not replace these semantic colors with fixed black, white or gray values copied from a screenshot. `HostSection` uses quaternary fill at 0.45 opacity; the detail panel uses the native background and separator color at 0.35 opacity.

## Typography

Use system text styles rather than fixed display fonts. Page headings and the library empty-state title use semibold `title2`. Section headings and Mac names use `headline`. Addresses use `subheadline`; guidance and version metadata use `caption`. Workspace action labels use the inherited body style, with semibold weight for the preferred action.

Let labels wrap. Keep the Mac identity's vertical arrangement at accessibility text sizes. Use monospaced text only for existing verification codes and device identifiers.

## Layout

All measurements are native points. The frontmatter records shared spacing and corner values, not a CSS layout contract.

The host uses `NavigationSplitView` with a sidebar range of 170 to 240 points and an ideal width of 190. The window defaults to 820 × 620, with a 640 × 440 minimum. The detail area has a 410-point minimum width, scrolls vertically and limits content to 760 points. Its page padding and section gaps use `spacing.page`; the panel is inset from the trailing and bottom edges.

The iPhone library and settings use native lists/forms with 16-point section spacing and inline navigation titles. Saved Mac rows separate identity from launch actions with a divider. Launch actions fill the available width, have a 44-point minimum content height plus vertical padding, and allow multiline text. The symbol column is 24 points wide. Keep these controls within the existing local safe areas.

## Elevation & Depth

Use tonal separation and a fine panel boundary. The custom host components add no shadows. Native buttons, sheets and navigation keep the operating system's rendering, focus and pressed states.

## Shapes

Host sections and detail panels use the two rounded tokens above. iPhone grouped containers and native control shapes remain system-owned. Avoid applying the host panel shape to streaming content or keyboard controls.

## Components

- **Sidebar:** a native selectable list with SF Symbols, localized page labels and a bottom version/Hide to Menu Bar area.
- **Host section:** a secondary headline above a padded tonal group. Group related controls; keep the page title outside the section.
- **Primary action:** native bordered-prominent buttons for starting sharing, adding a Mac and approving a device. Preserve disabled states.
- **Preferences:** wrapping labels with trailing native switches on the host; native form controls and pickers on iPhone.
- **Workspace action:** a plain full-width button with a leading symbol, wrapping label and trailing chevron. The preferred mode appears first and uses the accent icon and semibold label. Dividers separate actions.
- **Empty library:** leading-aligned symbol, title, existing instructions and Add Mac action. Use the same system text hierarchy as populated content.

## Do's and Don'ts

- Do preserve native keyboard navigation, focus, accessibility labels and dynamic text behavior.
- Do use SF Symbols and the existing app assets.
- Do keep destructive approval/revocation flows explicit.
- Keep Duo's branding and native phone navigation.
- Don't add decorative shadows or fixed screenshot-derived neutral colors to these utility screens.
- Don't change fold geometry, text-input identity or streaming behavior to achieve visual consistency.
