import { computed, effectScope, nextTick, ref, watch } from 'vue'
import { useLocalStorage } from '@vueuse/core'
import type { Pinia } from 'pinia'
import type { Router } from 'vue-router'
import { toast } from '@felinic/ui'
import i18n from '@/i18n'
import { buildSettingsNavGroups } from '@/components/settings-sidebar/nav-groups'
import { switcherBots } from '@/components/sidebar/bot-switcher-list'
import { hasOpenOverlay } from '@/shells/mobile/native-bridge'
import {
  dispatchMobileSchemaAction,
  registerMobileSchemaHost,
  resyncMobileSchemaPage,
  type MobileSchemaActionEvent,
} from '@/shells/mobile/schema-page'
import {
  dispatchIosBubbleMenuAction,
  dispatchIosChatJumpToBottom,
  dispatchIosComposerModelAction,
  dispatchIosComposerModelClosed,
  dispatchIosComposerEvent,
  getIosChromeBridge,
  hasIosNativeChrome,
  postIosChrome,
  setIosComposerInset,
} from '@/shells/mobile/ios-chat-extensions'

export {
  closeIosComposerModelPicker,
  copyIosPasteboard,
  hasIosNativeChrome,
  onIosBubbleMenuAction,
  onIosChatJumpToBottom,
  openIosComposerModelPicker,
  postIosChrome,
  registerIosComposerModelController,
  syncIosChatJumpToBottom,
  syncIosComposerModelState,
  triggerIosHaptic,
  type IosBubbleMenuActionEvent,
  type IosNativeComposerModelController,
  type IosNativeComposerModelGroup,
  type IosNativeComposerModelOption,
  type IosNativeComposerModelPayload,
  type IosNativeComposerReasoningOption,
} from '@/shells/mobile/ios-chat-extensions'
import { usePinnedBots } from '@/composables/usePinnedBots'
import { useChatStore } from '@/store/chat-list'
import { normalizedSessionMode, routeConversationLabel, sortByRecency } from '@/store/chat-list.utils'
import { useChatSelectionStore } from '@/store/chat-selection'
import { useUserStore } from '@/store/user'
import { useWorkspaceTabsStore } from '@/store/workspace-tabs'
import { hasBotPermission } from '@/utils/bot-permissions'
import { formatCalendarTime } from '@/utils/date-time'

export type IosHomeSubview = 'home' | 'files' | 'schedule'
export type IosHomeAction =
  | { type: 'search' }
  | { type: 'open-subview', view: 'files' | 'schedule' }
  | { type: 'close-subview' }

export const iosHomeSubview = ref<IosHomeSubview>('home')
export const iosHomeSubLabel = ref('')

const homeActionListeners = new Set<(action: IosHomeAction) => void>()

export function onIosHomeAction(fn: (action: IosHomeAction) => void): () => void {
  homeActionListeners.add(fn)
  return () => homeActionListeners.delete(fn)
}

function emitIosHomeAction(action: IosHomeAction): void {
  for (const fn of homeActionListeners) fn(action)
}

export interface IosNativeUsageOption {
  value: string
  label: string
  selected: boolean
}

export interface IosNativeUsageModelSlice {
  id: string
  label: string
  shortLabel: string
  provider: string
  inputTokens: number
  outputTokens: number
  totalTokens: number
  formattedTotal: string
  formattedInput: string
  formattedOutput: string
  sharePercent: string
}

export interface IosNativeUsageDailyPoint {
  day: string
  shortDay: string
  inputTokens: number
  outputTokens: number
  cacheReadTokens: number
  noCacheTokens: number
  cacheHitRate: number
}

export interface IosNativeUsageRecordItem {
  id: string
  time: string
  harness: string
  model: string
  provider: string
  inputFormatted: string
  outputFormatted: string
}

export interface IosNativeUsagePayload {
  labels: {
    title: string
    filters: string
    overview: string
    selectBot: string
    selectBotPlaceholder: string
    timeRange: string
    customRange: string
    dateFrom: string
    dateTo: string
    sessionType: string
    filterByModel: string
    totalInputTokens: string
    totalOutputTokens: string
    avgCacheHitRate: string
    totalReasoningTokens: string
    modelDistribution: string
    chartPie: string
    chartBar: string
    dailyTokens: string
    cacheBreakdown: string
    cacheHitRate: string
    totalInputSeries: string
    totalOutputSeries: string
    inputTokensSeries: string
    outputTokensSeries: string
    cacheReadSeries: string
    noCacheSeries: string
    tokens: string
    noData: string
    records: string
    noRecords: string
    colInput: string
    colOutput: string
    search: string
    noResults: string
  }
  selectedBotId: string
  selectedBotDisplay: string
  botOptions: IosNativeUsageOption[]
  activeRangePreset: '7d' | '30d' | '90d' | 'custom'
  showCustomDates: boolean
  timeRangeDisplay: string
  dateFromInclusive: string
  dateToInclusive: string
  rangeOptions: IosNativeUsageOption[]
  selectedSessionType: string
  selectedSessionTypeDisplay: string
  sessionTypeOptions: IosNativeUsageOption[]
  selectedModelId: string
  selectedModelDisplay: string
  modelOptions: IosNativeUsageOption[]
  hasSelectedBot: boolean
  isLoading: boolean
  isRefreshing: boolean
  hasData: boolean
  overview: {
    totalInput: string
    totalOutput: string
    avgCacheHitRate: string
    totalReasoning: string
  }
  modelChartType: 'pie' | 'bar'
  modelBreakdown: IosNativeUsageModelSlice[]
  dailySeries: IosNativeUsageDailyPoint[]
  isRecordsLoading: boolean
  isRecordsFetching: boolean
  recordsSummary: string
  recordsPage: number
  recordsTotalPages: number
  records: IosNativeUsageRecordItem[]
}

export interface IosNativeUsageActions {
  selectBot: (botId: string) => void
  setRangePreset: (preset: '7d' | '30d' | '90d' | 'custom') => void
  setCustomRange: (fromInclusive: string, toInclusive: string) => void
  setSessionType: (sessionType: string) => void
  setModel: (modelId: string) => void
  setChartType: (chartType: 'pie' | 'bar') => void
  setRecordsPage: (page: number) => void
  refresh: () => void
}

