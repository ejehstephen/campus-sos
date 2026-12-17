---
name: FUW Smart Emergency Response (Dark)
colors:
  surface: '#0b1326'
  surface-dim: '#0b1326'
  surface-bright: '#31394d'
  surface-container-lowest: '#060e20'
  surface-container-low: '#131b2e'
  surface-container: '#171f33'
  surface-container-high: '#222a3d'
  surface-container-highest: '#2d3449'
  on-surface: '#dae2fd'
  on-surface-variant: '#c4c7c9'
  inverse-surface: '#dae2fd'
  inverse-on-surface: '#283044'
  outline: '#8e9193'
  outline-variant: '#444749'
  surface-tint: '#c4c7c9'
  primary: '#ffffff'
  on-primary: '#2d3133'
  primary-container: '#e0e3e5'
  on-primary-container: '#626567'
  inverse-primary: '#5c5f61'
  secondary: '#ffb4ab'
  on-secondary: '#690005'
  secondary-container: '#bb0112'
  on-secondary-container: '#ffc8c1'
  tertiary: '#ffffff'
  on-tertiary: '#32302a'
  tertiary-container: '#e7e2d9'
  on-tertiary-container: '#67645d'
  error: '#ffb4ab'
  on-error: '#690005'
  error-container: '#93000a'
  on-error-container: '#ffdad6'
  primary-fixed: '#e0e3e5'
  primary-fixed-dim: '#c4c7c9'
  on-primary-fixed: '#191c1e'
  on-primary-fixed-variant: '#444749'
  secondary-fixed: '#ffdad6'
  secondary-fixed-dim: '#ffb4ab'
  on-secondary-fixed: '#410002'
  on-secondary-fixed-variant: '#93000b'
  tertiary-fixed: '#e7e2d9'
  tertiary-fixed-dim: '#cbc6bd'
  on-tertiary-fixed: '#1d1b16'
  on-tertiary-fixed-variant: '#494640'
  background: '#0b1326'
  on-background: '#dae2fd'
  surface-variant: '#2d3449'
  canvas-deep: '#0b1120'
  surface-card: '#0f172a'
  surface-elevated: '#1e293b'
  text-primary: '#f8fafc'
  text-secondary: '#94a3b8'
  status-resolved: '#10b981'
  status-pending: '#f59e0b'
typography:
  headline-lg:
    fontFamily: Inter
    fontSize: 32px
    fontWeight: '700'
    lineHeight: 40px
    letterSpacing: -0.02em
  headline-lg-mobile:
    fontFamily: Inter
    fontSize: 26px
    fontWeight: '700'
    lineHeight: 34px
    letterSpacing: -0.02em
  headline-md:
    fontFamily: Inter
    fontSize: 22px
    fontWeight: '600'
    lineHeight: 28px
    letterSpacing: -0.01em
  headline-sm:
    fontFamily: Inter
    fontSize: 18px
    fontWeight: '600'
    lineHeight: 24px
  title-lg:
    fontFamily: Inter
    fontSize: 16px
    fontWeight: '600'
    lineHeight: 22px
  title-md:
    fontFamily: Inter
    fontSize: 14px
    fontWeight: '600'
    lineHeight: 20px
  body-lg:
    fontFamily: Inter
    fontSize: 16px
    fontWeight: '400'
    lineHeight: 24px
  body-md:
    fontFamily: Inter
    fontSize: 14px
    fontWeight: '400'
    lineHeight: 20px
  body-sm:
    fontFamily: Inter
    fontSize: 12px
    fontWeight: '400'
    lineHeight: 16px
  label-lg:
    fontFamily: Inter
    fontSize: 14px
    fontWeight: '500'
    lineHeight: 20px
  label-md:
    fontFamily: Inter
    fontSize: 12px
    fontWeight: '500'
    lineHeight: 16px
  label-sm:
    fontFamily: Inter
    fontSize: 11px
    fontWeight: '600'
    lineHeight: 14px
    letterSpacing: 0.02em
rounded:
  sm: 0.25rem
  DEFAULT: 0.5rem
  md: 0.75rem
  lg: 1rem
  xl: 1.5rem
  full: 9999px
