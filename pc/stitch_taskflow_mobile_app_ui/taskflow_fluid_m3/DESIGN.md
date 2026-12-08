---
name: TaskFlow Fluid M3
colors:
  surface: '#f8f9ff'
  surface-dim: '#cbdbf5'
  surface-bright: '#f8f9ff'
  surface-container-lowest: '#ffffff'
  surface-container-low: '#eff4ff'
  surface-container: '#e5eeff'
  surface-container-high: '#dce9ff'
  surface-container-highest: '#d3e4fe'
  on-surface: '#0b1c30'
  on-surface-variant: '#464555'
  inverse-surface: '#213145'
  inverse-on-surface: '#eaf1ff'
  outline: '#777587'
  outline-variant: '#c7c4d8'
  surface-tint: '#4d44e3'
  primary: '#3525cd'
  on-primary: '#ffffff'
  primary-container: '#4f46e5'
  on-primary-container: '#dad7ff'
  inverse-primary: '#c3c0ff'
  secondary: '#006b5f'
  on-secondary: '#ffffff'
  secondary-container: '#6df5e1'
  on-secondary-container: '#006f64'
  tertiary: '#684000'
  on-tertiary: '#ffffff'
  tertiary-container: '#885500'
  on-tertiary-container: '#ffd4a4'
  error: '#ba1a1a'
  on-error: '#ffffff'
  error-container: '#ffdad6'
  on-error-container: '#93000a'
  primary-fixed: '#e2dfff'
  primary-fixed-dim: '#c3c0ff'
  on-primary-fixed: '#0f0069'
  on-primary-fixed-variant: '#3323cc'
  secondary-fixed: '#71f8e4'
  secondary-fixed-dim: '#4fdbc8'
  on-secondary-fixed: '#00201c'
  on-secondary-fixed-variant: '#005048'
  tertiary-fixed: '#ffddb8'
  tertiary-fixed-dim: '#ffb95f'
  on-tertiary-fixed: '#2a1700'
  on-tertiary-fixed-variant: '#653e00'
  background: '#f8f9ff'
  on-background: '#0b1c30'
  surface-variant: '#d3e4fe'
typography:
  display-lg:
    fontFamily: Plus Jakarta Sans
    fontSize: 32px
    fontWeight: '700'
    lineHeight: 40px
    letterSpacing: -0.02em
  display-md:
    fontFamily: Plus Jakarta Sans
    fontSize: 28px
    fontWeight: '700'
    lineHeight: 36px
    letterSpacing: -0.01em
  headline-lg:
    fontFamily: Plus Jakarta Sans
    fontSize: 24px
    fontWeight: '600'
    lineHeight: 32px
    letterSpacing: -0.01em
  headline-md:
    fontFamily: Plus Jakarta Sans
    fontSize: 20px
    fontWeight: '600'
    lineHeight: 28px
  headline-sm:
    fontFamily: Plus Jakarta Sans
    fontSize: 18px
    fontWeight: '600'
    lineHeight: 24px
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
    fontWeight: '600'
    lineHeight: 20px
  label-md:
    fontFamily: Inter
    fontSize: 12px
    fontWeight: '600'
    lineHeight: 16px
  label-sm:
    fontFamily: Inter
    fontSize: 11px
    fontWeight: '500'
    lineHeight: 14px
    letterSpacing: 0.04em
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

This design system targets high-velocity professionals and deliberate task planners seeking clarity amidst clutter. The visual atmosphere balances crisp utilitarian productivity with the tactile comfort of modern Material Design 3. The tone is organized, frictionless, and quietly encouraging.

The aesthetic fuses **Modern Corporate M3** with refined kinetic details: generous touch targets, subtle indigo-tinted elevation shadows, soft pastel state layers, and strict semantic task priority visual hierarchies. It avoids decorative noise, ensuring user tasks and dynamic statuses remain the definitive focal points across the 390x844 mobile viewport.

## Colors

The palette leverages an authoritative Indigo foundation paired with an uplifting Soft Teal accent for positive completion states and secondary accents. Semantic priority states are clearly delineated to allow immediate task triaging at a glance.

### Palette Architecture
- **Primary (`#4F46E5`):** Key interactive focal points, active navigation indicators, primary buttons, and floating action button.
- **Secondary / Accent (`#14B8A6`):** Task completions, progress tracks, active status toggles, and celebratory accents.
- **Surface & Backgrounds:**
  - Base Background: `#F8F9FC` (Soft off-white canvas)
  - Surface: `#FFFFFF` (Resting card surface)
  - Surface Container: `#F1F4F9` (Nested elements, input backgrounds, chips)
  - Surface Container High: `#E8EDF5` (Elevated card containers, active item fills, segmented tracks)
- **Typography & Iconography:**
  - On-Surface / Primary Text: `#1E293B` (Slate 800)
  - On-Surface Variant / Secondary Text: `#64748B` (Slate 500)
- **Semantic Priorities:**
  - High Priority: `#EF4444` (Crimson)
  - Medium Priority: `#F59E0B` (Amber)
  - Low Priority: `#10B981` (Emerald)

## Typography

The typographic pairing balances structured data readability with expressive, rounded structural headings.

