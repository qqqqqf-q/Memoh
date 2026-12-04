import { computed, reactive, ref } from 'vue'

interface WebkitChromeHandlerWindow {
  webkit?: {
    messageHandlers?: {
      memohChrome?: {
        postMessage: (payload: Record<string, unknown>) => void
      }
    }
  }
}

export function getIosChromeBridge() {
  if (typeof window === 'undefined') return null
  return (window as unknown as WebkitChromeHandlerWindow).webkit?.messageHandlers?.memohChrome ?? null
}

export function hasIosNativeChrome(): boolean {
  return Boolean(getIosChromeBridge())
}

export function postIosChrome(payload: Record<string, unknown>): void {
  try {
    getIosChromeBridge()?.postMessage(payload)
  }
  catch {
    // Ignore bridge errors outside native host
  }
}

export function triggerIosHaptic(style: 'light' | 'medium' | 'heavy' | 'selection' = 'light'): void {
  postIosChrome({ type: 'haptic', style })
}

export function copyIosPasteboard(text: string): void {
  if (!hasIosNativeChrome()) return
  postIosChrome({ type: 'copyText', text })
}

export interface IosNativeComposerModelOption {
  value: string
  label: string
  modelId: string
  description?: string
  keywords: string[]
}

export interface IosNativeComposerModelGroup {
  key: string
  label: string
  items: IosNativeComposerModelOption[]
}

export interface IosNativeComposerReasoningOption {
  value: string
  label: string
  description?: string
}

export interface IosNativeComposerModelPayload {
  labels: {
    title: string
    done: string
    reasoningSection: string
    searchPlaceholder: string
    noModels: string
    loading: string
    retry: string
    openSettings: string
  }
  selectedModelId: string
  loading: boolean
  error: string
  authRequired: boolean
  noneOption: { value: string, label: string } | null
  showGroupLabels: boolean
  groups: IosNativeComposerModelGroup[]
  totalModelCount: number
  showReasoning: boolean
  currentReasoningEffort: string
  reasoningEfforts: IosNativeComposerReasoningOption[]
}

export interface IosNativeComposerModelController {
  selectModel: (value: string) => void
  setReasoningEffort: (value: string) => void
  retry: () => void
  openSettings: () => void
  onClosed: () => void
}

let activeComposerModelController: IosNativeComposerModelController | null = null
let lastComposerModelJson = ''

export function registerIosComposerModelController(controller: IosNativeComposerModelController): () => void {
  activeComposerModelController = controller
  return () => {
    if (activeComposerModelController === controller) {
      activeComposerModelController = null
    }
  }
}

export function openIosComposerModelPicker(payload: IosNativeComposerModelPayload): void {
  if (!hasIosNativeChrome()) return
  lastComposerModelJson = JSON.stringify(payload)
  postIosChrome({ type: 'openComposerModelPicker', ...payload })
}

export function syncIosComposerModelState(payload: IosNativeComposerModelPayload, force = false): void {
  if (!hasIosNativeChrome()) return
  const json = JSON.stringify(payload)
  if (!force && json === lastComposerModelJson) return
  lastComposerModelJson = json
  postIosChrome({ type: 'composerModelSync', ...payload })
}

export function closeIosComposerModelPicker(): void {
  if (!hasIosNativeChrome()) return
  lastComposerModelJson = ''
  postIosChrome({ type: 'closeComposerModelPicker' })
}

export function dispatchIosComposerModelAction(action?: string, value?: string): void {
  if (!activeComposerModelController) return
  switch (action) {
    case 'selectModel':
      if (typeof value === 'string') activeComposerModelController.selectModel(value)
      break
    case 'setReasoningEffort':
      if (typeof value === 'string') activeComposerModelController.setReasoningEffort(value)
      break
    case 'retry':
      activeComposerModelController.retry()
      break
    case 'openSettings':
      activeComposerModelController.openSettings()
      break
  }
}

export function dispatchIosComposerModelClosed(): void {
  lastComposerModelJson = ''
  activeComposerModelController?.onClosed()
}

export interface IosBubbleMenuActionEvent {
  messageId: string
  action: 'copy' | 'edit'
}

const bubbleMenuActionListeners = new Set<(event: IosBubbleMenuActionEvent) => void>()

export function onIosBubbleMenuAction(fn: (event: IosBubbleMenuActionEvent) => void): () => void {
  bubbleMenuActionListeners.add(fn)
  return () => bubbleMenuActionListeners.delete(fn)
}

export function dispatchIosBubbleMenuAction(messageId: string, action: 'copy' | 'edit'): void {
  for (const fn of bubbleMenuActionListeners) {
    fn({ messageId, action })
  }
}

const chatJumpToBottomListeners = new Set<() => void>()
let lastJumpToBottomSignature = ''

export function syncIosChatJumpToBottom(visible: boolean, bottomOffset: number): void {
  if (!hasIosNativeChrome()) return
  const roundedOffset = Math.max(0, Math.round(bottomOffset))
  const sig = `${visible ? 1 : 0}:${roundedOffset}`
  if (sig === lastJumpToBottomSignature) return
  lastJumpToBottomSignature = sig
  postIosChrome({
    type: 'chatJumpToBottomSync',
    visible,
    bottomOffset: roundedOffset,
  })
}

export function onIosChatJumpToBottom(fn: () => void): () => void {
  chatJumpToBottomListeners.add(fn)
  return () => chatJumpToBottomListeners.delete(fn)
}

export function dispatchIosChatJumpToBottom(): void {
  for (const fn of chatJumpToBottomListeners) {
    fn()
  }
}

