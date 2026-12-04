import { computed, inject, onActivated, onBeforeUnmount, provide, ref, watch, type InjectionKey } from 'vue'
import { useRouter } from 'vue-router'
import { useI18n } from 'vue-i18n'
import { useQuery, useQueryCache } from '@pinia/colada'
import { toast, useClipboard } from '@felinic/ui'
import { resolveApiErrorMessage } from '@/utils/api-error'
import {
  deleteUsersMeChannelIdentitiesByChannelIdentityId,
  getBots,
  getBotsByIdChannelByPlatform,
  getChannels,
  getUsersMeChannelIdentities,
  postUsersMeChannelLinks,
  type ChannelaccessBinding,
} from '@memohai/sdk'

export type ConnectedAccountsController = ReturnType<typeof createConnectedAccountsController>

const ConnectedAccountsKey: InjectionKey<ConnectedAccountsController> = Symbol('ConnectedAccounts')

export function createConnectedAccountsController() {
  const { t } = useI18n()
  const router = useRouter()
  const queryCache = useQueryCache()
  const { copyText } = useClipboard()

  const issuing = ref(false)
  const activeCode = ref('')
  const expiresAtMs = ref(0)
  const nowMs = ref(Date.now())
  const copied = ref(false)
  const busyIds = ref<Set<string>>(new Set())
  const bindingsCountAtIssue = ref(0)

  let ticker: ReturnType<typeof setInterval> | undefined
  let pollTick = 0

  function stopTicker() {
    if (ticker) {
      clearInterval(ticker)
      ticker = undefined
    }
  }

  function clearActiveCode() {
    activeCode.value = ''
    expiresAtMs.value = 0
    copied.value = false
    stopTicker()
  }

  onBeforeUnmount(stopTicker)

  const expired = computed(() => Boolean(activeCode.value) && expiresAtMs.value > 0 && nowMs.value >= expiresAtMs.value)
  const remainingLabel = computed(() => {
    const ms = Math.max(0, expiresAtMs.value - nowMs.value)
    const totalSec = Math.ceil(ms / 1000)
    const m = Math.floor(totalSec / 60)
    const s = totalSec % 60
    return `${m}:${String(s).padStart(2, '0')}`
  })

  const { data: bindingsData, isPending: loadingBindings, refetch: refetchBindings } = useQuery({
    key: () => ['my-channel-identities'],
    query: async () => {
      const { data } = await getUsersMeChannelIdentities({ throwOnError: true })
      return data
    },
  })

  const bindings = computed<ChannelaccessBinding[]>(() => bindingsData.value?.items ?? [])

  watch(() => bindings.value.length, (count) => {
    if (activeCode.value && count > bindingsCountAtIssue.value) {
      clearActiveCode()
      toast.success(t('settings.connectedAccounts.linked'))
    }
  })

  const { data: hasImBotData, isPending: checkingImBot, refetch: refetchHasImBot } = useQuery({
    key: () => ['user-has-im-bot'],
    query: async (): Promise<boolean> => {
      const [botsRes, channelsRes] = await Promise.all([
        getBots({ throwOnError: true }),
        getChannels({ throwOnError: true }),
      ])
      const imPlatforms = (channelsRes.data ?? [])
        .filter(m => !m.configless && m.type)
        .map(m => m.type as string)
      const botList = botsRes.data?.items ?? []
      if (imPlatforms.length === 0 || botList.length === 0) return false
      for (const bot of botList) {
        const id = bot.id?.trim()
        if (!id) continue
        const hits = await Promise.all(imPlatforms.map(async (platform) => {
          try {
            const { data } = await getBotsByIdChannelByPlatform({ path: { id, platform }, throwOnError: true })
            return !data?.disabled
          }
          catch {
            return false
          }
        }))
        if (hits.some(Boolean)) return true
      }
      return false
    },
  })

  const hasLinkableImBot = computed(() => hasImBotData.value === true)

  onActivated(() => {
    void refetchHasImBot()
    void refetchBindings()
  })

  function goToBots() {
    if (router.currentRoute.value.path.startsWith('/settings/')) {
      void router.replace({ name: 'bots' })
    }
    else {
      void router.push({ name: 'bots' })
    }
  }

  function bindingLabel(binding: ChannelaccessBinding): string {
    return binding.channel_identity_display_name
      || binding.channel_subject_id
      || binding.channel_identity_id
      || ''
  }

  function isRowBusy(binding: ChannelaccessBinding): boolean {
    return Boolean(binding.channel_identity_id && busyIds.value.has(binding.channel_identity_id))
  }

  function invalidate() {
    return queryCache.invalidateQueries({ key: ['my-channel-identities'] })
  }

  function startTicker() {
    stopTicker()
    nowMs.value = Date.now()
    pollTick = 0
    ticker = setInterval(() => {
      nowMs.value = Date.now()
      if (expiresAtMs.value > 0 && nowMs.value >= expiresAtMs.value) {
        stopTicker()
        return
      }
      pollTick += 1
      if (pollTick % 3 === 0) {
        void refetchBindings()
      }
    }, 1000)
  }

  async function onIssue() {
    if (issuing.value) return
    issuing.value = true
    try {
      const { data } = await postUsersMeChannelLinks({ body: {}, throwOnError: true })
      bindingsCountAtIssue.value = bindings.value.length
      activeCode.value = data?.token ?? ''
      expiresAtMs.value = data?.expires_at ? new Date(data.expires_at).getTime() : 0
      copied.value = false
      startTicker()
    }
    catch (error) {
      toast.error(resolveApiErrorMessage(error, t('settings.connectedAccounts.issueFailed')))
    }
    finally {
      issuing.value = false
    }
  }

  function markCodeCopied() {
    copied.value = true
    setTimeout(() => (copied.value = false), 2000)
  }

  async function copyCode() {
    if (!activeCode.value || expired.value) return
    const ok = await copyText(`/link ${activeCode.value}`)
    if (!ok) {
      toast.error(t('common.copyFailed'))
      return
    }
    markCodeCopied()
  }

  async function onDisconnect(binding: ChannelaccessBinding) {
    const identityId = binding.channel_identity_id
    if (!identityId) return
    busyIds.value.add(identityId)
    try {
      await deleteUsersMeChannelIdentitiesByChannelIdentityId({
        path: { channel_identity_id: identityId },
        throwOnError: true,
      })
      await invalidate()
      toast.success(t('settings.connectedAccounts.disconnected'))
    }
    catch (error) {
      toast.error(resolveApiErrorMessage(error, t('settings.connectedAccounts.disconnectFailed')))
    }
    finally {
      busyIds.value.delete(identityId)
    }
  }

  return {
    issuing,
    activeCode,
    expired,
    remainingLabel,
    copied,
    loadingBindings,
    bindings,
    checkingImBot,
    hasLinkableImBot,
    goToBots,
    bindingLabel,
    isRowBusy,
    onIssue,
    copyCode,
    markCodeCopied,
    onDisconnect,
  }
}

export function provideConnectedAccounts() {
  const controller = createConnectedAccountsController()
  provide(ConnectedAccountsKey, controller)
  return controller
}

export function useConnectedAccounts() {
  return inject(ConnectedAccountsKey, null) ?? createConnectedAccountsController()
}
