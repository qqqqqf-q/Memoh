<script setup lang="ts">
// The composer's model picker on a phone without the native shell picker.
//
// It renders the same payload the iOS shell renders natively
// (IosNativeComposerModelPayload, assembled once in chat-pane) and mirrors that
// sheet's structure: title + done, search above six models, reasoning first,
// then the models grouped by provider. One contract, two renderers, so the two
// platforms cannot drift in what they offer.
//
// The sheet itself is Reka UI's Drawer: it follows the finger, dismisses on a
// swipe down, and leaves a swipe that starts in the scrolled list to the list.
// Its styles below are the ones from Reka's Drawer documentation, with this
// app's tokens.
//
// EVALUATION ONLY — the Drawer comes from `reka-ui-next`, an alias of reka-ui
// 2.12.0 installed beside the 2.10.1 the component library is on. In 2.10.1 a
// touch that starts on a button never becomes a swipe, and this sheet is mostly
// rows of buttons. Two copies of Reka do not share their overlay stacks, so
// nothing from the 2.10.1 copy that opens its own layer (Select, DropdownMenu,
// Popover) may go inside this sheet. The alias goes away when the component
// library moves to a Reka with this Drawer and wraps it as its own component.
import { computed, ref, watch } from 'vue'
import { Check } from 'lucide-vue-next'
import { DrawerContent, DrawerHandle, DrawerOverlay, DrawerPortal, DrawerRoot, DrawerTitle } from 'reka-ui-next'
import { Button, Input, SegmentedControl, Spinner } from '@felinic/ui'
import type {
  IosNativeComposerModelGroup,
  IosNativeComposerModelOption,
  IosNativeComposerModelPayload,
} from '@/shells/mobile/ios-chat-extensions'

const props = defineProps<{
  open: boolean
  payload: IosNativeComposerModelPayload
}>()

const emit = defineEmits<{
  'update:open': [value: boolean]
  'selectModel': [value: string]
  'setReasoningEffort': [value: string]
  'retry': []
  'openSettings': []
}>()

// Same thresholds as the native sheet.
const SEARCH_MIN_MODELS = 6
const SEGMENTED_MAX_EFFORTS = 4
const SEGMENTED_MAX_LABEL_LENGTH = 10

const query = ref('')
watch(() => props.open, (isOpen) => {
  if (isOpen) query.value = ''
})

const needle = computed(() => query.value.trim().toLocaleLowerCase())

function matches(option: { label: string, modelId?: string, description?: string, keywords?: string[] }): boolean {
  if (!needle.value) return true
  return [option.label, option.modelId, option.description, ...(option.keywords ?? [])]
    .some(text => text?.toLocaleLowerCase().includes(needle.value))
}

const showSearch = computed(() => props.payload.totalModelCount > SEARCH_MIN_MODELS)
const noneOption = computed(() => {
  const option = props.payload.noneOption
  return option && matches(option) ? option : null
})
const groups = computed<IosNativeComposerModelGroup[]>(() => props.payload.groups.flatMap((group) => {
  const items = group.items.filter(matches)
  return items.length ? [{ ...group, items }] : []
}))

const showReasoning = computed(() => props.payload.showReasoning
  && props.payload.reasoningEfforts.length > 0
  && !props.payload.loading
  && !props.payload.error)
const reasoningSegmented = computed(() => {
  const efforts = props.payload.reasoningEfforts
  return efforts.length >= 2
    && efforts.length <= SEGMENTED_MAX_EFFORTS
    && efforts.every(effort => effort.label.length <= SEGMENTED_MAX_LABEL_LENGTH)
})
// A stable array: the segmented control re-measures its thumb without motion
// whenever its items change identity, which cut the slide short on every
// re-render.
const reasoningItems = computed(() => props.payload.reasoningEfforts
  .map(effort => ({ value: effort.value, label: effort.label })))
const reasoningDescription = computed(() => props.payload.reasoningEfforts
  .find(effort => effort.value === props.payload.currentReasoningEffort)?.description)

const loadingEmpty = computed(() => props.payload.loading && !props.payload.groups.length && !props.payload.noneOption)

function close() {
  emit('update:open', false)
}