spacing:
  gutter: 1rem
  margin: 1rem
  space-xs: 0.25rem
  space-sm: 0.5rem
  space-md: 1rem
  space-lg: 1.5rem
  space-xl: 2rem
---

## Brand & Style

This design system is the dark-mode variant for the Federal University Wukari (FUW) Smart Emergency Response & Incident Management System. It is engineered for students, faculty, staff, and campus security personnel operating in low-light environments, night shifts, or dim indoor spaces where reduced screen glare and immediate visual contrast are critical.

The interface preserves the calm authority, institutional trust, and rapid scannability of the core system while adapting its visual language to a **Corporate / Modern** and **Minimalist** dark aesthetic:
- **Deep Navy & Slate Surface Hierarchy:** A deep obsidian-navy canvas (`#0b1120`) grounds the interface, while slate-navy cards (`#0f172a`) and elevated interactive containers (`#1e293b`) establish clear separation without harsh visual noise.
- **Crisp Light Typography:** High-contrast off-white (`#f8fafc`) and muted slate (`#94a3b8`) text ensure effortless legibility under stress.
- **Decisive Emergency Accent:** Crimson red (`#dc2626`) remains strictly reserved for emergency SOS triggers, critical incident banners, and urgent alert badges.

## Colors

The dark-mode palette prioritizes eye comfort in low-light campus environments while maintaining high contrast for rapid incident assessment.

- **Backgrounds & Surfaces (`#0b1120`, `#0f172a`, `#1e293b`):** The base app canvas uses deep navy (`#0b1120`). Primary content cards, bottom sheets, and the navigation bar sit on `#0f172a`, while elevated tiles, pressed states, and subtle dividers use `#1e293b`.
- **Primary & Text (`#f8fafc`, `#94a3b8`):** Crisp off-white (`#f8fafc`) is used for primary headings, high-emphasis body copy, active navigation icons, and primary action button fills. Muted slate (`#94a3b8`) handles secondary metadata, timestamps, and inactive navigation items.
- **Secondary / Emergency (`#dc2626`):** Crimson red is reserved exclusively for emergency SOS triggers, critical incident banners, and urgent alert badges. Never use crimson for decorative elements.
- **Semantic Status (`#10b981` & `#f59e0b`):** Emerald green (`#10b981`) indicates resolved incidents, safe check-ins, and active responder availability. Amber (`#f59e0b`) indicates pending incidents, in-progress dispatches, and cautionary advisories.

## Typography

**Inter** is used across all typographic roles for its exceptional legibility on mobile screens, open apertures, and clear distinction between numerals—critical when reading incident IDs, timestamps, and emergency phone numbers in low-light conditions.

- **Headlines:** Bold (`700`) and SemiBold (`600`) weights in crisp off-white (`#f8fafc`) establish immediate hierarchy at the top of each screen and card.
- **Body Copy:** Regular (`400`) weight in `#f8fafc` with generous line height (`1.4x–1.5x`) ensures incident descriptions and safety instructions remain scannable without halation.
- **Labels & Badges:** Medium (`500`) and SemiBold (`600`) weights at `11px–14px` in `#94a3b8` (or semantic colors inside badges) provide crisp legibility inside status chips, form labels, and the 4-tab bottom navigation bar.

## Layout & Spacing

The layout uses a **4-column fluid grid** on mobile viewports (`< 640px`) with `1rem` (`16px`) outer margins and `1rem` (`16px`) gutters. On tablet and desktop viewports, the grid expands to 8 or 12 columns with `1.5rem` (`24px`) margins while keeping primary action cards centered at a comfortable reading width.

- **Vertical Rhythm:** Use `space-md` (`16px`) between stacked cards and `space-lg` (`24px`) between major page sections.
- **Card Padding:** Internal card padding defaults to `space-md` (`16px`), with `space-sm` (`8px`) separating titles from metadata.
- **Safe Areas:** Always reserve bottom clearance (`80px` minimum) above the persistent 4-tab bottom navigation bar so scrollable incident lists and action buttons are never obscured.

## Elevation & Depth

Visual hierarchy in dark mode relies on **tonal layers** paired with **low-contrast ghost borders**:

