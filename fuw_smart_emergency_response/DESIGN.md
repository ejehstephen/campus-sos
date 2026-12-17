---
name: FUW Smart Emergency Response
colors:
  surface: '#f9f9fd'
  surface-dim: '#d9dade'
  surface-bright: '#f9f9fd'
  surface-container-lowest: '#ffffff'
  surface-container-low: '#f3f3f7'
  surface-container: '#ededf1'
  surface-container-high: '#e8e8ec'
  surface-container-highest: '#e2e2e6'
  on-surface: '#1a1c1f'
  on-surface-variant: '#45464d'
  inverse-surface: '#2f3034'
  inverse-on-surface: '#f0f0f4'
  outline: '#76777d'
  outline-variant: '#c6c6cd'
  surface-tint: '#565e74'
  primary: '#000000'
  on-primary: '#ffffff'
  primary-container: '#131b2e'
  on-primary-container: '#7c839b'
  inverse-primary: '#bec6e0'
  secondary: '#bb0112'
  on-secondary: '#ffffff'
  secondary-container: '#e02928'
  on-secondary-container: '#fffbff'
  tertiary: '#000000'
  on-tertiary: '#ffffff'
  tertiary-container: '#002113'
  on-tertiary-container: '#009668'
  error: '#ba1a1a'
  on-error: '#ffffff'
  error-container: '#ffdad6'
  on-error-container: '#93000a'
  primary-fixed: '#dae2fd'
  primary-fixed-dim: '#bec6e0'
  on-primary-fixed: '#131b2e'
  on-primary-fixed-variant: '#3f465c'
  secondary-fixed: '#ffdad6'
  secondary-fixed-dim: '#ffb4ab'
  on-secondary-fixed: '#410002'
  on-secondary-fixed-variant: '#93000b'
  tertiary-fixed: '#6ffbbe'
  tertiary-fixed-dim: '#4edea3'
  on-tertiary-fixed: '#002113'
  on-tertiary-fixed-variant: '#005236'
  background: '#f9f9fd'
  on-background: '#1a1c1f'
  surface-variant: '#e2e2e6'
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

This design system supports the Federal University Wukari (FUW) Smart Emergency Response & Incident Management System. It serves students, faculty, staff, and campus security personnel who need to report incidents, trigger emergency alerts, and coordinate responses rapidly on mobile devices.

The interface is engineered to evoke calm authority, immediate clarity, and institutional trust. Under high-stress conditions, users must be able to locate the emergency trigger, read status updates, and navigate between contacts and notifications without cognitive friction.

The visual language blends **Corporate / Modern** structure with **Minimalism**:
- **Clean Surface Hierarchy:** Soft milk-white (`#FFFFFF`) cards rest on a cool light-gray (`#F2F2F6`) canvas, creating effortless visual separation without heavy borders.
- **Decisive Color Coding:** Deep navy (`#0F172A` / `#1E293B`) anchors primary actions and typography, while crimson red (`#DC2626`) is strictly reserved for emergency SOS triggers and critical alerts.
- **Mobile-First Ergonomics:** Generous touch targets, 16px rounded card containers, and a persistent 4-tab bottom navigation bar ensure one-handed usability across campus.

## Colors

The palette is strictly light-mode, prioritizing high contrast and rapid scannability in both indoor and bright outdoor campus environments.

- **Primary (`#0F172A` / `#1E293B`):** Deep navy is used for primary headings, primary action buttons, active navigation icons, and high-emphasis text. `#1E293B` serves as a secondary navy for subheadings and pressed button states.
- **Secondary / Emergency (`#DC2626`):** Crimson red is reserved exclusively for emergency SOS triggers, critical incident banners, and urgent alert badges. Never use crimson for decorative elements.
- **Semantic Status (`#10B981` & `#F59E0B`):** Emerald green (`#10B981`) indicates resolved incidents, safe check-ins, and active responder availability. Amber (`#F59E0B`) indicates pending incidents, in-progress dispatches, and cautionary advisories.
- **Neutral Surfaces (`#F2F2F6` & `#FFFFFF`):** The app canvas uses light gray (`#F2F2F6`), while elevated content cards, bottom sheets, and the navigation bar use soft milk-white (`#FFFFFF`). Muted slate grays (`#64748B`, `#94A3B8`) handle secondary metadata and timestamps.

## Typography

**Inter** is used across all typographic roles for its exceptional legibility on mobile screens, open apertures, and clear distinction between numerals—critical when reading incident IDs, timestamps, and emergency phone numbers.

- **Headlines:** Bold (`700`) and SemiBold (`600`) weights in deep navy (`#0F172A`) establish immediate hierarchy at the top of each screen and card.
- **Body Copy:** Regular (`400`) weight with generous line height (`1.4x–1.5x`) ensures incident descriptions and safety instructions remain scannable under stress.
- **Labels & Badges:** Medium (`500`) and SemiBold (`600`) weights at `11px–14px` provide crisp legibility inside status chips, form labels, and the 4-tab bottom navigation bar.