// Neither choice closes the sheet: a model and its effort are usually set
// together, and the efforts on offer change with the model. Done closes it.
function selectModel(option: Pick<IosNativeComposerModelOption, 'value'>) {
  if (option.value !== props.payload.selectedModelId) emit('selectModel', option.value)
}

function selectReasoning(value: string) {
  if (value !== props.payload.currentReasoningEffort) emit('setReasoningEffort', value)
}
</script>

<template>
  <DrawerRoot
    :open="open"
    @update:open="(value) => emit('update:open', value)"
  >
    <DrawerPortal>
      <DrawerOverlay
        data-composer-model-overlay
        class="fixed inset-0 z-(--z-overlay) bg-(--scrim)"
      />
      <!-- A phone never opens the keyboard on its own: the sheet takes focus
           itself instead of handing it to the search field.
           `--bleed` is extra sheet hanging below the screen edge, kept off
           screen by an equal negative margin: pulled up past its resting
           place, the sheet stretches instead of showing the page under it. -->
      <DrawerContent
        data-composer-model-sheet
        class="fixed inset-x-0 bottom-0 z-(--z-overlay) mb-[calc(-1*var(--bleed))] flex max-h-[calc(85dvh+var(--bleed))] flex-col rounded-t-xl border-t border-border bg-card pb-[calc(var(--safe-area-inset-bottom,env(safe-area-inset-bottom,0px))+var(--bleed))] shadow-(--shadow-modal) outline-none [--bleed:3rem]"
        @open-auto-focus.prevent
      >
        <DrawerHandle class="mx-auto mt-2 mb-2 h-1 w-9 shrink-0 rounded-full bg-border" />

        <div class="flex shrink-0 items-center justify-between gap-3 pr-3 pb-2 pl-5">
          <DrawerTitle class="min-w-0 truncate text-title font-semibold text-foreground">
            {{ payload.labels.title }}
          </DrawerTitle>
          <Button
            type="button"
            variant="ghost"
            class="h-11 shrink-0"
            @click="close"
          >
            {{ payload.labels.done }}
          </Button>
        </div>

        <div
          v-if="showSearch"
          class="shrink-0 px-4 pb-3"
        >
          <Input
            v-model="query"
            type="search"
            enterkeyhint="search"
            autocapitalize="off"
            autocomplete="off"
            :placeholder="payload.labels.searchPlaceholder"
            :aria-label="payload.labels.searchPlaceholder"
          />
        </div>

        <div class="min-h-0 flex-1 space-y-5 overflow-y-auto overscroll-contain px-4 pt-1 pb-5">
          <section v-if="showReasoning">
            <h3 class="px-2 pb-2 text-label text-muted-foreground">
              {{ payload.labels.reasoningSection }}
            </h3>
            <SegmentedControl
              v-if="reasoningSegmented"
              class="flex w-full [&_[data-segment-item]]:flex-1"
              :model-value="payload.currentReasoningEffort"
              :items="reasoningItems"
              :aria-label="payload.labels.reasoningSection"
              @update:model-value="(value) => selectReasoning(String(value))"
            />
            <div
              v-else
              data-cg-card
              role="radiogroup"
              :aria-label="payload.labels.reasoningSection"
            >
              <button
                v-for="effort in payload.reasoningEfforts"
                :key="effort.value"
                type="button"
                role="radio"
                data-cg-row
                data-mobile-pressable
                :aria-checked="payload.currentReasoningEffort === effort.value"
                class="flex w-full items-center gap-3 px-4 py-3 text-left"
                @click="selectReasoning(effort.value)"
              >
                <span class="min-w-0 flex-1 truncate text-control text-foreground">{{ effort.label }}</span>
                <Check
                  v-if="payload.currentReasoningEffort === effort.value"
                  class="size-4 shrink-0 text-foreground"
                />
              </button>
            </div>
            <p
              v-if="reasoningDescription"
              class="px-2 pt-2 text-label text-muted-foreground"
            >
              {{ reasoningDescription }}
            </p>
          </section>

          <div
            v-if="loadingEmpty"
            class="flex items-center gap-3 px-2 py-3 text-control text-muted-foreground"
          >
            <Spinner />
            {{ payload.labels.loading }}
          </div>

          <section
            v-else-if="payload.error"
            class="space-y-3 px-2"
          >
            <p class="text-control text-muted-foreground">
              {{ payload.error }}
            </p>
            <Button
              type="button"
              variant="outline"
              class="h-11"
              @click="payload.authRequired ? emit('openSettings') : emit('retry')"
            >
              {{ payload.authRequired ? payload.labels.openSettings : payload.labels.retry }}
            </Button>
          </section>

          <template v-else>
            <div
              v-if="noneOption"
              data-cg-card
            >
              <button
                type="button"
                data-cg-row
                data-mobile-pressable
                :aria-pressed="payload.selectedModelId === noneOption.value"
                class="flex w-full items-center gap-3 px-4 py-3 text-left"
                @click="selectModel(noneOption)"
              >
                <span class="min-w-0 flex-1 truncate text-control text-foreground">{{ noneOption.label }}</span>
                <Check
                  v-if="payload.selectedModelId === noneOption.value"
                  class="size-4 shrink-0 text-foreground"
                />
              </button>
            </div>

            <p
              v-if="!groups.length && !noneOption"
              class="px-2 py-3 text-control text-muted-foreground"
            >
              {{ payload.labels.noModels }}
            </p>

            <section
              v-for="group in groups"
              :key="group.key"
            >
              <h3
                v-if="payload.showGroupLabels && group.label"
                class="truncate px-2 pb-2 text-label text-muted-foreground"
              >
                {{ group.label }}
              </h3>
              <div data-cg-card>
                <button
                  v-for="option in group.items"
                  :key="option.value"
                  type="button"
                  data-cg-row
                  data-mobile-pressable
                  :aria-pressed="payload.selectedModelId === option.value"
                  class="flex w-full items-center gap-3 px-4 py-3 text-left"
                  @click="selectModel(option)"
                >
                  <span class="min-w-0 flex-1">
                    <span class="block truncate text-control text-foreground">{{ option.label }}</span>
                    <span
                      v-if="option.description"
                      class="line-clamp-2 text-label text-muted-foreground"
                    >{{ option.description }}</span>
                  </span>
                  <Check
                    v-if="payload.selectedModelId === option.value"
                    class="size-4 shrink-0 text-foreground"
                  />
                </button>
              </div>
            </section>
          </template>
        </div>
      </DrawerContent>
    </DrawerPortal>
  </DrawerRoot>
