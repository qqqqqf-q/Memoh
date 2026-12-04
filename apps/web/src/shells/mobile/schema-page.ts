import { computed, onActivated, onBeforeUnmount, onMounted, ref, watch } from 'vue'

export interface MobileSelectOption {
  value: string
  label: string
  subtitle?: string
  group?: string
  keywords?: string[]
  swatchBg?: string
  swatchFg?: string
}

export interface MobileSegmentedOption {
  value: string
  label: string
  icon?: string
}

export interface MobileExternalLinkChip {
  id: string
  label: string
  url: string
  icon?: string
}

export interface MobileActionConfirmSchema {
  title: string
  message?: string
  confirmLabel: string
  cancelLabel: string
}

export interface MobileInlineTextEditSchema {
  actionId: string
  title: string
  value: string
  placeholder?: string
  cancelLabel: string
  confirmLabel: string
}

export interface MobileSheetFieldSchema {
  id: string
  label: string
  kind: 'text' | 'password'
  placeholder?: string
  required?: boolean
  matchFieldId?: string
  mismatchMessage?: string
}

export interface MobileSheetSchema {
  id: string
  title: string
  description?: string
  submitLabel: string
  cancelLabel: string
  submitting?: boolean
  errorMessage?: string
  closeSignal?: number
  fields: MobileSheetFieldSchema[]
}

export interface MobileIdentityRowSchema {
  id: string
  kind: 'identity'
  title: string
  badge?: string
  subtitle?: string
  description?: string
  avatarUrl?: string
  avatarFallback?: string
  avatarShape?: 'circle' | 'rounded'
  editAction?: MobileInlineTextEditSchema
  secondaryEditAction?: MobileInlineTextEditSchema
  links?: MobileExternalLinkChip[]
}

export interface MobileSegmentedRowSchema {
  id: string
  kind: 'segmented'
  label: string
  description?: string
  value: string
  options: MobileSegmentedOption[]
  disabled?: boolean
}

export interface MobileSelectRowSchema {
  id: string
  kind: 'select'
  label: string
  description?: string
  value: string
  valueLabel?: string
  placeholder?: string
  searchPlaceholder?: string
  emptyText?: string
  options: MobileSelectOption[]
  disabled?: boolean
}

export interface MobileToggleRowSchema {
  id: string
  kind: 'toggle'
  label: string
  description?: string
  value: boolean
  disabled?: boolean
}

export interface MobileStepperRowSchema {
  id: string
  kind: 'stepper'
  label: string
  description?: string
  value: number
  min: number
  max: number
  step: number
  unit?: string
  disabled?: boolean
}

export interface MobileTextRowSchema {
  id: string
  kind: 'text'
  label: string
  description?: string
  value: string
  placeholder?: string
  monospace?: boolean
  inputType?: 'text' | 'url' | 'email'
  cancelLabel: string
  confirmLabel: string
  resetLabel?: string
  disabled?: boolean
}

export interface MobileCopyRowSchema {
  id: string
  kind: 'copy'
  label: string
  description?: string
  value: string
  copyValue?: string
  monospace?: boolean
  copiedLabel?: string
}

export interface MobileSubpageRowSchema {
  id: string
  kind: 'subpage'
  label: string
  description?: string
  valueLabel?: string
  icon?: string
  page: MobilePageSchema
}

export interface MobileSheetFormRowSchema {
  id: string
  kind: 'sheetForm'
  label: string
  description?: string
  actionLabel?: string
  sheet: MobileSheetSchema
}

export interface MobileActionRowSchema {
  id: string
  kind: 'action'
  label: string
  description?: string
  actionLabel?: string
  icon?: string
  url?: string
  loading?: boolean
  disabled?: boolean
  destructiveAction?: boolean
  avatarUrl?: string
  avatarFallback?: string
  confirm?: MobileActionConfirmSchema
}

export interface MobileDestructiveRowSchema {
  id: string
  kind: 'destructive'
  label: string
  description?: string
  icon?: string
  loading?: boolean
  disabled?: boolean
  confirm?: MobileActionConfirmSchema
}

export interface MobileInfoRowSchema {
  id: string
  kind: 'info'
  label: string
  value?: string
  description?: string
  monospace?: boolean
  markdown?: boolean
}

export type MobileRowSchema =
  | MobileIdentityRowSchema
  | MobileSegmentedRowSchema
  | MobileSelectRowSchema
  | MobileToggleRowSchema
  | MobileStepperRowSchema
  | MobileTextRowSchema
  | MobileCopyRowSchema
  | MobileSubpageRowSchema
  | MobileSheetFormRowSchema
  | MobileActionRowSchema
  | MobileDestructiveRowSchema
  | MobileInfoRowSchema

export interface MobileSectionSchema {
  id: string
  title?: string
  footer?: string
  rows: MobileRowSchema[]
}

export interface MobilePageSchema {
  id: string
  title: string
  loading?: boolean
  footer?: string
  sections: MobileSectionSchema[]
}

export interface MobileSchemaActionEvent {
  pageId: string
  rowId: string
  kind:
    | 'segmented'
    | 'select'
    | 'toggle'
    | 'stepper'
    | 'text'
    | 'inlineEdit'
    | 'copy'
    | 'action'
    | 'destructive'
    | 'submitSheet'
  actionId?: string
  stringValue?: string
  booleanValue?: boolean
  numberValue?: number
  fields?: Record<string, string>
}