## Layout & Spacing

The layout uses a **4-column fluid grid** on mobile viewports (`< 640px`) with `1rem` (`16px`) outer margins and `1rem` (`16px`) gutters. On tablet and desktop viewports, the grid expands to 8 or 12 columns with `1.5rem` (`24px`) margins while keeping primary action cards centered at a comfortable reading width.

- **Vertical Rhythm:** Use `space-md` (`16px`) between stacked cards and `space-lg` (`24px`) between major page sections.
- **Card Padding:** Internal card padding defaults to `space-md` (`16px`), with `space-sm` (`8px`) separating titles from metadata.
- **Safe Areas:** Always reserve bottom clearance (`80px` minimum) above the persistent 4-tab bottom navigation bar so scrollable incident lists and action buttons are never obscured.

## Elevation & Depth

Visual hierarchy relies on **tonal layers** paired with **subtle ambient shadows**:

- **Base Canvas:** The `#F2F2F6` light-gray background sits at the lowest elevation (`0dp`).
- **Cards & Containers:** Soft milk-white (`#FFFFFF`) cards sit above the canvas with a diffused, low-opacity navy-tinted drop shadow (`0 4px 12px rgba(15, 23, 42, 0.05)`). Avoid harsh, high-opacity black shadows.
- **Bottom Navigation & Sticky Headers:** Elevated slightly higher (`0 -2px 10px rgba(15, 23, 42, 0.06)`) to cleanly separate persistent navigation from scrolling content.
- **Modals & Emergency Sheets:** Use a semi-transparent deep navy backdrop (`rgba(15, 23, 42, 0.4)`) beneath `#FFFFFF` sheets with `0 12px 28px rgba(15, 23, 42, 0.12)`.

## Shapes

The design system uses a **Rounded (`2`)** shape language that feels approachable, modern, and tactile:

- **Cards (`rounded-lg` / `16px`):** All primary content cards, incident summaries, and quick-action tiles use `16px` (`1rem`) corner radius.
- **Buttons & Inputs (`rounded` / `8px`–`12px`):** Standard buttons and text fields use `8px` (`0.5rem`) to `12px` (`0.75rem`) radius for a structured, dependable feel.
- **Status Badges & Chips (`rounded-full`):** Semantic status indicators (Green, Amber, Crimson) use full pill rounding to distinguish them from rectangular action buttons.
- **Bottom Sheets & Modals (`rounded-xl` / `24px`):** Top corners of modal sheets use `24px` (`1.5rem`) radius.

## Components

### Buttons
- **Primary Button:** Deep navy (`#0F172A`) fill, `#FFFFFF` label, `8px–12px` radius, minimum `48px` height for reliable touch targets. Pressed state shifts to `#1E293B`.
- **Emergency SOS Button:** Crimson red (`#DC2626`) fill, `#FFFFFF` bold label and icon, `12px` or pill radius, with a subtle crimson glow (`0 4px 14px rgba(220, 38, 38, 0.25)`).
- **Secondary / Ghost Button:** Transparent or `#F2F2F6` fill with `#0F172A` text.

### Status Badges & Chips
- **Resolved / Safe:** Soft emerald tint background (`rgba(16, 185, 129, 0.12)`) with `#10B981` text and a `6px` status dot.
- **Pending / In Progress:** Soft amber tint background (`rgba(245, 158, 11, 0.12)`) with `#F59E0B` text.
- **Critical / Active Emergency:** Soft crimson tint background (`rgba(220, 38, 38, 0.12)`) with `#DC2626` text.

### Cards
- **Standard Card:** `#FFFFFF` background, `16px` border radius, `16px` internal padding, and `0 4px 12px rgba(15, 23, 42, 0.05)` shadow.
- **Incident Card:** Displays incident title (`title-lg`), timestamp and location (`body-sm` in `#64748B`), and a right-aligned semantic status badge.

### Lists
- **Contact & Notification Rows:** Clean `#FFFFFF` rows separated by `1px` `#F2F2F6` dividers, featuring a `40px` circular avatar or icon container on the left, two-line text stack, and a quick-call or chevron action on the right.

### Input Fields, Checkboxes & Radio Buttons
- **Text Inputs:** `#FFFFFF` or `#F2F2F6` fill, `1px` `#CBD5E1` border, `8px` radius, `48px` height. Focus state applies a `2px` `#0F172A` border.
- **Checkboxes & Radios:** `20px` touch-friendly controls with `#0F172A` active fill and `#FFFFFF` checkmark.

### 4-Tab Bottom Navigation Bar
- Persistent `#FFFFFF` bar anchored to the bottom of the viewport with `64px` height (plus device safe-area inset).
- Contains 4 evenly spaced tabs: **Home**, **Contacts**, **Notifications**, and **Profile**.
- Active tab uses `#0F172A` icon and `label-sm` text; inactive tabs use `#64748B`.