- **Base Canvas:** The `#0b1120` deep navy background sits at the lowest elevation (`0dp`).
- **Cards & Containers:** Slate-navy (`#0f172a`) cards sit above the canvas, defined by a subtle `1px` `#1e293b` border and a soft ambient shadow (`0 4px 16px rgba(0, 0, 0, 0.4)`).
- **Elevated Interactive Elements:** Nested tiles, active states, and secondary buttons step up to `#1e293b`.
- **Bottom Navigation & Sticky Headers:** Anchored on `#0f172a` with a `1px` `#1e293b` top border to cleanly separate persistent navigation from scrolling content.
- **Modals & Emergency Sheets:** Use a darkened backdrop (`rgba(11, 17, 32, 0.75)`) beneath `#0f172a` sheets with a `1px` `#1e293b` border and `0 12px 32px rgba(0, 0, 0, 0.6)` shadow.

## Shapes

The design system maintains a **Rounded (`2`)** shape language with an `8px` (`0.5rem`) base radius:

- **Buttons & Inputs (`rounded` / `8px`):** Standard buttons and text fields use `8px` (`0.5rem`) radius for a structured, dependable feel.
- **Cards (`rounded-lg` / `16px`):** Primary content cards, incident summaries, and quick-action tiles use `16px` (`1rem`) corner radius.
- **Status Badges & Chips (`rounded-full`):** Semantic status indicators (Green, Amber, Crimson) use full pill rounding to distinguish them from rectangular action buttons.
- **Bottom Sheets & Modals (`rounded-xl` / `24px`):** Top corners of modal sheets use `24px` (`1.5rem`) radius.

## Components

### Buttons
- **Primary Button:** Crisp off-white (`#f8fafc`) fill, `#0f172a` label, `8px` radius, minimum `48px` height for reliable touch targets. Pressed state shifts to `#e2e8f0`.
- **Emergency SOS Button:** Crimson red (`#dc2626`) fill, `#f8fafc` bold label and icon, `8px` or pill radius, with a subtle crimson glow (`0 4px 16px rgba(220, 38, 38, 0.35)`).
- **Secondary / Ghost Button:** `#1e293b` fill (or transparent with `1px` `#1e293b` border) and `#f8fafc` text.

### Status Badges & Chips
- **Resolved / Safe:** Soft emerald tint background (`rgba(16, 185, 129, 0.15)`) with `#10b981` text and a `6px` status dot.
- **Pending / In Progress:** Soft amber tint background (`rgba(245, 158, 11, 0.15)`) with `#f59e0b` text.
- **Critical / Active Emergency:** Soft crimson tint background (`rgba(220, 38, 38, 0.18)`) with `#dc2626` text.

### Cards
- **Standard Card:** `#0f172a` background, `1px` `#1e293b` border, `16px` border radius, `16px` internal padding, and `0 4px 16px rgba(0, 0, 0, 0.4)` shadow.
- **Incident Card:** Displays incident title (`title-lg` in `#f8fafc`), timestamp and location (`body-sm` in `#94a3b8`), and a right-aligned semantic status badge.

### Lists
- **Contact & Notification Rows:** Clean `#0f172a` rows separated by `1px` `#1e293b` dividers, featuring a `40px` `#1e293b` circular avatar or icon container on the left, two-line text stack (`#f8fafc` title, `#94a3b8` subtitle), and a quick-call or chevron action on the right.

### Input Fields, Checkboxes & Radio Buttons
- **Text Inputs:** `#0b1120` or `#1e293b` fill, `1px` `#334155` border, `8px` radius, `48px` height, `#f8fafc` text, and `#94a3b8` placeholder. Focus state applies a `2px` `#f8fafc` border.
- **Checkboxes & Radios:** `20px` touch-friendly controls with `#f8fafc` active fill and `#0f172a` checkmark.

### 4-Tab Bottom Navigation Bar
- Persistent `#0f172a` bar anchored to the bottom of the viewport with `64px` height (plus device safe-area inset) and a `1px` `#1e293b` top border.
- Contains 4 evenly spaced tabs: **Home**, **Contacts**, **Notifications**, and **Profile**.
- Active tab uses `#f8fafc` icon and `label-sm` text; inactive tabs use `#94a3b8`.