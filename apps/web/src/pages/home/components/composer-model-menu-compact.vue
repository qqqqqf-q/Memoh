<script setup lang="ts">
// The phone form of the composer's model menu: the small menu the model pill
// opens. It follows the menu the iOS shell builds natively from the same
// payload (IosNativeComposerModelPayload): reasoning first, then the models,
// flat when there are few and one entry per provider when there are many.
//
// A phone has no room for side flyouts, so a submenu replaces the menu's
// content instead of opening beside it, with a header row that leads back.
// Choosing a model or an effort returns to the first page and leaves the menu
// open: the two are usually set together.
import { computed } from 'vue'
import { Check, ChevronLeft, ChevronRight } from 'lucide-vue-next'
import { DropdownMenuItem, DropdownMenuLabel, DropdownMenuSeparator, Spinner } from '@felinic/ui'
import type { IosNativeComposerModelPayload } from '@/shells/mobile/ios-chat-extensions'

const props = defineProps<{
  payload: IosNativeComposerModelPayload
}>()

const emit = defineEmits<{
  selectModel: [value: string]
  setReasoningEffort: [value: string]
  retry: []
  openSettings: []
}>()

// 'root', 'reasoning', or 'provider:<group key>'. Owned by the parent so the
// system back can step out of a submenu before it closes the menu.
const page = defineModel<string>('page', { default: 'root' })

// Same threshold as the native menu.
const FLAT_MAX_MODELS = 8

const efforts = computed(() => props.payload.reasoningEfforts)
const showReasoning = computed(() => props.payload.showReasoning && efforts.value.length > 0)
const currentEffortLabel = computed(() => efforts.value
  .find(effort => effort.value === props.payload.currentReasoningEffort)?.label
  ?? props.payload.currentReasoningEffort)

const groups = computed(() => props.payload.groups)
const modelCount = computed(() => groups.value.reduce((count, group) => count + group.items.length, 0))
const flat = computed(() => modelCount.value <= FLAT_MAX_MODELS || groups.value.length <= 1)
const openGroup = computed(() => page.value.startsWith('provider:')
  ? groups.value.find(group => `provider:${group.key}` === page.value)
  : undefined)

function selectedLabelIn(groupKey: string): string | undefined {
  return groups.value.find(group => group.key === groupKey)?.items
    .find(item => item.value === props.payload.selectedModelId)?.label
}

function selectModel(value: string) {
  emit('selectModel', value)
  page.value = 'root'
}

function selectReasoning(value: string) {
  if (value !== props.payload.currentReasoningEffort) emit('setReasoningEffort', value)
  page.value = 'root'
}
</script>

<template>
  <!-- Reasoning submenu -->
  <template v-if="page === 'reasoning' && showReasoning">
    <DropdownMenuItem @select.prevent="page = 'root'">
      <ChevronLeft />
      <span class="min-w-0 flex-1 truncate font-medium">{{ payload.labels.reasoningSection }}</span>
    </DropdownMenuItem>
    <DropdownMenuSeparator />
    <DropdownMenuItem
      v-for="effort in efforts"
      :key="effort.value"
      @select.prevent="selectReasoning(effort.value)"
    >
      <span class="min-w-0 flex-1">
        <span class="block truncate">{{ effort.label }}</span>
        <span
          v-if="effort.description"
          class="line-clamp-2 text-body text-muted-foreground"
        >{{ effort.description }}</span>
      </span>
      <Check v-if="payload.currentReasoningEffort === effort.value" />
    </DropdownMenuItem>
  </template>

  <!-- One provider's models -->
  <template v-else-if="openGroup">
    <DropdownMenuItem @select.prevent="page = 'root'">
      <ChevronLeft />
      <span class="min-w-0 flex-1 truncate font-medium">{{ openGroup.label }}</span>
    </DropdownMenuItem>
    <DropdownMenuSeparator />
    <DropdownMenuItem
      v-for="option in openGroup.items"
      :key="option.value"
      @select.prevent="selectModel(option.value)"
    >
      <span class="min-w-0 flex-1 truncate">{{ option.label }}</span>
      <Check v-if="payload.selectedModelId === option.value" />
    </DropdownMenuItem>
  </template>

  <!-- First page -->
  <template v-else>
    <template v-if="showReasoning">
      <DropdownMenuItem @select.prevent="page = 'reasoning'">
        <span class="shrink-0">{{ payload.labels.reasoningSection }}</span>
        <span class="ml-auto min-w-0 flex-1 truncate text-right text-muted-foreground">{{ currentEffortLabel }}</span>
        <ChevronRight />
      </DropdownMenuItem>
      <DropdownMenuSeparator />
    </template>

    <DropdownMenuItem
      v-if="payload.loading && !groups.length"
      disabled
    >
      <Spinner />
      {{ payload.labels.loading }}
    </DropdownMenuItem>
    <template v-else-if="payload.error && !groups.length">
      <DropdownMenuLabel class="whitespace-normal">
        {{ payload.error }}
      </DropdownMenuLabel>
      <DropdownMenuItem
        v-if="!payload.authRequired"
        @select.prevent="emit('retry')"
      >
        {{ payload.labels.retry }}
      </DropdownMenuItem>
    </template>
    <template v-else>
      <DropdownMenuItem
        v-if="payload.noneOption"
        @select.prevent="selectModel(payload.noneOption.value)"
      >
        <span class="min-w-0 flex-1 truncate">{{ payload.noneOption.label }}</span>
        <Check v-if="payload.selectedModelId === payload.noneOption.value" />
      </DropdownMenuItem>

      <template v-if="flat">
        <template
          v-for="group in groups"
          :key="group.key"
        >
          <DropdownMenuLabel v-if="payload.showGroupLabels && groups.length > 1 && group.label">
            {{ group.label }}
          </DropdownMenuLabel>
          <DropdownMenuItem
            v-for="option in group.items"
            :key="option.value"
            @select.prevent="selectModel(option.value)"
          >
            <span class="min-w-0 flex-1 truncate">{{ option.label }}</span>
            <Check v-if="payload.selectedModelId === option.value" />
          </DropdownMenuItem>
        </template>
      </template>
      <DropdownMenuItem
        v-for="group in groups"
        v-else
        :key="group.key"
        @select.prevent="page = `provider:${group.key}`"
      >
        <span class="min-w-0 flex-1">
          <span class="block truncate">{{ group.label }}</span>
          <span
            v-if="selectedLabelIn(group.key)"
            class="block truncate text-body text-muted-foreground"
          >{{ selectedLabelIn(group.key) }}</span>
        </span>
        <ChevronRight />
      </DropdownMenuItem>
    </template>

    <template v-if="payload.authRequired">
      <DropdownMenuSeparator />
      <DropdownMenuItem @select="emit('openSettings')">
        {{ payload.labels.openSettings }}
      </DropdownMenuItem>
    </template>
  </template>
</template>