let activeUsageActions: IosNativeUsageActions | null = null
let lastUsageJson = ''

export function registerIosUsageController(actions: IosNativeUsageActions): () => void {
  activeUsageActions = actions
  return () => {
    if (activeUsageActions === actions) {
      activeUsageActions = null
    }
  }
}

export function syncIosNativeUsageState(payload: IosNativeUsagePayload, force = false): void {
  if (!hasIosNativeChrome()) return
  const json = JSON.stringify(payload)
  if (!force && json === lastUsageJson) return
  lastUsageJson = json
  postIosChrome({ type: 'usageSync', ...payload })
}

interface NativeChromeEvent {
  type: string
  id?: string
  text?: string
  focused?: boolean
  messageId?: string
  name?: string
  title?: string
  open?: boolean
  view?: string
  action?: string
  value?: string
  from?: string
  to?: string
  page?: number
  requestId?: number
  pageId?: string
  rowId?: string
  kind?: string
  actionId?: string
  stringValue?: string
  booleanValue?: boolean
  numberValue?: number
  fields?: Record<string, string>
}

interface WebkitChromeBridge {
  __onIosNativeChromeAction?: (payload: NativeChromeEvent) => void
  __onIosSystemAppearanceChanged?: (osTheme: 'dark' | 'light') => void
  __setIosInsets?: (statusTop: number, navBottom: number, safeBottom: number) => void
  __setIosComposerInset?: (bottomOcclusion: number, keyboardVisible: boolean) => void
  __handleNativeBack?: () => 'handled' | 'exit'
}

let nativeMobileNavOpenState = false

export function isIosMobileNavOpen(): boolean {
  return nativeMobileNavOpenState
}

let colorProbeCtx: CanvasRenderingContext2D | null = null

export function resolveColorToHex(cssColor: string, fallback = '#3299ff'): string {
  if (!cssColor) return fallback
  colorProbeCtx ??= document.createElement('canvas').getContext('2d')
  const ctx = colorProbeCtx
  if (!ctx) return fallback
  ctx.clearRect(0, 0, 1, 1)
  ctx.fillStyle = fallback
  ctx.fillStyle = cssColor
  ctx.fillRect(0, 0, 1, 1)
  const [r, g, b, a] = ctx.getImageData(0, 0, 1, 1).data
  if ((a ?? 0) < 10) return fallback
  return `#${[r, g, b].map(c => (c ?? 0).toString(16).padStart(2, '0')).join('')}`
}

const MODAL_OVERLAY_SELECTOR = '[role="dialog"][data-state="open"], [role="alertdialog"][data-state="open"]'
const NO_DRAWER_DRAG_SELECTOR = 'textarea, input, select, [contenteditable="true"], [data-slot="input-group"], [role="dialog"], [role="alertdialog"], [role="menu"]'
const EDITABLE_TEXT_SELECTOR = 'textarea, input, [contenteditable="true"]'
const PROSE_SELECT_CONTAINER_SELECTOR = '[data-chat-turn] .prose, [data-chat-turn] pre, [role="dialog"] pre'
const INTERACTIVE_CONTROL_SELECTOR = 'button, [data-button], [role="button"], [role="menuitem"], [role="option"]'
const SESSION_MODES = new Set(['chat', 'discuss', 'schedule'])
const NATIVE_SCHEMA_SETTINGS_ROUTES = new Set([
  'profile',
  'about',
])
const TOP_WEB_SETTINGS_ROUTES = new Set([
  'appearance',
  'bots',
  'providers',
  'runtimes',
  'supermarket',
  'people',
  'keyboard',
])

function findActiveSettingsDetailBack(): HTMLButtonElement | null {
  const candidates = document.querySelectorAll<HTMLButtonElement>('[data-settings-detail-back]')
  for (const btn of candidates) {
    if (btn.closest('[inert], .swap-leave-active, .swap-back-leave-active, .swap-forward-leave-active')) {
      continue
    }
    return btn
  }
  return null
}

function scrollsHorizontally(target: Element): boolean {
  for (let el: Element | null = target; el && el !== document.body; el = el.parentElement) {
    if (el.scrollWidth > el.clientWidth + 2) {
      const ox = getComputedStyle(el).overflowX
      if (ox === 'auto' || ox === 'scroll') return true
    }
  }
  return false
}

