import { ref, watch } from 'vue'
import { useRoute, useRouter, type LocationQueryRaw, type Router } from 'vue-router'

function readQueryValue(value: unknown): string | null {
  if (typeof value === 'string' && value) {
    return value
  }
  if (Array.isArray(value) && typeof value[0] === 'string' && value[0]) {
    return value[0]
  }
  return null
}

interface PendingQueryBatch {
  path: string
  updates: Record<string, string>
  scheduled: boolean
}

const routerQueryBatches = new WeakMap<Router, PendingQueryBatch>()

function scheduleBatchedQueryReplace(router: Router, ownerPath: string, key: string, value: string) {
  let batch = routerQueryBatches.get(router)
  if (!batch || batch.path !== ownerPath) {
    batch = { path: ownerPath, updates: {}, scheduled: false }
    routerQueryBatches.set(router, batch)
  }
  batch.updates[key] = value
  if (batch.scheduled) return
  batch.scheduled = true

  queueMicrotask(() => {
    const activeBatch = routerQueryBatches.get(router)
    if (!activeBatch || activeBatch !== batch) return
    routerQueryBatches.delete(router)
    const cur = router.currentRoute.value
    if (cur.path !== ownerPath) return

    const nextQuery: LocationQueryRaw = { ...cur.query }
    let changed = false
    for (const [k, v] of Object.entries(batch.updates)) {
      if (readQueryValue(cur.query[k]) !== v) {
        nextQuery[k] = v
        changed = true
      }
    }
    if (changed) {
      void router.replace({ path: ownerPath, query: nextQuery })
    }
  })
}

export function useSyncedQueryParam(key: string, defaultValue: string) {
  const route = useRoute()
  const router = useRouter()
  const ownerPath = route.path
  const model = ref(readQueryValue(route.query[key]) ?? defaultValue)

  watch(model, (value) => {
    if (route.path !== ownerPath) return
    if (value !== readQueryValue(route.query[key])) {
      // replace, not push: this syncs in-page state (tabs, filters) into the URL,
      // which is not a navigation, so it shouldn't pile entries onto the history
      // stack. Coalesce concurrent same-tick param writes on the same route so
      // multi-filter updates (e.g. bot + model + page) never clobber one another.
      scheduleBatchedQueryReplace(router, ownerPath, key, value)
    }
  })

  watch(() => route.query[key], (value) => {
    if (route.path !== ownerPath) return
    const pending = routerQueryBatches.get(router)
    if (pending && pending.path === ownerPath && key in pending.updates) {
      return
    }
    const queryValue = readQueryValue(value)
    if (queryValue && queryValue !== model.value) {
      model.value = queryValue
    }
  })

  return model
}
