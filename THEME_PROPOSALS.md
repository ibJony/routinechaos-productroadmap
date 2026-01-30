# RMLAB Roadmap Theme Proposals

## Current Issues
- Mixed styling (custom + native components)
- Inconsistent border weights and corner radii
- Color palette feels disconnected
- Not fully embracing macOS Cupertino design language

---

## Theme 1: Pure Cupertino (Recommended)

**Philosophy**: Fully embrace native macOS design. Let the system do the heavy lifting.

### Colors
```
Primary Accent:    System Purple (NSColor.systemPurple)
Secondary:         System Gray (NSColor.systemGray)
Background:        NSColor.windowBackgroundColor
Cards:             NSColor.controlBackgroundColor
Text:              NSColor.labelColor / secondaryLabelColor
Borders:           NSColor.separatorColor
```

### Stage Colors (Using System Colors)
```
Ideas:        NSColor.systemPurple
Exploration:  NSColor.systemOrange
Prototyping:  NSColor.systemTeal
Production:   NSColor.systemGreen
Compost:      NSColor.systemGray
```

### Components
- Use `.buttonStyle(.borderedProminent)` for primary actions
- Use `.buttonStyle(.bordered)` for secondary actions
- Native `TextField` with `.textFieldStyle(.roundedBorder)`
- Native `Form` and `GroupBox` for settings
- System vibrancy for sidebars
- No custom shadows - use native elevation
- Corner radius: 8pt (system default) or 12pt for cards

### Typography
- SF Pro (system default)
- Use Dynamic Type sizes: `.title`, `.headline`, `.body`, `.caption`

---

## Theme 2: Soft Plum (Current Brand, Refined)

**Philosophy**: Keep RMLAB brand identity but soften and modernize.

### Colors
```
Primary:           #6B4C9A (RMLAB Plum)
Primary Dark:      #4A3470
Primary Light:     #8B6CBB
Background:        #FAFAFA (light) / #1C1C1E (dark)
Cards:             #FFFFFF (light) / #2C2C2E (dark)
Text Primary:      #1C1C1E (light) / #FFFFFF (dark)
Text Secondary:    #6B7280
Borders:           #E5E7EB (light) / #3A3A3C (dark)
```

### Stage Colors (Softer Palette)
```
Ideas:        #A78BFA (Soft Purple)
Exploration:  #FB923C (Soft Orange)
Prototyping:  #2DD4BF (Soft Teal)
Production:   #4ADE80 (Soft Green)
Compost:      #9CA3AF (Soft Gray)
```

### Components
- Cards with subtle shadow: `shadow(color: .black.opacity(0.04), radius: 8, y: 2)`
- 12pt corner radius throughout
- 1pt borders with low opacity
- Gradient headers (subtle)

---

## Theme 3: Minimal Monochrome

**Philosophy**: Remove color distraction, focus on content.

### Colors
```
Accent:            #000000 (light) / #FFFFFF (dark)
Background:        #FFFFFF (light) / #000000 (dark)
Cards:             #F5F5F5 (light) / #1C1C1C (dark)
Text Primary:      #000000 (light) / #FFFFFF (dark)
Text Secondary:    #666666 (light) / #999999 (dark)
Borders:           #E0E0E0 (light) / #333333 (dark)
```

### Stage Colors (Grayscale with Accent)
```
Ideas:        Accent color
Exploration:  70% opacity
Prototyping:  50% opacity
Production:   30% opacity
Compost:      20% opacity
```

### Components
- No shadows
- 2pt borders
- 8pt corner radius
- Bold typography for hierarchy

---

## Theme 4: macOS Sonoma Glass

**Philosophy**: Embrace macOS Sonoma's translucency and depth.

### Colors
```
Accent:            System Accent Color (user-configurable)
Background:        Translucent with vibrancy
Cards:             .ultraThinMaterial / .regularMaterial
Sidebar:           .sidebar material
```

### Stage Colors
```
Use tinted materials that adapt to wallpaper
```

### Components
- `.background(.ultraThinMaterial)` for cards
- `.background(.regularMaterial)` for panels
- Vibrancy effects for text
- Floating appearance with subtle shadows
- 16pt corner radius for modern feel

---

## Cupertino Component Checklist

Replace custom components with native equivalents:

| Current | Cupertino Replacement |
|---------|----------------------|
| Custom buttons | `.buttonStyle(.bordered)`, `.borderedProminent` |
| Custom text fields | `TextField` with `.textFieldStyle(.roundedBorder)` |
| Custom dropdowns | `Picker` with `.pickerStyle(.menu)` |
| Custom cards | `GroupBox` or `.background(.regularMaterial)` |
| Custom lists | `List` with `.listStyle(.inset)` |
| Custom forms | `Form` with `.formStyle(.grouped)` |
| Custom toggles | Native `Toggle` |
| Custom progress | `ProgressView` |
| Custom alerts | `.alert()` modifier |
| Custom sheets | `.sheet()` with proper sizing |
| Custom toolbars | `.toolbar` modifier |
| Custom menus | `Menu` view |

---

## Recommendation

**Theme 1 (Pure Cupertino)** is recommended because:
1. Zero maintenance - system handles dark mode, accessibility, etc.
2. Feels native and familiar to macOS users
3. Automatically gets updates with new macOS releases
4. Better performance (native rendering)
5. Consistent with other Mac apps

**Implementation effort**: Medium (replace custom components)
**Long-term maintenance**: Low

---

## Questions for You

1. Which theme direction appeals most to you?
2. How important is keeping the RMLAB purple brand color?
3. Do you want the app to respect the user's system accent color?
4. Should cards have shadows or borders (or neither)?
5. Preference for corner radius: 8pt (system) or 12pt (modern)?
