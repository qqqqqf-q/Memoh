// Dev-only state for comparing mobile visual directions on the real app.
//
// A direction is a preset of a palette (token overrides) and a platform
// skeleton (scoped geometry rules), both in mobile-directions.css. They are
// carried as attributes on <html> — the same mechanism as data-color-scheme —
// so no page or component has to know a direction exists.
//
// The sent-bubble motion is a further axis: it is not a style, so it drives the
// app's own switch (bubbleSpringEnabled) instead of a root attribute.
//
// Two things used to be axes here and are fixed while the phone form is being
// settled, so one configuration is under test:
//   - press feedback is Material Web's ripple (press-feel.ts);
//   - the main navigation is the two-page pager (mobileNavMode).
//
// Values come from localStorage, and `?direction=` / `?bubble=` in the URL
// override and persist them, so a phone on the LAN can open a specific
// combination from a link without touching the switcher.
import { ref, watch, type Ref } from 'vue'
import { bubbleSpringEnabled } from '@/pages/home/bubble-motion'
import { mobileNavMode } from '@/shells/mobile/nav-mode'

export const mobileDirections = [
  { value: 'baseline', label: 'Current' },
  { value: 'mono', label: 'Mono' },
  { value: 'mono-ios', label: 'Mono · iOS' },
  { value: 'ios', label: 'iOS' },
  { value: 'material', label: 'Material 3' },
] as const

type Palette = 'mono' | 'ios' | 'material'
type Platform = 'ios' | 'material'

const DIRECTION_PRESETS: Record<Exclude<MobileDirection, 'baseline'>, { palette: Palette, platform: Platform }> = {
  'mono': { palette: 'mono', platform: 'material' },
  'mono-ios': { palette: 'mono', platform: 'ios' },
  'ios': { palette: 'ios', platform: 'ios' },
  'material': { palette: 'material', platform: 'material' },
}

export const bubbleMotions = [
  { value: 'baseline', label: 'Current' },
  { value: 'spring', label: 'Spring' },
] as const

// Phone spec tuner: each entry overrides one --phone-* token of @felinic/ui on
// <html>, so a value can be judged on the device before it is written into the
// library. A value that has been decided becomes the library default and leaves
// this list. The choice named by `fallback` is the library's default.
export const phoneSpecAxes = [
  {
    key: 'menu-shadow',
    label: 'Menu shadow',
    token: '--phone-menu-shadow',
    fallback: 'medium',
    choices: [
      { value: 'dropdown', label: 'Light', css: 'var(--shadow-dropdown)' },
      { value: 'medium', label: 'Medium', css: '' },
      { value: 'modal', label: 'Heavy', css: 'var(--shadow-modal)' },
    ],
  },
] as const

export type PhoneSpecKey = typeof phoneSpecAxes[number]['key']

// Not 'memoh:phone-spec': that entry holds choices for tokens that have since
// been decided, under keys this list no longer has.
const PHONE_SPEC_KEY = 'memoh:phone-spec-2'

function readPhoneSpec(): Record<PhoneSpecKey, string> {
  let stored: Partial<Record<PhoneSpecKey, string>> = {}
  try {
    stored = JSON.parse(localStorage.getItem(PHONE_SPEC_KEY) ?? '{}') ?? {}
  }
  catch {
    // A corrupt entry falls back to the library defaults.
  }
  return Object.fromEntries(phoneSpecAxes.map((axis) => {
    const value = stored[axis.key]
    return [axis.key, axis.choices.some(choice => choice.value === value) ? value : axis.fallback]
  })) as Record<PhoneSpecKey, string>
}

export const phoneSpec = ref(readPhoneSpec())

export type MobileDirection = typeof mobileDirections[number]['value']
export type BubbleMotion = typeof bubbleMotions[number]['value']

const DIRECTION_KEY = 'memoh:mobile-direction'
const BUBBLE_KEY = 'memoh:mobile-bubble'

function isAllowed<T extends string>(value: string | null, allowed: readonly { value: T }[]): value is T {
  return allowed.some(option => option.value === value)
}

function readStored<T extends string>(key: string, allowed: readonly { value: T }[], fallback: T): T {
  const stored = localStorage.getItem(key)
  return isAllowed(stored, allowed) ? stored : fallback
}

export const direction = ref<MobileDirection>(readStored(DIRECTION_KEY, mobileDirections, 'baseline'))
export const bubbleMotion = ref<BubbleMotion>(readStored(BUBBLE_KEY, bubbleMotions, 'baseline'))

// `search` is the query string the page was opened with (see main.ts).
export function syncChoices(search: string) {
  const params = new URLSearchParams(search)
  const fromUrl = <T extends string>(param: string, allowed: readonly { value: T }[], target: Ref<T>) => {
    const value = params.get(param)
    if (isAllowed(value, allowed)) target.value = value
  }
  fromUrl('direction', mobileDirections, direction)
  fromUrl('bubble', bubbleMotions, bubbleMotion)

  const root = document.documentElement
  watch(direction, (value) => {
    localStorage.setItem(DIRECTION_KEY, value)
    if (value === 'baseline') {
      delete root.dataset.mobilePalette
      delete root.dataset.mobilePlatform
      return
    }
    root.dataset.mobilePalette = DIRECTION_PRESETS[value].palette
    root.dataset.mobilePlatform = DIRECTION_PRESETS[value].platform
  }, { immediate: true })
  watch(phoneSpec, (spec) => {
    localStorage.setItem(PHONE_SPEC_KEY, JSON.stringify(spec))
    for (const axis of phoneSpecAxes) {
      const choice = axis.choices.find(option => option.value === spec[axis.key])
      // The library default stays the library's: only a deviation is written.
      if (!choice || choice.value === axis.fallback) root.style.removeProperty(axis.token)
      else root.style.setProperty(axis.token, choice.css)
    }
  }, { immediate: true, deep: true })
  mobileNavMode.value = 'pager'
  watch(bubbleMotion, (value) => {
    localStorage.setItem(BUBBLE_KEY, value)
    bubbleSpringEnabled.value = value === 'spring'
  }, { immediate: true })
}