export interface MobileSchemaHostAdapter {
  syncPage: (page: MobilePageSchema) => void
}

interface RegisteredSchemaPage {
  getLatest: () => MobilePageSchema
  onAction: (event: MobileSchemaActionEvent) => void | Promise<void>
  lastJson: string
}

let activeHostAdapter: MobileSchemaHostAdapter | null = null
const registeredPages = new Map<string, RegisteredSchemaPage>()

export function registerMobileSchemaHost(adapter: MobileSchemaHostAdapter | null): void {
  activeHostAdapter = adapter
  if (!adapter) return
  for (const entry of registeredPages.values()) {
    const snapshot = entry.getLatest()
    entry.lastJson = JSON.stringify(snapshot)
    adapter.syncPage(snapshot)
  }
}

export function hasMobileSchemaHost(): boolean {
  return activeHostAdapter !== null
}

export function dispatchMobileSchemaAction(event: MobileSchemaActionEvent): void {
  const entry = registeredPages.get(event.pageId)
  if (!entry) return
  void entry.onAction(event)
}

export function resyncMobileSchemaPage(pageId: string): void {
  if (!activeHostAdapter) return
  const entry = registeredPages.get(pageId)
  if (!entry) return
  const snapshot = entry.getLatest()
  entry.lastJson = JSON.stringify(snapshot)
  activeHostAdapter.syncPage(snapshot)
}

export function useMobilePageSchema(
  pageId: string,
  buildSchema: () => MobilePageSchema,
  onAction: (event: MobileSchemaActionEvent) => void | Promise<void>,
): void {
  const schema = computed(buildSchema)
  const entry: RegisteredSchemaPage = {
    getLatest: () => schema.value,
    onAction,
    lastJson: '',
  }

  const pushSnapshot = (force = false) => {
    if (!activeHostAdapter) return
    const next = schema.value
    const json = JSON.stringify(next)
    if (!force && json === entry.lastJson) return
    entry.lastJson = json
    activeHostAdapter.syncPage(next)
  }

  registeredPages.set(pageId, entry)

  watch(schema, () => {
    pushSnapshot(false)
  }, { immediate: true })

  onMounted(() => {
    registeredPages.set(pageId, entry)
    pushSnapshot(true)
  })

  onActivated(() => {
    registeredPages.set(pageId, entry)
    pushSnapshot(true)
  })

  onBeforeUnmount(() => {
    if (registeredPages.get(pageId) === entry) {
      registeredPages.delete(pageId)
    }
  })
}

export function resolveMobileAssetUrl(rawUrl: string | undefined | null): string | undefined {
  const trimmed = (rawUrl ?? '').trim()
  if (!trimmed) return undefined
  if (trimmed.startsWith('data:') || trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
    return trimmed
  }
  if (typeof window === 'undefined') return trimmed
  try {
    return new URL(trimmed, window.location.origin).href
  }
  catch {
    return trimmed
  }
}

const rasterCache = new Map<string, string>()
let swatchCanvasCtx: CanvasRenderingContext2D | null = null

export function resolveCssColorToHex(cssColor: string, fallback = '#7c3aed'): string {
  if (!cssColor || typeof document === 'undefined') return fallback
  swatchCanvasCtx ??= document.createElement('canvas').getContext('2d')
  const ctx = swatchCanvasCtx
  if (!ctx) return fallback
  ctx.clearRect(0, 0, 1, 1)
  ctx.fillStyle = fallback
  ctx.fillStyle = cssColor
  ctx.fillRect(0, 0, 1, 1)
  const [r, g, b, a] = ctx.getImageData(0, 0, 1, 1).data
  if ((a ?? 0) < 10) return fallback
  return `#${[r, g, b].map(c => (c ?? 0).toString(16).padStart(2, '0')).join('')}`
}

export function useRasterizedSvgDataUrl(assetPath: string, pixelSize = 168) {
  const cacheKey = `${assetPath}@${pixelSize}`
  const dataUrl = ref<string | undefined>(rasterCache.get(cacheKey))

  if (!dataUrl.value && typeof window !== 'undefined') {
    onMounted(() => {
      if (dataUrl.value) return
      const img = new Image()
      img.crossOrigin = 'anonymous'
      img.onload = () => {
        try {
          const canvas = document.createElement('canvas')
          canvas.width = pixelSize
          canvas.height = pixelSize
          const ctx = canvas.getContext('2d')
          if (!ctx) return
          const natW = img.naturalWidth || pixelSize
          const natH = img.naturalHeight || pixelSize
          const scale = Math.min(pixelSize / natW, pixelSize / natH)
          const drawW = natW * scale
          const drawH = natH * scale
          ctx.clearRect(0, 0, pixelSize, pixelSize)
          ctx.drawImage(img, (pixelSize - drawW) / 2, (pixelSize - drawH) / 2, drawW, drawH)
          const encoded = canvas.toDataURL('image/png')
          if (encoded.startsWith('data:image/png')) {
            rasterCache.set(cacheKey, encoded)
            dataUrl.value = encoded
          }
        }
        catch {
          // Fallback to initials if canvas export fails
        }
      }
      img.src = resolveMobileAssetUrl(assetPath) ?? assetPath
    })
  }

  return dataUrl
}