export function installIosNativeChrome(pinia: Pinia, router: Router): void {
  const handler = getIosChromeBridge()
  if (!handler) return

  const win = window as unknown as WebkitChromeBridge
  const root = document.documentElement
  root.dataset.iosNativeChrome = ''

  registerMobileSchemaHost({
    syncPage: (page) => {
      postIosChrome({ type: 'schemaSync', page })
    },
  })

  // Pre-warm native-rendered Settings page chunks so tapping `Usage`, `Appearance`,
  // `Account`, or `About` in the Native Settings List mounts its Vue controller
  // synchronously on the very first tap.
  void import('@/pages/usage/index.vue').catch(() => {})
  void import('@/pages/appearance/index.vue').catch(() => {})
  void import('@/pages/profile/index.vue').catch(() => {})
  void import('@/pages/about/index.vue').catch(() => {})
  // Mobile Home's `Bot Settings` tool and the Settings list's `Bots` row push
  // these routes; warming them keeps the first push over LAN Wi-Fi from
  // stalling on a Vite chunk fetch mid-transition.
  void import('@/pages/bots/index.vue').catch(() => {})
  void import('@/pages/bots/detail.vue').catch(() => {})

  win.__setIosInsets = (statusTop: number, navBottom: number, safeBottom: number) => {
    root.style.setProperty('--ios-status-top', `${statusTop}px`)
    root.style.setProperty('--ios-nav-bottom', `${navBottom}px`)
    root.style.setProperty('--safe-area-inset-top', `${statusTop}px`)
    root.style.setProperty('--safe-area-inset-bottom', `${safeBottom}px`)
  }

  // Height the native Liquid Glass composer (plus keyboard, when up) covers at
  // the bottom of the web view. Web stacks above it (attachments, slash list,
  // ask_user, approvals) dock at this offset.
  root.style.setProperty('--ios-composer-bottom-offset', '0px')
  win.__setIosComposerInset = (bottomOcclusion: number, keyboardVisible: boolean) => {
    const px = Math.max(0, Math.round(bottomOcclusion))
    root.style.setProperty('--ios-composer-bottom-offset', `${px}px`)
    setIosComposerInset(px, keyboardVisible)
  }

  const updateVisualViewportKeyboardInset = () => {
    const vv = window.visualViewport
    if (!vv) return
    const keyboardHeight = Math.max(0, Math.round(window.innerHeight - (vv.offsetTop + vv.height)))
    root.style.setProperty('--ios-keyboard-inset', `${keyboardHeight}px`)
  }
  window.visualViewport?.addEventListener('resize', updateVisualViewportKeyboardInset, { passive: true })
  window.visualViewport?.addEventListener('scroll', updateVisualViewportKeyboardInset, { passive: true })
  updateVisualViewportKeyboardInset()

  const workspaceTabs = useWorkspaceTabsStore(pinia)
  const chatStore = useChatStore(pinia)
  const selectionStore = useChatSelectionStore(pinia)
  const userStore = useUserStore(pinia)

  // Read `settings.theme` through reactive `pinia.state` (with `localStorage` fallback
  // before `App.vue` mounts) because `useSettingsStore` calls `useI18n()` in setup.
  const readThemePreference = (): 'light' | 'dark' | 'system' => {
    const settingsState = pinia.state.value.settings as { theme?: string } | undefined
    const raw = settingsState?.theme ?? localStorage.getItem('theme') ?? 'system'
    return (raw === 'light' || raw === 'dark') ? raw : 'system'
  }
  const { sortBots } = usePinnedBots()
  const botOrder = useLocalStorage<string[]>('bot-order', [])
  const t = i18n.global.t

  // Track whether Settings / Bot Detail / Files / Schedule was launched from
  // the native Mobile Home page so backing out lands right back on Mobile Home.
  const returnToMobileNavOnChat = ref(false)
  const returnToMobileNavOnSubviewClose = ref(false)
  const directBotSettingsFromNav = ref(false)

  function resolveBackToChatRoute() {
    const botId = (selectionStore.currentBotId ?? '').trim()
    if (!botId) return { name: 'home' as const }
    const botName = chatStore.bots.find(b => b.id === botId)?.name ?? botId
    return { name: 'bot' as const, params: { botName } }
  }

  function readI18nLocale(): string {
    const loc = i18n.global.locale as string | { value: string }
    return (typeof loc === 'string' ? loc : loc.value) || 'zh'
  }

  const modalOverlayOpen = ref(false)
  const settingsDetailBackVisible = ref(false)
  const themeState = ref({ dark: root.classList.contains('dark'), canvas: '#ffffff' })
  const activePanelTitle = ref('')

  const refreshTheme = () => {
    const dark = root.classList.contains('dark')
    const settingsShell = document.querySelector<HTMLElement>('[data-settings-content-shell]')
    const probeEl = settingsShell ?? root
    const rawBg = getComputedStyle(probeEl).getPropertyValue('--background').trim()
      || getComputedStyle(root).getPropertyValue('--background').trim()
    const canvas = resolveColorToHex(rawBg, dark ? '#000000' : '#ffffff')
    if (themeState.value.dark !== dark || themeState.value.canvas !== canvas) {
      themeState.value = { dark, canvas }
    }
  }

  const refreshDomFlags = () => {
    modalOverlayOpen.value = document.querySelector(MODAL_OVERLAY_SELECTOR) !== null
    settingsDetailBackVisible.value = findActiveSettingsDetailBack() !== null
  }

  new MutationObserver(() => {
    refreshTheme()
    refreshDomFlags()
  }).observe(document.body ?? root, {
    subtree: true,
    childList: true,
    attributes: true,
    attributeFilter: ['data-state', 'class', 'data-mobile-palette', 'data-mobile-platform', 'data-color-scheme'],
  })
  new MutationObserver(refreshTheme).observe(root, { attributes: true })
  window.matchMedia('(prefers-color-scheme: dark)').addEventListener('change', () => {
    nextTick(() => {
      refreshTheme()
      requestAnimationFrame(refreshTheme)
    })
  })
  refreshTheme()
  refreshDomFlags()

  win.__onIosSystemAppearanceChanged = (osTheme: 'dark' | 'light') => {
    if (readThemePreference() === 'system') {
      root.classList.toggle('dark', osTheme === 'dark')
      root.style.colorScheme = osTheme
    }
    refreshTheme()
    requestAnimationFrame(refreshTheme)
  }

  // Prevent iOS Safari / WKWebView text selection & callout (`拷贝/翻译/共享`) anywhere outside
  // editable fields (`textarea`/`input`) and actual chat message prose / code blocks.
  // Only the prose/pre block directly touched on `pointerdown` opts into `user-select: text`,
  // so holding empty chat/welcome space, safe-area margins, composer dock, or Web Settings rows
  // has zero selectable DOM text in the document for WebKit's UITextInteraction to snap onto.
  let activeSelectableBlock: HTMLElement | null = null
  const setActiveSelectableBlock = (next: HTMLElement | null) => {
    if (activeSelectableBlock === next) return
    if (activeSelectableBlock) {
      delete activeSelectableBlock.dataset.iosAllowSelect
    }
    activeSelectableBlock = next
    if (next) {
      next.dataset.iosAllowSelect = ''
    }
  }

  const isAllowedSelectionTarget = (node: Node | null): boolean => {
    const el = node instanceof Element ? node : node?.parentElement ?? null
    if (!el) return false
    if (el.closest(EDITABLE_TEXT_SELECTOR)) return true
    if (el.closest(INTERACTIVE_CONTROL_SELECTOR)) return false
    return Boolean(activeSelectableBlock && activeSelectableBlock.contains(el))
  }

  const isIosBubbleMenuTarget = (node: Node | null): boolean => {
    const el = node instanceof Element ? node : node?.parentElement ?? null
    return Boolean(el?.closest('a[data-ios-bubble-menu]'))
  }

  const blockAccidentalChromeSelection = (e: Event) => {
    const targetNode = e.target instanceof Node ? e.target : null
    if (e.type === 'contextmenu' && isIosBubbleMenuTarget(targetNode)) {
      return
    }
    if (!isAllowedSelectionTarget(targetNode)) {
      e.preventDefault()
    }
  }
  document.addEventListener('selectstart', blockAccidentalChromeSelection, { capture: true })
  document.addEventListener('contextmenu', blockAccidentalChromeSelection, { capture: true })
  document.addEventListener('selectionchange', () => {
    if (document.activeElement instanceof Element && document.activeElement.matches(EDITABLE_TEXT_SELECTOR)) {
      return
    }
    const sel = window.getSelection()
    if (!sel || sel.isCollapsed) return
    if (!isAllowedSelectionTarget(sel.anchorNode) || !isAllowedSelectionTarget(sel.focusNode)) {
      sel.removeAllRanges()
    }
  })

  // Notify UIKit immediately if a touch starts inside a horizontal scroller (e.g. wide code block)
  // or text input so the native 120Hz pager pan never steals horizontal scrolling or text editing.
  let lastPanBlocked = false
  const clearPanBlock = () => {
    if (lastPanBlocked) {
      lastPanBlocked = false
      postIosChrome({ type: 'panBlock', blocked: false })
    }
  }
  document.addEventListener('focusout', clearPanBlock, { capture: true, passive: true })
  document.addEventListener('pointerup', clearPanBlock, { capture: true, passive: true })
  document.addEventListener('pointercancel', clearPanBlock, { capture: true, passive: true })
  document.addEventListener(
    'pointerdown',
    (e) => {
      if (!e.isPrimary || !(e.target instanceof Element)) {
        setActiveSelectableBlock(null)
        return
      }
      if (e.target.closest(EDITABLE_TEXT_SELECTOR) || e.target.closest(INTERACTIVE_CONTROL_SELECTOR)) {
        setActiveSelectableBlock(null)
      }
      else {
        const proseBlock = e.target.closest<HTMLElement>(PROSE_SELECT_CONTAINER_SELECTOR)
        setActiveSelectableBlock(proseBlock)
        if (!proseBlock) {
          window.getSelection()?.removeAllRanges()
        }
      }
      const blocked = Boolean(e.target.closest(NO_DRAWER_DRAG_SELECTOR)) || scrollsHorizontally(e.target)
      if (blocked !== lastPanBlocked) {
        lastPanBlocked = blocked
        postIosChrome({ type: 'panBlock', blocked })
      }
    },
    { capture: true, passive: true },
  )

  let lastReportedY = -1
  const syncActiveScrollOffset = () => {
    const chatScroller = document.querySelector<HTMLElement>('[data-chat-scroll-area] [data-slot="scroll-area-viewport"]')
    const settingsScroller = document.querySelector<HTMLElement>('[data-settings-content-scroll]')
    const settingsCoverActive = 'iosNativeSettingsCover' in root.dataset
    const activeScroller = (!settingsCoverActive && settingsScroller && settingsScroller.offsetParent !== null)
      ? settingsScroller
      : chatScroller
    const y = Math.max(0, Math.min(200, Math.round(activeScroller?.scrollTop ?? 0)))
    lastReportedY = y
    postIosChrome({ type: 'scroll', y })
  }

  function updateNativeSettingsCoverFlag() {
    const route = router.currentRoute.value
    const routeName = String(route.name ?? '')
    const coveredByNativeSettings = route.path === '/settings'
      || route.path === '/settings/'
      || route.name === 'usage'
      || NATIVE_SCHEMA_SETTINGS_ROUTES.has(routeName)
    if (coveredByNativeSettings) {
      root.dataset.iosNativeSettingsCover = ''
    }
    else {
      delete root.dataset.iosNativeSettingsCover
    }
  }

  let titleSub: { dispose: () => void } | null = null
  const scope = effectScope()

  scope.run(() => {
    watch(
      () => workspaceTabs.mobileNavOpen,
      (open) => {
        nativeMobileNavOpenState = open
      },
      { immediate: true },
    )

    watch(
      () => readThemePreference(),
      () => {
        nextTick(() => {
          refreshTheme()
          requestAnimationFrame(refreshTheme)
        })
      },
    )

    watch(
      () => router.currentRoute.value.fullPath,
      () => {
        clearPanBlock()
        updateNativeSettingsCoverFlag()
        nextTick(() => {
          refreshTheme()
          refreshDomFlags()
          requestAnimationFrame(syncActiveScrollOffset)
        })
      },
      { immediate: true },
    )

    watch(
      () => router.currentRoute.value.path,
      (path, prevPath) => {
        if (!path.startsWith('/settings/bots/')) {
          directBotSettingsFromNav.value = false
        }
        const wasSettings = Boolean(prevPath && prevPath.startsWith('/settings'))
        const nowChat = !path.startsWith('/settings') && (router.currentRoute.value.name === 'home' || router.currentRoute.value.name === 'bot')
        if (wasSettings && nowChat && returnToMobileNavOnChat.value) {
          returnToMobileNavOnChat.value = false
          workspaceTabs.openMobileNav()
        }
      },
    )

    watch(
      () => [workspaceTabs.activeId, workspaceTabs.api] as const,
      ([id, dock]) => {
        titleSub?.dispose()
        titleSub = null
        const panel = id ? dock?.getPanel(id) : undefined
        activePanelTitle.value = panel?.api.title ?? ''
        if (panel) {
          titleSub = panel.api.onDidTitleChange(() => {
            activePanelTitle.value = panel.api.title ?? ''
          })
        }
        if (iosHomeSubview.value !== 'home' && !workspaceTabs.activePanelIsChat) {
          returnToMobileNavOnSubviewClose.value = false
          emitIosHomeAction({ type: 'close-subview' })
        }
      },
      { immediate: true },
    )

    const orderedBots = computed(() =>
      switcherBots(chatStore.bots, sortBots, botOrder.value),
    )

    const visibleSessions = computed(() => {
      const locale = readI18nLocale()
      return sortByRecency(
        chatStore.sessions.filter(session => SESSION_MODES.has(normalizedSessionMode(session))
          && !chatStore.isSessionTentative(session.id)),
      ).map(s => ({
        id: s.id,
        title: (s.title ?? '').trim() || routeConversationLabel(s) || t('chat.untitledSession'),
        time: formatCalendarTime(s.updated_at ?? s.created_at, { locale, hour12: false }),
        selected: s.id === selectionStore.sessionId,
      }))
    })

    // Exact same source of truth as apps/web/src/components/settings-sidebar/index.vue
    const settingsGroups = computed(() => {
      void readI18nLocale()
      return buildSettingsNavGroups(t, userStore.userInfo.role).map(group => ({
        key: group.key,
        label: group.label ?? '',
        items: group.items.map(item => ({
          name: item.name,
          title: item.title,
          icon: item.iconKey,
          surface: item.name === 'usage'
            ? 'native-usage'
            : (NATIVE_SCHEMA_SETTINGS_ROUTES.has(item.name) ? 'native-schema' : 'web'),
        })),
      }))
    })

    const chromePayload = computed(() => {
      void readI18nLocale()
      const route = router.currentRoute.value
      const isChatRoute = route.name === 'home' || route.name === 'bot'
      const isSettingsRoute = route.path.startsWith('/settings')
      const isBotDetail = route.name === 'bot-detail'
      const botDetailTabOpen = isBotDetail && typeof route.query.tab === 'string' && route.query.tab.length > 0
      const isAppArea = isChatRoute || isSettingsRoute

      const bots = orderedBots.value.map(b => ({
        id: b.id ?? '',
        name: b.display_name || b.name || b.id || '',
        rawName: b.name ?? b.id ?? '',
        selected: b.id === chatStore.currentBotId,
      })).filter(b => b.id !== '')

      const currentBot = orderedBots.value.find(b => b.id === chatStore.currentBotId)
        ?? chatStore.bots.find(b => b.id === chatStore.currentBotId)
        ?? null
      const botLabel = currentBot?.display_name || currentBot?.name || 'Memoh'
      const perms = currentBot?.current_user_permissions ?? []
      const canWorkspaceRead = hasBotPermission(perms, 'workspace_read')
      const canWorkspaceExec = hasBotPermission(perms, 'workspace_exec')
      const canManage = hasBotPermission(perms, 'manage')

      const homeTools: Array<{ id: string, label: string, icon: string }> = []
      if (canWorkspaceRead) {
        homeTools.push({ id: 'files', label: t('chat.activityBar.files'), icon: 'files' })
      }
      homeTools.push({ id: 'schedule', label: t('chat.activityBar.schedule'), icon: 'schedule' })
      if (chatStore.currentBotId) {
        homeTools.push({ id: 'bot-settings', label: t('chat.botSettings'), icon: 'bot-settings' })
      }

      const labels = {
        recents: t('chat.recents'),
        searchSessions: t('chat.searchSessions'),
        noSearchResults: t('chat.noSearchResults'),
        settings: t('sidebar.settings'),
        usage: t('usage.title'),
        newSession: t('chat.newSession'),
        noSessions: t('chat.noSessions'),
        rename: t('common.rename'),
        delete: t('common.delete'),
        renameTitle: t('chat.renameSession'),
        deleteTitle: t('chat.deleteSession'),
        deleteConfirm: t('chat.deleteSessionConfirm'),
        cancel: t('common.cancel'),
        confirm: t('common.confirm'),
        backToChat: t('settings.backToChat'),
        switchBot: t('sidebar.switchBot'),
      }

      const baseState = {
        theme: themeState.value.dark ? 'dark' : 'light',
        themePreference: readThemePreference(),
        canvasColor: themeState.value.canvas,
        overlayOpen: modalOverlayOpen.value,
        bots,
        sessions: visibleSessions.value,
        hasMoreSessions: chatStore.hasMoreSessions,
        loadingSessions: chatStore.loadingChats || chatStore.loadingMoreSessions,
        homeTools,
        settingsGroups: settingsGroups.value,
        labels,
      }

      if (!isAppArea || !workspaceTabs.isMobile) {
        return {
          ...baseState,
          barHidden: true,
          stackTarget: 'hidden',
          canSwipeBack: false,
          returnToDrawerOnBack: false,
          canOpenDrawer: false,
          mobileNavOpen: false,
          webSettingsCanPopToSettingsList: false,
          webSettingsTitle: '',
          mode: 'hidden',
        }
      }

      // Direct Bot Settings launched from Mobile Home (`home.tool.bot-settings`):
      // stays on root Web host so `<` from the Bot Settings master list goes straight back to Mobile Home.
      if (isBotDetail && directBotSettingsFromNav.value) {
        const backLandsOnDrawer = !botDetailTabOpen
          && !settingsDetailBackVisible.value
          && returnToMobileNavOnChat.value
        return {
          ...baseState,
          barHidden: false,
          stackTarget: 'direct-bot-detail',
          canSwipeBack: true,
          returnToDrawerOnBack: backLandsOnDrawer,
          canOpenDrawer: false,
          mobileNavOpen: false,
          webSettingsCanPopToSettingsList: false,
          webSettingsTitle: botDetailTabOpen ? '' : t('chat.botSettings'),
          mode: botDetailTabOpen ? 'bot-detail-tab' : 'bot-detail-list',
          leftIcon: 'back',
          title: botDetailTabOpen ? '' : t('chat.botSettings'),
          subtitle: '',
          rightKind: 'none',
          menuItems: [],
        }
      }

      // Settings routes:
      // - `/settings` -> Native Settings Index List (`NativeSettingsListViewController`)
      // - `/settings/usage` -> Native Usage Page (`NativeUsageViewController`)
      // - All other `/settings/*` -> Existing Web Settings page inside `NativeWebSettingsHostViewController`
      if (isSettingsRoute) {
        const isListView = route.path === '/settings' || route.path === '/settings/'
        const isUsageView = route.name === 'usage'

        if (isListView) {
          return {
            ...baseState,
            barHidden: false,
            stackTarget: 'settings-list',
            canSwipeBack: true,
            returnToDrawerOnBack: returnToMobileNavOnChat.value,
            canOpenDrawer: false,
            mobileNavOpen: workspaceTabs.mobileNavOpen,
            webSettingsCanPopToSettingsList: false,
            webSettingsTitle: '',
            mode: 'settings-list',
            leftIcon: 'back',
            title: t('sidebar.settings'),
            subtitle: '',
            rightKind: 'none',
            menuItems: [],
          }
        }

        if (isUsageView) {
          return {
            ...baseState,
            barHidden: false,
            stackTarget: 'settings-usage',
            canSwipeBack: true,
            returnToDrawerOnBack: false,
            canOpenDrawer: false,
            mobileNavOpen: workspaceTabs.mobileNavOpen,
            webSettingsCanPopToSettingsList: false,
            webSettingsTitle: '',
            mode: 'settings-usage',
            leftIcon: 'back',
            title: t('usage.title'),
            subtitle: '',
            rightKind: 'none',
            menuItems: [],
          }
        }

        const routeNameStr = String(route.name ?? '')
        if (NATIVE_SCHEMA_SETTINGS_ROUTES.has(routeNameStr)) {
          const matchedTitle = settingsGroups.value
            .flatMap(g => g.items)
            .find(i => i.name === routeNameStr)?.title ?? ''
          return {
            ...baseState,
            barHidden: false,
            stackTarget: 'native-schema',
            schemaPageId: routeNameStr,
            canSwipeBack: true,
            returnToDrawerOnBack: false,
            canOpenDrawer: false,
            mobileNavOpen: workspaceTabs.mobileNavOpen,
            webSettingsCanPopToSettingsList: false,
            webSettingsTitle: '',
            mode: 'native-schema',
            leftIcon: 'back',
            title: matchedTitle,
            subtitle: '',
            rightKind: 'none',
            menuItems: [],
          }
        }

        const canPopToSettingsList = TOP_WEB_SETTINGS_ROUTES.has(routeNameStr)
          && !settingsDetailBackVisible.value
          && !modalOverlayOpen.value
        const webSettingsTitle = (isBotDetail && !botDetailTabOpen)
          ? t('chat.botSettings')
          : ''

        return {
          ...baseState,
          barHidden: false,
          stackTarget: 'settings-web',
          canSwipeBack: true,
          returnToDrawerOnBack: false,
          canOpenDrawer: false,
          mobileNavOpen: workspaceTabs.mobileNavOpen,
          webSettingsCanPopToSettingsList: canPopToSettingsList,
          webSettingsTitle,
          mode: 'settings-web',
          leftIcon: 'back',
          title: webSettingsTitle,
          subtitle: '',
          rightKind: 'none',
          menuItems: [],
        }
      }

      // Hosted Files / Schedule subview launched from Mobile Home
      if (iosHomeSubview.value !== 'home') {
        return {
          ...baseState,
          barHidden: false,
          stackTarget: 'home-subview',
          canSwipeBack: true,
          returnToDrawerOnBack: returnToMobileNavOnSubviewClose.value,
          canOpenDrawer: false,
          mobileNavOpen: false,
          webSettingsCanPopToSettingsList: false,
          webSettingsTitle: '',
          mode: 'home-subview',
          leftIcon: 'back',
          title: iosHomeSubLabel.value || botLabel,
          subtitle: botLabel,
          rightKind: 'none',
          menuItems: [],
        }
      }

      // Chat or Secondary Workspace Panel (Terminal / Browser / Desktop / File Preview)
      const activeIsChat = workspaceTabs.activePanelIsChat
      let title = botLabel
      let subtitle = ''
      if (!activeIsChat) {
        title = activePanelTitle.value || botLabel
        subtitle = botLabel
      }
      else if (selectionStore.sessionId && !chatStore.isSessionTentative(selectionStore.sessionId)) {
        title = chatStore.activeSession?.title?.trim()
          || routeConversationLabel(chatStore.activeSession)
          || t('chat.untitledSession')
        subtitle = botLabel
      }

      const menuItems: Array<{ id: string, title: string, icon: string, destructive?: boolean }> = []
      if (chatStore.currentBotId) {
        menuItems.push({ id: 'new-chat', title: t('chat.newSession'), icon: 'new-session' })
      }
      if (canWorkspaceExec) {
        menuItems.push({ id: 'new-terminal', title: t('chat.tabBarToolkit.newTerminal'), icon: 'terminal' })
      }
      if (canManage) {
        menuItems.push({ id: 'open-browser', title: t('chat.tabBarToolkit.openBrowser'), icon: 'globe' })
        menuItems.push({ id: 'open-desktop', title: t('chat.tabBarToolkit.openDesktop'), icon: 'runtimes' })
      }
      menuItems.push({ id: 'open-settings', title: t('sidebar.settings'), icon: 'settings' })
      if (!activeIsChat) {
        menuItems.push({ id: 'close-panel', title: t('chat.topBar.closePanel'), icon: 'xmark', destructive: true })
      }

      const drawerOpen = activeIsChat && workspaceTabs.mobileNavOpen

      return {
        ...baseState,
        barHidden: false,
        stackTarget: 'chat',
        canSwipeBack: !activeIsChat || modalOverlayOpen.value,
        returnToDrawerOnBack: false,
        canOpenDrawer: activeIsChat && !modalOverlayOpen.value,
        mobileNavOpen: drawerOpen,
        webSettingsCanPopToSettingsList: false,
        webSettingsTitle: '',
        mode: 'chat',
        leftIcon: activeIsChat ? 'chevron.left' : 'back',
        title,
        subtitle: subtitle === title ? '' : subtitle,
        rightKind: menuItems.length > 0 ? (activeIsChat ? 'add' : 'more') : 'none',
        menuItems,
      }
    })

    let lastJson = ''
    watch(
      chromePayload,
      (payload) => {
        if (payload.barHidden) root.dataset.iosBarHidden = ''
        else delete root.dataset.iosBarHidden

        const json = JSON.stringify(payload)
        if (json === lastJson) return
        lastJson = json
        postIosChrome({ type: 'sync', ...payload })
      },
      { immediate: true },
    )
  })

  // Report inner scroll offset so UINavigationBar progressive edge blur tracks real scrolling.
  let rafId = 0
  document.addEventListener(
    'scroll',
    (e) => {
      const target = e.target
      if (!(target instanceof HTMLElement)) return
      if (!target.matches('.overflow-y-auto, .overflow-auto, [data-slot="scroll-area-viewport"], [data-settings-content-scroll]')) return
      if ('iosNativeSettingsCover' in root.dataset && target.matches('[data-settings-content-scroll]')) return
      const y = Math.max(0, Math.min(200, Math.round(target.scrollTop)))
      if (y === lastReportedY) return
      if (rafId) cancelAnimationFrame(rafId)
      rafId = requestAnimationFrame(() => {
        rafId = 0
        if (y === lastReportedY) return
        lastReportedY = y
        postIosChrome({ type: 'scroll', y })
      })
    },
    { capture: true, passive: true },
  )

  function performStepBack(keepDrawerOpen = false): void {
    // 1. Hosted Files / Schedule subview returns to Mobile Home
    if (iosHomeSubview.value !== 'home') {
      const reopenNav = keepDrawerOpen || returnToMobileNavOnSubviewClose.value
      returnToMobileNavOnSubviewClose.value = false
      emitIosHomeAction({ type: 'close-subview' })
      if (reopenNav) {
        workspaceTabs.openMobileNav()
      }
      return
    }
    // 2. Secondary workspace panel (Terminal / Browser / Desktop / File preview) returns to Chat
    const route = router.currentRoute.value
    const isChatRoute = route.name === 'home' || route.name === 'bot'
    if (isChatRoute && !modalOverlayOpen.value && !workspaceTabs.activePanelIsChat) {
      workspaceTabs.activateChatPanel()
      return
    }
    // 3. In-page DetailPane (Providers -> Detail, Bot Agents -> Detail, Bot Apps -> Detail, etc.)
    if (route.path.startsWith('/settings') && !modalOverlayOpen.value) {
      const detailBack = findActiveSettingsDetailBack()
      if (detailBack) {
        detailBack.click()
        return
      }
    }
    if (keepDrawerOpen) {
      returnToMobileNavOnChat.value = true
    }
    // 4. Unified app back stack (overlays -> useNativeBack handlers -> route pop)
    win.__handleNativeBack?.()
  }

  win.__onIosNativeChromeAction = (event) => {
    switch (event.type) {
      case 'nativeBack':
        performStepBack(false)
        break
      case 'nativeBackToDrawer':
        performStepBack(true)
        break
      case 'leftTap': {
        const route = router.currentRoute.value
        if (route.path.startsWith('/settings') || iosHomeSubview.value !== 'home' || !workspaceTabs.activePanelIsChat) {
          performStepBack(false)
          return
        }
        if (hasOpenOverlay()) {
          document.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape', bubbles: true }))
        }
        returnToMobileNavOnChat.value = false
        workspaceTabs.openMobileNav()
        break
      }
      case 'setMobileNavOpen': {
        const open = Boolean(event.open)
        if (open) {
          returnToMobileNavOnChat.value = false
          workspaceTabs.openMobileNav()
        }
        else {
          workspaceTabs.closeMobileNav()
        }
        break
      }
      case 'selectBot': {
        const botId = event.id ?? ''
        const bot = chatStore.bots.find(b => b.id === botId)
        if (!bot || botId === chatStore.currentBotId) return
        void Promise.all([
          chatStore.selectBot(botId),
          router.replace({ name: 'bot', params: { botName: bot.name ?? botId } }),
        ])
        break
      }
      case 'selectSession': {
        const sessionId = event.id ?? ''
        if (!sessionId) return
        returnToMobileNavOnChat.value = false
        workspaceTabs.openSessionChat({ sessionId, title: event.title ?? '' })
        workspaceTabs.closeMobileNav()
        break
      }
      case 'newSession':
        if (!chatStore.currentBotId) return
        returnToMobileNavOnChat.value = false
        workspaceTabs.openDraftChat({ title: t('chat.newSession'), explicitSelection: false })
        workspaceTabs.closeMobileNav()
        break
      case 'renameSession': {
        const sessionId = event.id ?? ''
        const nextTitle = (event.title ?? '').trim()
        if (!sessionId || !nextTitle) return
        void chatStore.renameSession(sessionId, nextTitle).catch(() => {
          toast.error(t('chat.renameSessionFailed'))
        })
        break
      }
      case 'deleteSession': {
        const sessionId = event.id ?? ''
        if (!sessionId) return
        void chatStore.removeSession(sessionId).catch(() => {
          toast.error(t('common.loadFailed'))
        })
        break
      }
      case 'loadMoreSessions':
        if (chatStore.hasMoreSessions && !chatStore.loadingMoreSessions && !chatStore.loadingChats) {
          void chatStore.loadMoreSessions()
        }
        break
      // Native already slid Mobile Home away on the touch frame. Close the
      // mobile nav synchronously, before any flag mutation or route push, so
      // the chrome payload never emits an intermediate `mobileNavOpen: true`
      // echo that would yank the native pager back open mid-slide.
      case 'openHomeSubview': {
        const view = event.view === 'files' ? 'files' : 'schedule'
        workspaceTabs.closeMobileNav()
        returnToMobileNavOnSubviewClose.value = true
        emitIosHomeAction({ type: 'open-subview', view })
        break
      }
      case 'openSettingsFromNav':
        directBotSettingsFromNav.value = false
        returnToMobileNavOnChat.value = false
        void (async () => {
          await router.push('/settings').catch(() => {})
          updateNativeSettingsCoverFlag()
        })()
        break
      case 'dismissSettingsSheet': {
        returnToMobileNavOnChat.value = false
        const cur = router.currentRoute.value
        if (cur.path.startsWith('/settings')) {
          const prevBack = String((window.history.state as { back?: unknown } | null)?.back ?? '')
          const prevPath = prevBack.split('?')[0]?.split('#')[0] ?? ''
          if (prevPath && !prevPath.startsWith('/settings')) {
            router.back()
          }
          else {
            void router.replace(resolveBackToChatRoute())
          }
        }
        break
      }
      case 'openBotSettingsFromNav': {
        const bot = chatStore.bots.find(b => b.id === chatStore.currentBotId)
        const botName = bot?.name ?? chatStore.currentBotId ?? ''
        if (!botName) return
        workspaceTabs.closeMobileNav()
        directBotSettingsFromNav.value = true
        returnToMobileNavOnChat.value = true
        void (async () => {
          await router.push({ name: 'bot-detail', params: { botName } }).catch(() => {})
          updateNativeSettingsCoverFlag()
        })()
        break
      }
      case 'openSettingsItem': {
        const itemName = event.name ?? ''
        if (!itemName) return
        directBotSettingsFromNav.value = false
        if (itemName === 'usage' || NATIVE_SCHEMA_SETTINGS_ROUTES.has(itemName)) {
          void router.push({ name: itemName } as Parameters<typeof router.push>[0]).then(() => {
            updateNativeSettingsCoverFlag()
            if (NATIVE_SCHEMA_SETTINGS_ROUTES.has(itemName)) {
              resyncMobileSchemaPage(itemName)
            }
          }).catch(() => {})
          return
        }
        const requestId = event.requestId ?? 0
        void (async () => {
          await router.push({ name: itemName } as Parameters<typeof router.push>[0]).catch(() => {})
          updateNativeSettingsCoverFlag()
          await nextTick()
          requestAnimationFrame(() => {
            syncActiveScrollOffset()
            postIosChrome({ type: 'webSettingsRouteReady', requestId, name: itemName })
          })
        })()
        break
      }
      case 'didPopToSettingsList': {
        const cur = router.currentRoute.value
        if (cur.path.startsWith('/settings') && cur.path !== '/settings' && cur.path !== '/settings/') {
          const prevBack = String((window.history.state as { back?: unknown } | null)?.back ?? '')
          const prevPath = prevBack.split('?')[0]?.split('#')[0] ?? ''
          if (prevPath === '/settings' || prevPath === '/settings/') {
            router.back()
          }
          else {
            void router.replace('/settings')
          }
        }
        break
      }
      case 'didPopSettingsListToChat': {
        returnToMobileNavOnChat.value = false
        const cur = router.currentRoute.value
        if (cur.path.startsWith('/settings')) {
          const prevBack = String((window.history.state as { back?: unknown } | null)?.back ?? '')
          const prevPath = prevBack.split('?')[0]?.split('#')[0] ?? ''
          if (prevPath && !prevPath.startsWith('/settings')) {
            router.back()
          }
          else {
            void router.replace(resolveBackToChatRoute())
          }
        }
        break
      }
      case 'returnSettingsListToDrawer': {
        returnToMobileNavOnChat.value = false
        workspaceTabs.openMobileNav()
        const cur = router.currentRoute.value
        if (cur.path.startsWith('/settings')) {
          const prevBack = String((window.history.state as { back?: unknown } | null)?.back ?? '')
          const prevPath = prevBack.split('?')[0]?.split('#')[0] ?? ''
          if (prevPath && !prevPath.startsWith('/settings')) {
            router.back()
          }
          else {
            void router.replace(resolveBackToChatRoute())
          }
        }
        break
      }
      case 'usageAction': {
        if (!activeUsageActions) return
        switch (event.action) {
          case 'selectBot':
            if (typeof event.value === 'string') activeUsageActions.selectBot(event.value)
            break
          case 'setRangePreset':
            if (event.value === '7d' || event.value === '30d' || event.value === '90d' || event.value === 'custom') {
              activeUsageActions.setRangePreset(event.value)
            }
            break
          case 'setCustomRange':
            if (typeof event.from === 'string' && typeof event.to === 'string') {
              activeUsageActions.setCustomRange(event.from, event.to)
            }
            break
          case 'setSessionType':
            if (typeof event.value === 'string') activeUsageActions.setSessionType(event.value)
            break
          case 'setModel':
            if (typeof event.value === 'string') activeUsageActions.setModel(event.value)
            break
          case 'setChartType':
            if (event.value === 'pie' || event.value === 'bar') {
              activeUsageActions.setChartType(event.value)
            }
            break
          case 'setRecordsPage':
            if (typeof event.page === 'number') activeUsageActions.setRecordsPage(event.page)
            break
          case 'refresh':
            activeUsageActions.refresh()
            break
        }
        break
      }
      case 'schemaAction': {
        if (!event.pageId || !event.rowId || !event.kind) break
        dispatchMobileSchemaAction({
          pageId: event.pageId,
          rowId: event.rowId,
          kind: event.kind as MobileSchemaActionEvent['kind'],
          actionId: event.actionId,
          stringValue: event.stringValue,
          booleanValue: event.booleanValue,
          numberValue: event.numberValue,
          fields: event.fields,
        })
        break
      }
      case 'composerModelAction':
        dispatchIosComposerModelAction(event.action, event.value)
        break
      case 'composerModelPickerClosed':
        dispatchIosComposerModelClosed()
        break
      case 'chatJumpToBottom':
        dispatchIosChatJumpToBottom()
        break
      case 'composerSetText':
      case 'composerTapSendOrStop':
      case 'composerOpenModelPicker':
      case 'composerMenuSelect':
      case 'composerFocusChanged':
      case 'composerAttachFiles':
        // Synchronous on purpose: evaluateJavaScript carries a user gesture,
        // which the hidden file input needs to open the iOS picker.
        dispatchIosComposerEvent(event.type, {
          text: event.text,
          id: event.id,
          focused: event.focused,
          files: (event as { files?: Array<{ name: string, mimeType: string, base64: string }> }).files,
        })
        break
      case 'iosBubbleMenuAction': {
        const messageId = event.messageId ?? event.id ?? ''
        const action = event.action === 'edit' ? 'edit' : event.action === 'copy' ? 'copy' : null
        if (!messageId || !action) break
        dispatchIosBubbleMenuAction(messageId, action)
        break
      }
      case 'menuSelect':
        returnToMobileNavOnChat.value = false
        directBotSettingsFromNav.value = false
        switch (event.id) {
          case 'new-chat':
            workspaceTabs.openDraftChat({ title: t('chat.newSession'), explicitSelection: false })
            workspaceTabs.closeMobileNav()
            break
          case 'new-terminal':
            workspaceTabs.openTerminal()
            break
          case 'open-browser':
            workspaceTabs.openBrowser()
            break
          case 'open-desktop':
            workspaceTabs.openDisplay()
            break
          case 'open-settings':
            void router.push('/settings').catch(() => {})
            break
          case 'close-panel':
            if (workspaceTabs.activeId) workspaceTabs.requestCloseTab(workspaceTabs.activeId)
            break
        }
        break
    }
  }
}
