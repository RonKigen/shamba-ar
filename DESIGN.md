# ShambaAR UI Design Documentation

## Design Philosophy

ShambaAR's UI design is built around one core principle:

> **"This app helps me understand my land clearly and confidently."**

Every design decision prioritizes trust, simplicity, and outdoor usability for African land owners and communities.

---

## Color System

### Primary Palette (Earth-Inspired)

| Color | Hex Code | Usage |
|-------|----------|-------|
| Primary Green | `#2D5F3F` | Main brand color, primary actions, app bars |
| Secondary Green | `#4A7C59` | Secondary elements, hover states |
| Accent Green | `#6B9B7A` | Highlights, active states |
| Earth Brown | `#8B6F47` | Fence calculator, land elements |
| Soft Beige | `#F5F1E8` | Background, cards |
| Warm Beige | `#E8DCC4` | Secondary backgrounds |

### Status Colors (High Contrast)

| Color | Hex Code | Usage |
|-------|----------|-------|
| Success Green | `#4CAF50` | Success states, good accuracy |
| Warning Yellow | `#FFC107` | Warnings, fair accuracy |
| Error Red | `#E53935` | Errors, poor accuracy, disputes |
| Info Blue | `#2196F3` | Information, title deed |

### Special AR Colors

| Color | Hex Code | Usage |
|-------|----------|-------|
| AR Boundary Glow | `#00FF88` | AR boundary lines |
| AR Point Marker | `#FFFFFF` | AR corner markers |

### Why Earth Tones?

1. **Cultural Relevance** - Represents land, soil, and growth
2. **Outdoor Visibility** - Natural colors reduce eye strain in bright sunlight
3. **Trust & Authority** - Green = growth, Brown = stability
4. **Calming** - Not flashy or aggressive

---

## Typography

### Font Family
- System default (Roboto on Android)
- High readability in bright light
- Support for multiple languages

### Text Styles

| Style | Size | Weight | Usage |
|-------|------|--------|-------|
| Display Large | 32px | Bold | Hero numbers, main measurements |
| Display Medium | 28px | Bold | Section titles |
| Display Small | 24px | Bold | Card titles |
| Headline Large | 22px | Semi-bold | Screen titles |
| Headline Medium | 20px | Semi-bold | Section headers |
| Headline Small | 18px | Semi-bold | Card headers |
| Title Large | 18px | Medium | Primary labels |
| Title Medium | 16px | Medium | Secondary labels |
| Title Small | 14px | Medium | Tertiary labels |
| Body Large | 16px | Normal | Primary body text |
| Body Medium | 14px | Normal | Secondary body text |
| Body Small | 12px | Normal | Helper text, captions |
| Label Large | 14px | Semi-bold | Button text |
| Label Medium | 12px | Semi-bold | Small buttons |
| Label Small | 10px | Semi-bold | Tags, badges |

### Typography Guidelines

- **High Contrast**: Black text `#1A1A1A` on white/beige backgrounds
- **Minimum Size**: 12px for readability
- **Letter Spacing**: +0.5px on labels for clarity
- **Line Height**: 1.4-1.5 for body text
- **Bold for Important Info**: Measurements, results, warnings

---

## Components

### 1. Primary Action Card

**Purpose**: Main call-to-action on Home screen

**Specs**:
- Height: Auto (min 200px)
- Border Radius: 20px
- Elevation: 8
- Gradient Background: Primary to Primary (80% opacity)
- Icon Size: 72px
- Padding: 24px all sides

**States**:
- Default: Full opacity
- Pressed: 90% opacity, slight scale down

**Usage**: "Measure Land" main action

---

### 2. Feature Card

**Purpose**: Secondary feature access

**Specs**:
- Height: Auto (min 80px)
- Border Radius: 16px
- Elevation: 4
- Background: White
- Icon Container: 48px × 48px, 12px radius
- Padding: 16px

**Layout**:
- Icon (left) + Text (middle) + Chevron (right)

**Usage**: Fence Calculator, Title Deed, etc.

---

### 3. Info Card

**Purpose**: Display measurement data

**Specs**:
- Border Radius: 16px
- Elevation: 4
- Background: White
- Padding: 16px-20px
- Icon Size: 24px (optional)

**Usage**: Display area, perimeter, cost breakdowns

---

### 4. Accuracy Indicator

**Purpose**: Show GPS/measurement accuracy

**Specs**:
- Border Radius: 12px
- Border Width: 2px
- Padding: 12px × 16px
- Icon Size: 24px

**States**:
- Good: Green border/background
- Fair: Yellow border/background
- Poor: Red border/background

**Usage**: AR screen, results screen

---

### 5. Action Button

**Purpose**: Primary and secondary actions

**Specs**:

**Filled Style**:
- Height: 48px (minimum)
- Border Radius: 12px
- Elevation: 4
- Padding: 16px × 24px
- Icon Size: 24px

**Outlined Style**:
- Same dimensions
- Border Width: 2px
- No elevation
- No background fill

**States**:
- Default: Full opacity
- Disabled: 40% opacity
- Pressed: Ripple effect

---

### 6. Instruction Banner

**Purpose**: Contextual guidance

**Specs**:
- Border Radius: 12px
- Padding: 16px
- Background: Primary/Info color (90% opacity)
- Icon Size: 24px
- Elevation: 4 (shadow)

**Usage**: AR measurement instructions, disclaimers

---

### 7. Saved Plot List Item

**Purpose**: Display saved land plots

**Specs**:
- Height: Auto (min 88px)
- Border Radius: 16px
- Padding: 16px
- Icon Container: 48px × 48px
- Elevation: 4

**Layout**:
- Icon (left) + Name/Area/Date (middle) + Chevron (right)

---

## Spacing System

