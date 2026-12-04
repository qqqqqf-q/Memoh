// @vitest-environment jsdom
import { describe, expect, it, beforeEach } from 'vitest'
import { effectScope, nextTick, ref } from 'vue'
import { useComposerDrafts } from './useComposerDrafts'

describe('useComposerDrafts', () => {
  beforeEach(() => {
    localStorage.clear()
  })

  it('isolates drafts per sessionId even when mobile reuses the same ephemeral tabId', async () => {
    const scope = effectScope()
    const currentBotId = ref<string | null>('bot-1')
    const tabId = ref('chat:71')
    const sessionId = ref<string | null>('sess-a')
    const inputText = ref('')

    scope.run(() => {
      useComposerDrafts({
        currentBotId,
        tabId: () => tabId.value,
        sessionId: () => sessionId.value,
        inputText,
      })
    })

    inputText.value = 'First line\nSecond line\nThird line\nFourth line'
    await nextTick()

    // Mobile openSessionChat reuses chat:71 in place for sess-b
    sessionId.value = 'sess-b'
    await nextTick()
    expect(inputText.value).toBe('')

    inputText.value = 'Short draft'
    await nextTick()

    // Reopening sess-a in a brand-new panel chat:99 restores sess-a's 4-line draft
    tabId.value = 'chat:99'
    sessionId.value = 'sess-a'
    await nextTick()
    expect(inputText.value).toBe('First line\nSecond line\nThird line\nFourth line')

    scope.stop()
  })

  it('migrates an in-flight draft across welcome->session promotion without dropping inputText', async () => {
    const scope = effectScope()
    const currentBotId = ref<string | null>('bot-1')
    const tabId = ref('chat:71')
    const sessionId = ref<string | null>(null)
    const promoting = ref(false)
    const inputText = ref('')

    let draftApi!: ReturnType<typeof useComposerDrafts>
    scope.run(() => {
      draftApi = useComposerDrafts({
        currentBotId,
        tabId: () => tabId.value,
        sessionId: () => sessionId.value,
        promotingDraft: () => promoting.value,
        inputText,
      })
    })

    inputText.value = 'Unsent welcome prompt'
    await nextTick()
    expect(draftApi.inputDraftKey.value).toBe('bot-1:chat:71')

    promoting.value = true
    sessionId.value = 'sess-promoted'
    await nextTick()

    expect(draftApi.inputDraftKey.value).toBe('bot-1:session:sess-promoted')
    expect(inputText.value).toBe('Unsent welcome prompt')

    const stored = JSON.parse(localStorage.getItem('chat-input-drafts') ?? '{}') as Record<string, string>
    expect(stored['bot-1:chat:71']).toBeUndefined()
    expect(stored['bot-1:session:sess-promoted']).toBe('Unsent welcome prompt')

    scope.stop()
  })
})
