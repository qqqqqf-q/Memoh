// Press feedback for the mobile shell: Material Web's ripple (<md-ripple> from
// @material/web), put on whatever the user presses.
//
// The ripple is the library's, unmodified: its surface, its press state machine
// (the touch delay that tells a tap from a scroll, the minimum press time,
// cancel) and its wave animation. This module only decides where a ripple goes.
//
//   - A press belongs to the nearest press surface (PRESSABLE), unless that is
//     a control whose own motion is its feedback (SELF_ANIMATED). The first
//     press gives the surface a ripple, and the ripple stays. <md-ripple> is a
//     persistent child that listens on its parent, so nothing is created or
//     restored per press.
//   - A surface may answer on one part of itself ([data-press-surface]): a
//     settings row that opens a menu answers on its trailing chevron only. That
//     ripple is not bound to the pointer; it is given the surface's click,
//     which <md-ripple> plays from its center, as it plays a keyboard
//     activation.
//   - A press on something nested in a surface that answers for itself — an
//     inner surface, a switch, an opted-out region ([data-press-none]) — must
//     not ripple the outer surface. Its ripple would still hear the bubbling
//     pointer events, so it is disabled for that press. This is also what keeps
//     it from sticking: <md-ripple> ends a press on the click, and an inner
//     control that stops its click from bubbling would leave the outer ripple
//     pressed.
//
// This is the dev-only way to try the ripple on the whole app without touching
// components. Attaching to arbitrary elements costs what a component rendering
// its own <md-ripple> would not:
//   - the host becomes position: relative when nothing else positions it
//     (mobile-directions.css), which re-anchors absolutely positioned children
//     that were anchored further up;
//   - the ripple is a first child the host's template does not know about. A
//     host whose content is re-rendered as text loses it and gets a new one on
//     its next press.
import '@material/web/ripple/ripple.js'
import type { MdRipple } from '@material/web/ripple/ripple.js'

const PRESSABLE = [
  'button',
  'a[href]',
  '[role="button"]',
  '[role="menuitem"]',
  '[role="menuitemradio"]',
  '[role="menuitemcheckbox"]',
  '[role="option"]',
  '[role="tab"]',
  '[role="radio"]',
  '[role="checkbox"]',
  // Rows that are not buttons (a settings row toggling its switch on click).
  '[data-mobile-pressable]',
].join(', ')

// Controls whose own motion is their feedback, and text entry. A segmented
// control's sliding thumb answers the press; a ripple on the segment painted
// over the thumb and left the newly selected segment gray.
const SELF_ANIMATED = '[role="switch"], [data-slot="switch"], [data-segment-item], input, textarea, select, [contenteditable="true"]'

const OPT_OUT = '[data-press-none]'
const PART = '[data-press-surface]'
const MOBILE_QUERY = '(width < 48rem)'

// Surface → its ripple. The ripple sits in the surface, or in its part.
const ripples = new WeakMap<Element, MdRipple>()
// Outer ripples disabled for the press in progress.
let muted: MdRipple[] = []

function findSurface(target: EventTarget | null): HTMLElement | null {
  if (!(target instanceof Element) || target.closest(OPT_OUT)) return null
  const surface = target.closest<HTMLElement>(`${PRESSABLE}, ${SELF_ANIMATED}`)
  if (!surface || surface.matches(SELF_ANIMATED)) return null
  if (surface.matches(':disabled, [aria-disabled="true"], [data-disabled]')) return null
  return surface
}

// <md-ripple> inherits its host's corners. A fully rounded control's radius
// (calc(infinity), about 3.4e7px) makes Chrome drop the rounded clip and paint
// nothing, so the corners are copied, clamped to half the shorter side.
function shapeLike(ripple: MdRipple, host: HTMLElement) {
  const style = getComputedStyle(host)
  const rect = host.getBoundingClientRect()
  const maxRadius = Math.min(rect.width, rect.height) / 2
  ripple.style.borderRadius = [style.borderTopLeftRadius, style.borderTopRightRadius, style.borderBottomRightRadius, style.borderBottomLeftRadius]
    .map(radius => `${Math.min(Number.parseFloat(radius) || 0, maxRadius)}px`)
    .join(' ')
}

function ensureRipple(surface: HTMLElement): MdRipple {
  const part = surface.querySelector<HTMLElement>(PART)
  const host = part ?? surface
  let ripple = ripples.get(surface)
  if (ripple?.parentElement !== host) {
    if (ripple) surface.removeEventListener('click', ripple)
    ripple = document.createElement('md-ripple')
    if (part) {
      // Unbound from pointer positions: only the surface's click reaches it.
      ripple.detach()
      surface.addEventListener('click', ripple)
    }
    host.dataset.rippleHost = ''
    host.prepend(ripple)
    ripples.set(surface, ripple)
  }
  shapeLike(ripple, host)
  return ripple
}

export function installPressFeel() {
  const mobile = window.matchMedia(MOBILE_QUERY)
  // mobile-directions.css turns the library's own press chrome off under this
  // attribute, so the two never stack.
  document.documentElement.dataset.mobileFeel = 'ripple'

  // Capture phase: the ripple is in place, listening on its surface, before the
  // same event reaches it.
  document.addEventListener('pointerdown', (event) => {
    for (const ripple of muted) ripple.disabled = false
    muted = []
    if (!mobile.matches || !event.isPrimary) return
    const surface = findSurface(event.target)
    const own = surface ? ensureRipple(surface) : null
    for (let el = event.target instanceof Element ? event.target : null; el; el = el.parentElement) {
      const ripple = ripples.get(el)
      if (!ripple || ripple === own) continue
      ripple.disabled = true
      muted.push(ripple)
    }
  }, { capture: true, passive: true })

  // Ripples stay attached once given, so at desktop width they are switched off
  // rather than left answering the mouse.
  mobile.addEventListener('change', () => {
    for (const ripple of document.querySelectorAll('md-ripple')) ripple.disabled = !mobile.matches
  })
}
