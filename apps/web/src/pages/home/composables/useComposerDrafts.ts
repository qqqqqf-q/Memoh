import { computed, watch, type Ref } from 'vue'
import { useStorage } from '@vueuse/core'

// Per-session / per-tab composer drafts, persisted in localStorage so unsent
// text survives reloads and tab switches. Real sessions key by
// `${botId}:session:${sessionId}` so mobile's reusable ephemeral panel never
// leaks Session A's draft into Session B (and reopening Session A in a fresh
// panel restores its draft); unsaved welcome tabs key by `${botId}:${tabId}`
// and migrate seamlessly when a first send promotes the draft to a session.

export interface ComposerDraftsDeps {
  currentBotId: Ref<string | null>
  tabId: () => string
  sessionId?: () => string | null | undefined
  promotingDraft?: () => boolean
  inputText: Ref<string>
}

export function useComposerDrafts({
  currentBotId,
  tabId,
  sessionId,
  promotingDraft,
  inputText,
}: ComposerDraftsDeps) {
  const inputDrafts = useStorage<Record<string, string>>('chat-input-drafts', {})

  const inputDraftKey = computed(() => {
    const botId = (currentBotId.value ?? '').trim()
    if (!botId) return ''
    const sid = (sessionId?.() ?? '').trim()
    if (sid) return `${botId}:session:${sid}`
    const tab = tabId().trim()
    if (!tab) return ''
    return `${botId}:${tab}`
  })

  function saveInputDraft(key: string, text: string) {
    if (!key) return
    const next = { ...inputDrafts.value }
    if (text) {
      next[key] = text
    } else {
      delete next[key]
    }
    inputDrafts.value = next
  }

  function clearAllDrafts() {
    inputDrafts.value = {}
  }

  watch(inputDraftKey, (nextKey, previousKey) => {
    if (previousKey && nextKey && promotingDraft?.()) {
      // First-send draft→session promotion on the same pane: move the in-flight
      // draft under the new session key without clobbering `inputText` (which
      // `handleSend` holds until turn append or startup error restore).
      saveInputDraft(previousKey, '')
      saveInputDraft(nextKey, inputText.value)
      return
    }
    if (previousKey) {
      saveInputDraft(previousKey, inputText.value)
    }
    inputText.value = nextKey ? inputDrafts.value[nextKey] ?? '' : ''
  }, { immediate: true })

  watch(inputText, (text) => {
    saveInputDraft(inputDraftKey.value, text)
  })

  return {
    inputDraftKey,
    saveInputDraft,
    clearAllDrafts,
  }
}