### Base Unit: 4px

| Token | Value | Usage |
|-------|-------|-------|
| xs | 4px | Tight spacing |
| sm | 8px | Close elements |
| md | 12px | Default spacing |
| lg | 16px | Section spacing |
| xl | 24px | Large gaps |
| 2xl | 32px | Screen margins |
| 3xl | 48px | Hero spacing |

### Padding Guidelines
- Cards: 16px-20px
- Screens: 16px horizontal
- Buttons: 16px vertical, 24px horizontal
- Icons: 12px padding in containers

---

## Layout Patterns

### Screen Structure

```
┌─────────────────────────┐
│      App Bar            │ 56px height
├─────────────────────────┤
│                         │
│                         │
│   Scrollable Content    │
│   (16px margins)        │
│                         │
│                         │
└─────────────────────────┘
│  Bottom Navigation      │ 56px height
└─────────────────────────┘
```

### Card Layout

```
┌───────────────────────────┐
│  ┌───┐                    │
│  │ i │  Title        >    │ 16px padding
│  └───┘  Subtitle          │
└───────────────────────────┘
     48px icon container
```

---

## Icons

### Icon Library
- Material Icons (built-in Flutter)
- Size: 24px default, 32px large, 20px small
- Color: Matches context (primary, status colors)

### Key Icons

| Feature | Icon |
|---------|------|
| Measure Land | `camera_alt` |
| AR Boundary | `add_location` |
| Fence | `fence` |
| Title Deed | `description` |
| Dispute | `warning_amber` |
| Insights | `analytics` |
| Saved Plots | `landscape` |
| Settings | `settings` |
| GPS Good | `check_circle` |
| GPS Fair | `warning` |
| GPS Poor | `error` |

---

## Shadows & Elevation

### Elevation Levels

| Level | Usage | Shadow |
|-------|-------|--------|
| 0 | Flat surfaces | None |
| 2 | Inactive cards | Subtle shadow |
| 4 | Standard cards | Medium shadow |
| 6 | FAB, raised buttons | Strong shadow |
| 8 | Primary action cards | Deep shadow |
| 12 | Modals, dialogs | Very deep shadow |

### Shadow Color
- `rgba(0, 0, 0, 0.25)` - 25% opacity black
- Consistent across all elevations

---

## Touch Targets

### Minimum Sizes
- Buttons: 48px × 48px
- Icons: 48px × 48px tap area
- List Items: 56px minimum height
- FAB: 56px × 56px (standard), 96px × 96px (extended)

### Active States
- Ripple effect on tap
- Material Design standard feedback
- Color: Primary green at 20% opacity

---

## Animation & Motion

### Duration
- Fast: 150ms (micro-interactions)
- Standard: 250ms (transitions)
- Slow: 400ms (screen transitions)

### Easing
- `easeOutCubic` - For entering elements
- `easeInOutCubic` - For transitions
- `easeInCubic` - For exiting elements

### Motion Principles
- Purposeful: Every animation has a reason
- Quick: Don't slow down the user
- Smooth: No jarring movements
- Consistent: Same patterns throughout

---

## Accessibility

### Contrast Ratios
- Body Text: 7:1 (AAA)
- Large Text: 4.5:1 (AA)
- Icons: 3:1 minimum

### Touch Targets
- Minimum: 48dp × 48dp
- Spacing: 8dp between targets

### Text Size
- Supports system font scaling
- Minimum readable: 12px at 100% zoom

---

## Screen-Specific Guidelines

### Home Dashboard
- Hero action: 200px+ height
- Feature cards: Vertical stack
- Stats: 2-column grid
- Spacing: 24px between sections

### AR Measurement
- Full-screen camera
- Floating controls: Bottom 80px reserved
- Instructions: Top 16px margin
- Semi-transparent overlays

### Results Screen
- Hero measurements: 2-column grid
- Polygon preview: 1:1 aspect ratio
- Action buttons: Full width, stacked

### Calculator Screens
- Form inputs: Full width
- Results: Card-based
- Cost breakdown: Table layout

---

## Dark Mode (Future)

Not implemented in v1.0, but design tokens support:
- Background: `#1A1A1A`
- Surface: `#2D2D2D`
- Text: `#FFFFFF`
- Reduced opacity for shadows

---

## Responsive Breakpoints

### Phone (Primary Target)
- 360dp - 480dp width
- Portrait orientation locked
- Single column layout

### Tablet (Future)
- 600dp+ width
- 2-column grid for cards
- Side navigation

---

## Best Practices

### Do's ✅
- Use earth tones consistently
- Maintain high contrast
- Large touch targets
- Clear visual hierarchy
- Icons + text labels
- Whitespace for breathing room

### Don'ts ❌
- Don't use bright, flashy colors
- Don't make text smaller than 12px
- Don't use low-contrast colors
- Don't overcrowd screens
- Don't hide actions in menus
- Don't use icons without context

---

## File Organization

```
lib/
├── theme/
│   └── app_theme.dart          # All theme constants
├── widgets/
│   └── common_widgets.dart     # Reusable components
└── screens/
    └── *.dart                  # Screen implementations
```

---

## Design Tokens Reference

All design tokens are defined in `lib/theme/app_theme.dart`:

```dart
// Colors
AppTheme.primaryGreen
AppTheme.secondaryGreen
AppTheme.accentGreen
AppTheme.earthBrown
AppTheme.softBeige
AppTheme.warmBeige

// Status Colors
AppTheme.successGreen
AppTheme.warningYellow
AppTheme.errorRed
AppTheme.infoBlue

// High Contrast
AppTheme.highContrastText
AppTheme.highContrastWhite
AppTheme.shadowColor
```

---

**Last Updated**: December 21, 2025  
**Version**: 1.0.0