// MARK: - Native Liquid Glass chat composer
//
// On iOS the bottom input row (text field, ＋ menu, model pill, send/stop) is a
// native SwiftUI bar pinned to the keyboard layout guide. The chat pane stays
// the business owner: it registers a controller, pushes presentation state,
// and receives text edits / taps back. Everything stacked ABOVE the input row
// (attachments, slash list, ask_user, approvals, follow-up queue) stays Web
// and is docked at `--ios-composer-bottom-offset`.

export interface IosNativeComposerMenuItem {
  id: string
  title: string
  icon?: string
  checked?: boolean
  disabled?: boolean
  children?: IosNativeComposerMenuItem[]
}

export interface IosNativeComposerState {
  visible: boolean
  isWelcome: boolean
  /** Omitted when the change originated from native typing (echo guard). */
  text?: string
  placeholder: string
  modelLabel: string
  showModel: boolean
  modelDisabled: boolean
  sendDisabled: boolean
  icon: 'send' | 'stop'
  busy: boolean
  inputDisabled: boolean
  sendLabel: string
  attachLabel: string
  menuLabel: string
  menuItems: IosNativeComposerMenuItem[]
}

export interface IosNativeAttachedFilePayload {
  name: string
  mimeType: string
  base64: string
}

export interface IosNativeComposerController {
  setText: (text: string) => void
  sendOrStop: () => void
  openModelPicker: () => void
  menuSelect: (id: string) => void
  focusChanged: (focused: boolean) => void
  attachFiles?: (files: File[]) => void
}

export interface IosNativeComposerHandle {
  sync: (state: IosNativeComposerState, force?: boolean) => void
  syncJumpToBottom: (visible: boolean, bottomOffset: number) => void
  release: (hideState?: IosNativeComposerState) => void
}

let activeComposerController: IosNativeComposerController | null = null
let lastComposerStateJson = ''

export const iosComposerBottomInset = ref(0)
export const iosComposerKeyboardVisible = ref(false)
export const iosNativeComposerFocused = ref(false)
const inlineEditingIds = reactive(new Set<string>())
export const iosInlineEditActive = computed(() => inlineEditingIds.size > 0)

export function setIosInlineEditing(id: string, editing: boolean): void {
  if (editing) inlineEditingIds.add(id)
  else inlineEditingIds.delete(id)
}

export function registerIosComposerController(controller: IosNativeComposerController): IosNativeComposerHandle {
  activeComposerController = controller
  lastComposerStateJson = ''
  return {
    sync: (state, force = false) => {
      if (activeComposerController !== controller) return
      syncIosNativeComposer(state, force)
    },
    syncJumpToBottom: (visible, bottomOffset) => {
      if (activeComposerController !== controller) return
      syncIosChatJumpToBottom(visible, bottomOffset)
    },
    release: (hideState) => {
      if (activeComposerController !== controller) return
      activeComposerController = null
      iosNativeComposerFocused.value = false
      lastComposerStateJson = ''
      syncIosChatJumpToBottom(false, 0)
      if (hideState && hasIosNativeChrome()) {
        postIosChrome({ type: 'composerSync', ...hideState, visible: false })
      }
    },
  }
}

export function syncIosNativeComposer(state: IosNativeComposerState, force = false): void {
  if (!hasIosNativeChrome()) return
  const json = JSON.stringify(state)
  // Never deduplicate an explicit `state.text` payload: native typing mutates
  // Swift's `store.text` without updating `lastComposerStateJson`, so a later
  // programmatic reset (e.g. clearing `'/'` back to `''` on slash select) must
  // always reach Swift even if `lastComposerStateJson` also had `text: ''`.
  if (!force && state.text === undefined && json === lastComposerStateJson) return
  lastComposerStateJson = json
  postIosChrome({ type: 'composerSync', ...state })
}

export function focusIosNativeComposer(): void {
  if (!activeComposerController) return
  postIosChrome({ type: 'composerFocus' })
}

export function resignIosNativeComposer(): void {
  if (!iosNativeComposerFocused.value) return
  postIosChrome({ type: 'composerResign' })
}

export function setIosComposerInset(bottomOcclusion: number, keyboardVisible: boolean): void {
  iosComposerBottomInset.value = Math.max(0, Math.round(bottomOcclusion))
  iosComposerKeyboardVisible.value = keyboardVisible
}

export function dispatchIosComposerEvent(
  type: string,
  payload: { text?: string, id?: string, focused?: boolean, files?: IosNativeAttachedFilePayload[] },
): void {
  const controller = activeComposerController
  if (!controller) return
  switch (type) {
    case 'composerSetText':
      if (typeof payload.text === 'string') controller.setText(payload.text)
      break
    case 'composerTapSendOrStop':
      controller.sendOrStop()
      break
    case 'composerOpenModelPicker':
      controller.openModelPicker()
      break
    case 'composerMenuSelect':
      if (payload.id) controller.menuSelect(payload.id)
      break
    case 'composerFocusChanged':
      iosNativeComposerFocused.value = Boolean(payload.focused)
      controller.focusChanged(Boolean(payload.focused))
      break
    case 'composerAttachFiles': {
      if (!Array.isArray(payload.files) || !controller.attachFiles) break
      const decoded: File[] = []
      for (const item of payload.files) {
        if (!item?.base64 || !item?.name) continue
        try {
          const bin = atob(item.base64)
          const bytes = new Uint8Array(bin.length)
          for (let i = 0; i < bin.length; i++) bytes[i] = bin.charCodeAt(i)
          decoded.push(new File([bytes], item.name, { type: item.mimeType || 'image/jpeg' }))
        }
        catch {}
      }
      if (decoded.length) controller.attachFiles(decoded)
      break
    }
  }
}