</template>

<!-- Not scoped: the portal moves the sheet out of this component. From Reka's
     Drawer documentation: the enter and exit keyframes animate `translate`, so
     they compose with the `transform` that carries the live drag offset. -->
<style>
[data-composer-model-overlay][data-state="open"] {
  animation: composer-model-overlay-in 450ms cubic-bezier(0.32, 0.72, 0, 1);
}
[data-composer-model-overlay][data-state="closed"] {
  animation: composer-model-overlay-out 450ms cubic-bezier(0.32, 0.72, 0, 1);
}
[data-composer-model-sheet] {
  /* --drawer-swipe-movement-y is written by DrawerContent while dragging. */
  transform: translateY(var(--drawer-swipe-movement-y, 0px));
  transition: transform 450ms cubic-bezier(0.32, 0.72, 0, 1);
  will-change: transform;
}
[data-composer-model-sheet][data-state="open"] {
  animation: composer-model-sheet-in 450ms cubic-bezier(0.32, 0.72, 0, 1);
}
[data-composer-model-sheet][data-state="closed"] {
  animation: composer-model-sheet-out 450ms cubic-bezier(0.32, 0.72, 0, 1);
}
/* No transition during a drag, so the sheet tracks the finger. */
[data-composer-model-sheet][data-swiping] {
  transition-duration: 0ms;
  user-select: none;
}
@keyframes composer-model-overlay-in { from { opacity: 0; } }
@keyframes composer-model-overlay-out { to { opacity: 0; } }
/* The bleed already sits below the screen edge, so the sheet only travels its
   height minus the bleed to clear it. */
@keyframes composer-model-sheet-in { from { translate: 0 calc(100% - var(--bleed)); } }
@keyframes composer-model-sheet-out { to { translate: 0 calc(100% - var(--bleed)); } }
</style>