- **Headlines & Metric Counters (Plus Jakarta Sans):** Selected for its friendly geometric curves, high legibility, and modern rounded terminals. Used across top app bars, category titles, dynamic counters, and sheet headers.
- **Body & Controls (Inter):** Highly legible grotesque engineered for screen clarity. Applied to task names, notes, timestamps, input fields, and semantic labels.
- **Metrics & Numbers:** All numeric displays (task counters, dates, completion tallies) leverage `headline-md` or `headline-lg` in Plus Jakarta Sans with tabular alignment features active.

## Layout & Spacing

The layout is built for native mobile portrait interfaces (specifically standardizing on an iPhone 390x844 canvas). 

- **Grid & Columns:** Standard 4-column fluid mobile grid with `16px` (1rem) side margins and `16px` (1rem) gutters.
- **Vertical Flow:** Strict 8pt structural rhythm. Vertical gaps between grouped task cards scale from `8px` (`space-sm`) for adjacent items to `16px` (`space-md`) between distinct priority or date sections.
- **Safe Area Insets:** Fixed bottom navigation bar reserves `80px` plus native home indicator inset (typically `34px`). The primary Floating Action Button floats `16px` above the navigation bar aligned to the trailing margin.

## Elevation & Depth

Visual hierarchy uses Material 3 surface container layering combined with ambient tinted shadows. Shadows are tinted with primary Indigo (`rgba(79, 70, 229, ...)`) rather than neutral gray, generating a clean, luminous elevation effect.

- **Level 0 (Flat / Canvas):** Used for background canvas (`#F8F9FC`). No shadow.
- **Level 1 (Card Resting):** Used for task cards and list items. 
  - `box-shadow: 0px 2px 8px -2px rgba(79, 70, 229, 0.06), 0px 1px 4px -1px rgba(30, 41, 59, 0.04);`
  - Fill: `#FFFFFF`
- **Level 2 (Active / Swiped Card):**
  - `box-shadow: 0px 8px 16px -4px rgba(79, 70, 229, 0.12), 0px 2px 6px -1px rgba(30, 41, 59, 0.05);`
- **Level 3 (Floating Action Button & Bottom Sheet):**
  - `box-shadow: 0px 12px 24px -4px rgba(79, 70, 229, 0.22), 0px 4px 8px -2px rgba(30, 41, 59, 0.06);`
- **Level 4 (Modal Dialogs):**
  - `box-shadow: 0px 20px 32px -6px rgba(30, 41, 59, 0.16);`

## Shapes

The design system follows deliberate geometric rules to maintain a friendly yet structured feel:

- **Cards & Containers:** `16px` (`rounded-lg`) border radius across all task cards, summary cards, and bottom sheet containers.
- **Interactive Controls & Inputs:** `12px` border radius across text input fields, standard primary/secondary buttons, and segmented control segments.
- **Pills & Circular Targets:** Full pill radius (`9999px`) applied to filter chips, priority tags, status indicators, and the circular/pill Floating Action Button (FAB).
- **Checkboxes:** `6px` radius squircle ensuring comfortable checkmark optical centering.

## Components

### Buttons & FAB
- **Floating Action Button (FAB):** Height `56px`, pill-shaped or rounded-rect `16px` radius. Fill `#4F46E5`, icon and text `#FFFFFF`. Displays Level 3 indigo-tinted shadow.
- **Primary Button:** Height `48px`, `12px` radius. Fill `#4F46E5`, label `label-lg` in `#FFFFFF`. Pressed state adds a `12%` `#000000` overlay.
- **Secondary / Tonal Button:** Height `48px`, `12px` radius. Fill `#E8EDF5`, text `#4F46E5`.

### Task Cards
- **Structure:** Surface `#FFFFFF`, border radius `16px`, Level 1 elevation. Padding `16px`.
- **Left Slot:** Checkbox with `20px` target, `6px` rounded corners. Border `#64748B` unselected; filled `#14B8A6` with white checkmark when completed. Completed task titles display strike-through in `#64748B`.
- **Right Accent:** Semantic priority marker. Displayed as a vertical `4px` wide pill bar or pill tag with low-opacity semantic background (e.g., `#EF4444` at 10% opacity with `#EF4444` bold text for High Priority).

### Chips & Filters
- **Filter Chips:** Height `32px`, pill radius (`9999px`), padding horizontal `12px`. Unselected uses `#F1F4F9` surface with `#64748B` text. Selected uses `#4F46E5` fill with `#FFFFFF` text or tonal Indigo `#E8EDF5` with `#4F46E5` text.

### Form Inputs
- **Text Fields:** Height `52px`, fill `#F1F4F9`, border radius `12px`. Border is borderless in rest state; gains a `2px` outline in `#4F46E5` on focus. Placeholder text in `#64748B`.

### Navigation Bar
- **Material 3 Bottom Navigation:** Height `80px` plus bottom inset. Surface `#FFFFFF` with subtle top separator border `#E8EDF5`.
- **Active Tab:** Indigo pill container (`#E8EDF5` or `#4F46E5` at 15% opacity), active icon in `#4F46E5`, label `label-sm` bold in `#4F46E5`. Inactive items render `#64748B`.